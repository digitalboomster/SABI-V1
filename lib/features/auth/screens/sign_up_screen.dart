import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/origin_input_field.dart';
import '../../../widgets/origin_footer.dart';
import '../../../widgets/origin_card.dart';
import '../../onboarding/screens/name_input_screen.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _errorMessage;

  Future<void> _handleContinue() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _errorMessage = null;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      
      // Sign up with timeout
      final signUpFuture = authProvider.signUpWithEmailAndPassword(
        email: _emailController.text,
        password: _passwordController.text,
      );
      
      final success = await signUpFuture.timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw TimeoutException('Sign up timed out. Please check your connection and try again.');
        },
      );

      if (!mounted) return;

      if (success) {
        // Navigate to name input
        if (mounted) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => NameInputScreen(
                email: _emailController.text,
              ),
            ),
          );
        }
      } else {
        setState(() {
          _errorMessage = authProvider.errorMessage ?? 'Sign up failed. Please try again.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      
      String errorMessage;
      if (e is TimeoutException) {
        errorMessage = 'Sign up timed out. Please check your connection and try again.';
      } else if (e.toString().contains('Firebase')) {
        errorMessage = 'Firebase error. Please check your connection and try again.';
      } else {
        errorMessage = e.toString().replaceAll('Exception: ', '').replaceAll('TimeoutException: ', '');
      }
      
      setState(() {
        _errorMessage = errorMessage;
      });
      
      if (kDebugMode) {
        debugPrint('Sign up error: $e');
        debugPrint('Error message set to: $errorMessage');
      }
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _errorMessage = null;
    });

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.signInWithGoogle();

    if (!mounted) return;

    if (success) {
      // Navigate to name input (Google sign-in may already have name)
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => NameInputScreen(
            email: authProvider.accountEmail ?? authProvider.user?.email ?? '',
          ),
        ),
      );
    } else {
      setState(() {
        _errorMessage = authProvider.errorMessage;
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.neutral50,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min, // Don't expand unnecessarily
            children: [
              _buildHeroHeader(isDark),
              const SizedBox(height: AppSpacing.xl),
              _buildSignUpForm(isDark),
              const SizedBox(height: AppSpacing.xl),
              OriginFooter(
                copyrightText: '© 2025 Savvy Bee Invest. All rights reserved.',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroHeader(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
                Text(
          'Create your Savvy Bee profile',
                  style: AppTypography.displaySmall.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
          'One login unlocks AI coaching, tax intelligence, and regulated partners.',
                  style: AppTypography.bodyMedium.copyWith(
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        OriginCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          backgroundColor: isDark ? AppColors.darkSurface : AppColors.neutral0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
              Text(
                'Why create an account?',
                style: AppTypography.titleSmall.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: const [
                  _HeroPill(text: 'Portfolio radar alerts'),
                  _HeroPill(text: 'Goal-based nudges'),
                  _HeroPill(text: 'Nigeria-ready tax planning'),
                ],
                        ),
                      ],
                    ),
                  ),
      ],
    );
  }

  Widget _buildSignUpForm(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      backgroundColor: isDark ? AppColors.darkSurface : AppColors.neutral0,
      clipBehavior: Clip.none, // Prevent clipping of button
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min, // Don't expand unnecessarily
        children: [
          _buildSSORow(),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(child: Divider(color: isDark ? AppColors.darkBorder : AppColors.borderLight)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Text(
                  'or use email',
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  ),
                ),
              ),
              Expanded(child: Divider(color: isDark ? AppColors.darkBorder : AppColors.borderLight)),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_errorMessage != null && _errorMessage!.isNotEmpty)
            _ErrorBanner(message: _errorMessage!),
                Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      OriginInputField(
                        label: 'Email',
                  hint: 'name@savvybee.com',
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your email';
                          }
                          if (!value.contains('@')) {
                            return 'Please enter a valid email';
                          }
                          return null;
                        },
                        prefixIcon: Icon(
                    Icons.mail_outline,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      OriginInputField(
                        label: 'Password',
                  hint: 'Minimum 6 characters',
                        controller: _passwordController,
                        obscureText: true,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _handleContinue(),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your password';
                          }
                          if (value.length < 6) {
                            return 'Password must be at least 6 characters';
                          }
                          return null;
                        },
                        prefixIcon: Icon(
                    Icons.lock_outline,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Consumer<AuthProvider>(
                        builder: (context, authProvider, _) {
                          return OriginButton(
                            text: 'Create account',
                            onPressed: _handleContinue,
                            isLoading: authProvider.isLoading,
                            backgroundColor: AppColors.brandPrimary,
                            textColor: AppColors.neutral0,
                          );
                        },
                      ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'By continuing you accept our Terms of Service and Privacy Policy.',
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSSORow() {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        return Column(
          children: [
            OriginButton(
              text: 'Continue with Google',
              icon: Icons.g_mobiledata,
              isOutlined: true,
              onPressed: authProvider.isLoading ? null : _handleGoogleSignIn,
            ),
            const SizedBox(height: AppSpacing.sm),
            OriginButton(
              text: 'Continue with Apple',
              icon: Icons.apple,
              isOutlined: true,
              onPressed: authProvider.isLoading
                  ? null
                  : () => ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Apple sign-in coming soon')),
                      ),
            ),
          ],
        );
      },
    );
  }
}

class _HeroPill extends StatelessWidget {
  final String text;
  const _HeroPill({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.neutral100,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: AppTypography.labelSmall,
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: AppColors.error),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTypography.bodySmall.copyWith(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}

