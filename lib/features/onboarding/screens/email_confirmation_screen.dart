import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_button.dart';
import '../widgets/onboarding_step_frame.dart';
import 'password_screen.dart';

class EmailConfirmationScreen extends StatefulWidget {
  final String email;
  final String firstName;
  final String lastName;
  final String country;
  final String region;

  const EmailConfirmationScreen({
    super.key,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.country,
    required this.region,
  });

  @override
  State<EmailConfirmationScreen> createState() =>
      _EmailConfirmationScreenState();
}

class _EmailConfirmationScreenState extends State<EmailConfirmationScreen> {
  bool _isResending = false;

  Future<void> _handleResend() async {
    setState(() {
      _isResending = true;
    });

    // Simulate API call
    await Future.delayed(const Duration(seconds: 1));

    if (mounted) {
      setState(() {
        _isResending = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Confirmation email sent!'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _handleContinue() {
    // Navigate to password screen
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PasswordScreen(
          email: widget.email,
          firstName: widget.firstName,
          lastName: widget.lastName,
          country: widget.country,
          region: widget.region,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(
            left: AppSpacing.screenPadding,
            right: AppSpacing.screenPadding,
            top: AppSpacing.xl,
            bottom: AppSpacing.xxl + AppSpacing.buttonHeight,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: OnboardingStepFrame(
                currentStep: 4,
                totalSteps: 7,
                title: 'Confirm your email',
                subtitle:
                    'Tap the secure link we sent to ${widget.email} so Bee can protect your account.',
                heroIcon: Icons.email_outlined,
                personaMessage:
                    'I just fired off a verification email. Open it on this device if you can—it keeps the flow seamless.',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildInstructionCard(isDark),
                    const SizedBox(height: AppSpacing.xxl),
                    TextButton(
                      onPressed: _isResending ? null : _handleResend,
                      child: _isResending
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              'Resend email',
                              style: AppTypography.bodyMedium.copyWith(
                                color: isDark
                                    ? AppColors.gold
                                    : AppColors.charcoal,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    OriginButton(
                      text: 'Continue',
                      onPressed: _handleContinue,
                      backgroundColor: AppColors.brandPrimary,
                      textColor: AppColors.neutral0,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInstructionCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: (isDark ? AppColors.gold : AppColors.charcoal).withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.borderLight,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withOpacity(0.3)
                : Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            Icons.mark_email_read_outlined,
            size: 40,
            color: isDark ? AppColors.gold : AppColors.charcoal,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'We sent a link to ${widget.email}',
            style: AppTypography.bodyLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Tap the button in that email to verify your account. If you don’t see it, check spam or request another.',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

