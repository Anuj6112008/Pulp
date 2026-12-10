import 'package:Pulp/core/constants/route_paths.dart';
import 'package:Pulp/routes/pulp_transitions.dart';
import 'package:Pulp/screens/widgets/global_footer.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:Pulp/routes/shell_branch_container.dart';
import 'package:Pulp/screens/screen/common_views/add_to_playlist_screen.dart';
import 'package:Pulp/screens/screen/explore_screen.dart';
import 'package:Pulp/screens/screen/library_screen.dart';
import 'package:Pulp/screens/screen/library_views/import_media_view.dart';
import 'package:Pulp/screens/screen/library_views/import_process_screen.dart';
import 'package:Pulp/screens/screen/library_views/playlist_screen.dart';
import 'package:Pulp/screens/screen/offline_screen.dart';
import 'package:Pulp/screens/screen/local_music_screen.dart';
import 'package:Pulp/screens/screen/search_screen.dart';
import 'package:Pulp/screens/screen/chart/chart_view.dart';

/// Canonical app router configuration.
///
/// Use [AppRouter] in new code. The [GlobalRoutes] typedef at the bottom
/// provides backward-compatible access for existing callers.
class AppRouter {
  static final globalRouterKey = GlobalKey<NavigatorState>();

  static final globalRouter = GoRouter(
    initialLocation: '/Explore',
    navigatorKey: globalRouterKey,
    routes: [
      GoRoute(
        path: '/AddToPlaylist',
        parentNavigatorKey: globalRouterKey,
        name: RoutePaths.addToPlaylistScreen,
        pageBuilder: (context, state) => PulpTransitions.fadeSlideUp(
          key: state.pageKey,
          child: const AddToPlaylistScreen(),
        ),
      ),
      StatefulShellRoute(
          builder: (context, state, navigationShell) =>
              GlobalFooter(navigationShell: navigationShell),
          navigatorContainerBuilder: (context, navigationShell, children) =>
              ShellBranchContainer(
                currentIndex: navigationShell.currentIndex,
                children: children,
              ),
          branches: [
            StatefulShellBranch(routes: [
              GoRoute(
                  name: RoutePaths.exploreScreen,
                  path: '/Explore',
                  builder: (context, state) => const ExploreScreen(),
                  routes: [
                    GoRoute(
                        name: RoutePaths.chartScreen,
                        path: 'ChartScreen',
                        pageBuilder: (context, state) {
                          final qp = state.uri.queryParameters;
                          return PulpTransitions.fadeSlideUp(
                            key: state.pageKey,
                            child: ChartScreen(
                              pluginId: qp['pluginId'] ?? '',
                              chartId: qp['chartId'] ?? '',
                              chartTitle: qp['chartTitle'] ?? 'Chart',
                            ),
                          );
                        }),
                  ])
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                  name: RoutePaths.libraryScreen,
                  path: '/Library',
                  builder: (context, state) => const LibraryScreen(),
                  routes: [
                    GoRoute(
                      path: RoutePaths.importMediaFromPlatforms,
                      name: RoutePaths.importMediaFromPlatforms,
                      pageBuilder: (context, state) =>
                          PulpTransitions.fadeSlideRight(
                        key: state.pageKey,
                        child: const ImportMediaFromPlatformsView(),
                      ),
                    ),
                    GoRoute(
                      path: RoutePaths.importProcess,
                      name: RoutePaths.importProcess,
                      pageBuilder: (context, state) {
                        final pluginId =
                            state.uri.queryParameters['pluginId'] ?? '';
                        return PulpTransitions.fadeSlideRight(
                          key: state.pageKey,
                          child: ImportProcessScreen(pluginId: pluginId),
                        );
                      },
                    ),
                    GoRoute(
                      name: RoutePaths.playlistView,
                      path: RoutePaths.playlistView,
                      pageBuilder: (context, state) {
                        final initialPlaylistName = state.extra as String?;
                        return PulpTransitions.fadeSlideUp(
                          key: state.pageKey,
                          child: PlaylistView(
                            initialPlaylistName: initialPlaylistName,
                          ),
                        );
                      },
                    ),
                  ]),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                name: RoutePaths.searchScreen,
                path: '/Search',
                builder: (context, state) {
                  if (state.uri.queryParameters['query'] != null) {
                    return SearchScreen(
                      searchQuery:
                          state.uri.queryParameters['query']!.toString(),
                    );
                  } else {
                    return const SearchScreen();
                  }
                },
              ),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                name: RoutePaths.localMusicScreen,
                path: '/LocalMusic',
                builder: (context, state) => const LocalMusicScreen(),
              ),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                name: RoutePaths.offlineScreen,
                path: '/Offline',
                builder: (context, state) => const OfflineScreen(),
              ),
            ]),
          ])
    ],
  );
}

/// Backward-compat alias for [AppRouter].
/// Prefer importing from [routes/app_router.dart] and using [AppRouter] directly.
typedef GlobalRoutes = AppRouter;
