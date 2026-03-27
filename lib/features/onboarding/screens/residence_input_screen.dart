import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/haptic_feedback.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/origin_input_field.dart';
import '../../../widgets/origin_card.dart';
import '../widgets/onboarding_step_frame.dart';
import 'email_confirmation_screen.dart';

class ResidenceInputScreen extends StatefulWidget {
  final String email;
  final String firstName;
  final String lastName;

  const ResidenceInputScreen({
    super.key,
    required this.email,
    required this.firstName,
    required this.lastName,
  });

  @override
  State<ResidenceInputScreen> createState() => _ResidenceInputScreenState();
}

class _ResidenceInputScreenState extends State<ResidenceInputScreen> {
  final _formKey = GlobalKey<FormState>();
  final _countryController = TextEditingController();
  final _regionController = TextEditingController();
  bool _isLoading = false;

  // Common countries/regions
  final List<String> _countries = [
    'Nigeria',
    'Ghana',
    'Kenya',
    'South Africa',
    'United States',
    'United Kingdom',
    'Canada',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _countryController.text = 'Nigeria'; // Default
  }

  @override
  void dispose() {
    _countryController.dispose();
    _regionController.dispose();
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

    // Simulate API call
    await Future.delayed(const Duration(seconds: 1));

    if (mounted) {
      setState(() {
        _isLoading = false;
      });

      // Navigate to email confirmation
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => EmailConfirmationScreen(
            email: widget.email,
            firstName: widget.firstName,
            lastName: widget.lastName,
            country: _countryController.text,
            region: _regionController.text,
          ),
        ),
      );
    }
  }

  void _showCountryPicker() {
    HapticFeedbackService.light();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.screenPadding,
            right: AppSpacing.screenPadding,
            bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.xl,
          ),
          child: OriginCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xl,
              vertical: AppSpacing.lg,
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Where are you based?',
                    style: AppTypography.titleMedium.copyWith(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.darkTextPrimary
                          : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ..._countries.map(
                    (country) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(country),
                      onTap: () {
                        setState(() {
                          _countryController.text = country;
                        });
                        Navigator.pop(context);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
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
        bottom: false, // Allow content to extend to bottom
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(
            left: AppSpacing.screenPadding,
            right: AppSpacing.screenPadding,
            top: AppSpacing.xl,
            bottom: AppSpacing.xxl + AppSpacing.buttonHeight, // Extra space for button
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: OnboardingStepFrame(
                currentStep: 3,
                totalSteps: 7,
                title: 'Where do you live?',
                subtitle:
                    'I’ll surface region-specific investing options, taxes and FX access.',
                heroIcon: Icons.location_on_outlined,
                personaMessage:
                    'Local context matters. Tell me where you live so I can protect you from currency swings and show compliant products.',
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      OriginInputField(
                        label: 'Country',
                        hint: 'Select your country',
                        controller: _countryController,
                        readOnly: true,
                        onTap: _showCountryPicker,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please select your country';
                          }
                          return null;
                        },
                        suffixIcon: Icon(
                          Icons.arrow_drop_down,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      OriginInputField(
                        label: 'Region/State (Optional)',
                        hint: 'Enter your region or state',
                        controller: _regionController,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _handleContinue(),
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

