import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// On desktop browsers, constrains the app to a phone-sized viewport so layout
/// matches the iPhone simulator. On mobile web or native, passes through.
class WebMobileShell extends StatelessWidget {
  const WebMobileShell({super.key, required this.child});

  final Widget child;

  static const double _phoneWidth = 390;
  static const double _phoneMinHeight = 640;

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return child;

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        if (w <= _phoneWidth + 32) {
          return child;
        }
        final double phoneH =
            (h < _phoneMinHeight ? h : h.clamp(_phoneMinHeight, 900)).toDouble();
        return ColoredBox(
          color: const Color(0xFF1A1A1E),
          child: Center(
            child: Container(
              width: _phoneWidth,
              constraints: BoxConstraints(maxHeight: phoneH),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(44),
                border: Border.all(
                  color: AppColors.charcoal.withOpacity(0.35),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.45),
                    blurRadius: 48,
                    offset: const Offset(0, 24),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: child,
            ),
          ),
        );
      },
    );
  }
}
