import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/navigation_helper.dart';
import '../../../core/utils/haptic_feedback.dart';
import '../../../core/services/user_profile_service.dart';
import '../../../core/services/auth_service.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/origin_input_field.dart';
import '../widgets/onboarding_step_frame.dart';
import 'residence_input_screen.dart';

class NameInputScreen extends StatefulWidget {
  final String email;

  const NameInputScreen({
    super.key,
    required this.email,
  });

  @override
  State<NameInputScreen> createState() => _NameInputScreenState();
}

class _NameInputScreenState extends State<NameInputScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _userProfileService = UserProfileService();
  bool _isLoading = false;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    super.dispose();
  }

  Future<void> _handleContinue() async {
    if (!_formKey.currentState!.validate()) {
      HapticFeedbackService.error();
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final displayName = '${_firstNameController.text} ${_lastNameController.text}'.trim();
      
      // Navigate IMMEDIATELY - don't wait for anything
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        // Navigate first, then save profile in background (truly non-blocking)
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => ResidenceInputScreen(
              email: widget.email,
              firstName: _firstNameController.text,
              lastName: _lastNameController.text,
            ),
          ),
        );
      }

      // Save profile in background - non-blocking with retry logic
      _userProfileService.createOrUpdateProfile(
        email: widget.email,
        displayName: displayName,
        firstName: _firstNameController.text,
        lastName: _lastNameController.text,
        isBackground: true, // Non-blocking, will retry automatically
      );

      // Update Firebase Auth display name (non-blocking - don't wait)
      AuthService().updateDisplayName(displayName).catchError((e) {
        if (kDebugMode) {
          debugPrint('Failed to update display name: $e');
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        if (kDebugMode) {
          debugPrint('Error in name input: $e');
        }
        
        // Navigate even on error - don't block user
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => ResidenceInputScreen(
              email: widget.email,
              firstName: _firstNameController.text,
              lastName: _lastNameController.text,
            ),
          ),
        );
      }
    }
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
          onPressed: () => NavigationHelper.safePop(context),
        ),
      ),
      body: SafeArea(
        bottom: false, // Allow content to extend to bottom
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(
            left: AppSpacing.screenPadding,
            right: AppSpacing.screenPadding,
            top: AppSpacing.xl,
            bottom:
                AppSpacing.xxl + AppSpacing.buttonHeight, // Extra space for button
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: OnboardingStepFrame(
                currentStep: 2,
                totalSteps: 7,
                title: 'What\'s your name?',
                subtitle: 'We\'ll personalize every insight and message with it.',
                heroIcon: Icons.person_outline,
                personaMessage:
                    'I keep things personal. Share your name so I can greet you properly and tailor every nudge.',
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      OriginInputField(
                        label: 'First Name',
                        hint: 'Enter your first name',
                        controller: _firstNameController,
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter your first name';
                          }
                          if (value.trim().length < 2) {
                            return 'Please enter at least 2 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      OriginInputField(
                        label: 'Last Name',
                        hint: 'Enter your last name',
                        controller: _lastNameController,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _handleContinue(),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter your last name';
                          }
                          if (value.trim().length < 2) {
                            return 'Please enter at least 2 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      OriginButton(
                        text: 'Continue',
                        onPressed: _handleContinue,
                        isLoading: _isLoading,
                        isFullWidth: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

