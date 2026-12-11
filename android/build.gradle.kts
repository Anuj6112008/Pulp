allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

// Pulp: force a single JVM target (17) on every plugin module so Java and
// Kotlin compile tasks never disagree (AGP 9 validates this strictly).
// Guarded: evaluationDependsOn(":app") above may have already evaluated :app,
// and afterEvaluate() throws on an already-evaluated project.
subprojects {
    val alignJvmTargets = {
        extensions.findByType(org.jetbrains.kotlin.gradle.dsl.KotlinAndroidProjectExtension::class.java)
            ?.compilerOptions {
                jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
            }
        tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
            compilerOptions.jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
        }
        tasks.withType<JavaCompile>().configureEach {
            sourceCompatibility = "17"
            targetCompatibility = "17"
        }
        // Pulp: old plugins (country_codes etc.) ship stale compileSdk values
        // that fail AAR metadata checks - force 36 (installed platform) everywhere.
        extensions.findByType(com.android.build.gradle.LibraryExtension::class.java)
            ?.let { lib ->
                if ((lib.compileSdk ?: 0) < 36) {
                    lib.compileSdk = 36
                }
            }
    }
    if (state.executed) {
        alignJvmTargets()
    } else {
        afterEvaluate { alignJvmTargets() }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
