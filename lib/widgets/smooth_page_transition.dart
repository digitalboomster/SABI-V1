import 'package:flutter/material.dart';
import 'package:animations/animations.dart';

/// Premium page transitions matching top finance apps
class SmoothPageTransitions {
  /// Fade through transition (iOS-style)
  static PageRoute<T> fadeThrough<T extends Object?>({
    required Widget page,
    Duration duration = const Duration(milliseconds: 300),
  }) {
    return PageRouteBuilder<T>(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionDuration: duration,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeThroughTransition(
          animation: animation,
          secondaryAnimation: secondaryAnimation,
          child: child,
        );
      },
    );
  }

  /// Shared axis transition (Material-style with elevation)
  static PageRoute<T> sharedAxis<T extends Object?>({
    required Widget page,
    SharedAxisTransitionType type = SharedAxisTransitionType.horizontal,
    Duration duration = const Duration(milliseconds: 300),
  }) {
    return PageRouteBuilder<T>(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionDuration: duration,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return SharedAxisTransition(
          animation: animation,
          secondaryAnimation: secondaryAnimation,
          transitionType: type,
          child: child,
        );
      },
    );
  }

  /// Scale transition (for modals and details)
  static PageRoute<T> scale<T extends Object?>({
    required Widget page,
    Duration duration = const Duration(milliseconds: 250),
    double startScale = 0.9,
  }) {
    return PageRouteBuilder<T>(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionDuration: duration,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        
        return ScaleTransition(
          scale: Tween<double>(begin: startScale, end: 1.0).animate(curvedAnimation),
          child: FadeTransition(
            opacity: curvedAnimation,
            child: child,
          ),
        );
      },
    );
  }

  /// Slide from bottom (for bottom sheets and actions)
  static PageRoute<T> slideFromBottom<T extends Object?>({
    required Widget page,
    Duration duration = const Duration(milliseconds: 300),
  }) {
    return PageRouteBuilder<T>(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionDuration: duration,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.0, 1.0),
            end: Offset.zero,
          ).animate(curvedAnimation),
          child: FadeTransition(
            opacity: curvedAnimation,
            child: child,
          ),
        );
      },
    );
  }
}

/// Extension for easy navigation with transitions
extension SmoothNavigation on BuildContext {
  Future<T?> pushSmooth<T extends Object?>(Widget page, {
    PageRoute<T> Function(Widget)? transition,
  }) {
    final route = transition?.call(page) ?? 
        SmoothPageTransitions.fadeThrough<T>(page: page);
    return Navigator.of(this).push<T>(route);
  }

  Future<T?> pushScale<T extends Object?>(Widget page) {
    return Navigator.of(this).push<T>(
      SmoothPageTransitions.scale<T>(page: page),
    );
  }

  Future<T?> pushSlideFromBottom<T extends Object?>(Widget page) {
    return Navigator.of(this).push<T>(
      SmoothPageTransitions.slideFromBottom<T>(page: page),
    );
  }
}

