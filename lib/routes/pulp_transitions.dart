import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Shared page transitions for the app.
///
/// Keeps every pushed screen on the same motion language: a short fade with a
/// gentle slide, so navigation feels connected instead of jumpy.
class PulpTransitions {
  PulpTransitions._();

  static const _fast = Duration(milliseconds: 260);
  static const _curve = Curves.easeOutCubic;

  /// Fade + slide up. Used for detail screens pushed onto a branch.
  static Page<T> fadeSlideUp<T>({
    required Widget child,
    required LocalKey key,
  }) {
    return CustomTransitionPage<T>(
      key: key,
      child: child,
      transitionDuration: _fast,
      reverseTransitionDuration: _fast,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(parent: animation, curve: _curve);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.06),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  /// Fade + slide from the right. Used for full-screen flows (settings, import).
  static Page<T> fadeSlideRight<T>({
    required Widget child,
    required LocalKey key,
  }) {
    return CustomTransitionPage<T>(
      key: key,
      child: child,
      transitionDuration: _fast,
      reverseTransitionDuration: _fast,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(parent: animation, curve: _curve);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0.08, 0),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}
