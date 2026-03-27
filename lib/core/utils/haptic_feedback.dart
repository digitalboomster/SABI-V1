import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

/// Premium haptic feedback service
/// Provides tactile feedback for key interactions
class HapticFeedbackService {
  /// Light impact - for subtle interactions (taps, toggles)
  static void light() {
    HapticFeedback.lightImpact();
  }

  /// Medium impact - for important actions (button presses)
  static void medium() {
    HapticFeedback.mediumImpact();
  }

  /// Heavy impact - for significant actions (confirmation, success)
  static void heavy() {
    HapticFeedback.heavyImpact();
  }

  /// Selection feedback - for list/item selection
  static void selection() {
    HapticFeedback.selectionClick();
  }

  /// Success feedback - for successful operations
  static void success() {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      // iOS has more haptic types
      HapticFeedback.mediumImpact();
      Future.delayed(const Duration(milliseconds: 100), () {
        HapticFeedback.lightImpact();
      });
    } else {
      HapticFeedback.mediumImpact();
    }
  }

  /// Error feedback - for errors or warnings
  static void error() {
    HapticFeedback.heavyImpact();
  }

  /// Warning feedback - for warnings
  static void warning() {
    HapticFeedback.mediumImpact();
  }
}

