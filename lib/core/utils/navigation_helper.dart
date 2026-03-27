import 'package:flutter/material.dart';

/// Safe navigation helpers to prevent routing errors
class NavigationHelper {
  /// Safely pop from navigation stack
  static void safePop(BuildContext context, {dynamic result}) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(result);
    }
  }

  /// Safely push replacement - clears back stack
  static Future<T?> safePushReplacement<T extends Object?>(
    BuildContext context,
    Widget route,
  ) {
    return Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => route),
    );
  }
}

