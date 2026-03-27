import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/config/demo_flags.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/mock_data_service.dart';
import '../../../core/services/user_profile_service.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/origin_input_field.dart';
import '../../../widgets/origin_footer.dart';
import '../../../widgets/origin_card.dart';
import 'sign_up_screen.dart';
import '../../navigation/main_navigation.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _userProfileService = UserProfileService();
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignIn() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _errorMessage = null;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      
      // Sign in with timeout
      final signInFuture = authProvider.signInWithEmailAndPassword(
        email: _emailController.text,
        password: _passwordController.text,
      );
      
      final success = await signInFuture.timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw TimeoutException('Sign in timed out. Please check your connection and try again.');
        },
      );

      if (!mounted) return;

      if (success) {
        if (kDebugMode) {
          debugPrint('✅ Sign in successful! User ID: ${authProvider.userId}');
        }
        
        // Update last login (non-blocking)
        _userProfileService.updateLastLogin().catchError((e) {
          if (kDebugMode) {
            debugPrint('Failed to update last login: $e');
          }
        });

        if (!mounted) return;

        // Navigate directly to MainNavigation (Dashboard)
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) => const MainNavigation(),
          ),
          (route) => false, // Clear all previous routes
        );
      } else {
        setState(() {
          _errorMessage = authProvider.errorMessage ?? 'Sign in failed. Please try again.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      
      String errorMessage;
      if (e is TimeoutException) {
        errorMessage = 'Sign in timed out. Please check your connection and try again.';
      } else if (e.toString().contains('Firebase')) {
        errorMessage = 'Firebase error. Please check your connection and try again.';
      } else {
        errorMessage = e.toString().replaceAll('Exception: ', '').replaceAll('TimeoutException: ', '');
      }
      
      setState(() {
        _errorMessage = errorMessage;
      });
      
      if (kDebugMode) {
        debugPrint('Sign in error: $e');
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
      // Create/update user profile
      try {
        final user = authProvider.user;
        if (user != null) {
          await _userProfileService.createOrUpdateProfile(
            email: user.email ?? '',
            displayName: user.displayName,
          );
        }
      } catch (e) {
        // Silently fail - not critical
      }

      // Navigate to main app
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => const MainNavigation(),
        ),
      );
    } else {
      setState(() {
        _errorMessage = authProvider.errorMessage;
      });
    }
  }


  Future<void> _handleWebGuestDemo() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    authProvider.signInAsWebGuestDemo();
    try {
      await MockDataService().seedAllMockData(userId: 'web-demo');
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Web guest seed: $e');
      }
    }
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (context) => const MainNavigation(),
      ),
      (route) => false,
    );
  }

  Future<void> _handleForgotPassword() async {
    if (_emailController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your email address first'),
        ),
      );
      return;
    }

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.sendPasswordResetEmail(_emailController.text);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Password reset email sent. Please check your inbox.'
                : authProvider.errorMessage ?? 'Failed to send reset email',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.neutral50,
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
              _buildHeroPanel(isDark),
              const SizedBox(height: AppSpacing.xl),
              _buildSignInForm(isDark),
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

  Widget _buildHeroPanel(bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
                    decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
            color: AppColors.brandPrimary.withValues(alpha: 0.25),
            blurRadius: 35,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Savvy Bee • Wealth OS',
                  style: AppTypography.labelSmall.copyWith(
                    color: Colors.white,
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.help_outline, color: Colors.white),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Help & Support'),
                      content: const Text(
                        'Need help? Contact us at support@savvybee.com or visit our help center for guides and FAQs.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('OK'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Log in to unlock your AI wealth coach',
            style: AppTypography.displaySmall.copyWith(color: Colors.white),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Real-time coaching, predictive safeguards, and a portfolio radar designed for Nigerian investors.',
            style: AppTypography.bodyMedium.copyWith(
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              _HeroMetric(
                label: 'Track record',
                value: '+15.7%',
                sublabel: 'Simulated performance',
              ),
              const SizedBox(width: AppSpacing.lg),
              _HeroMetric(
                label: 'Discipline score',
                value: '82/100',
                sublabel: 'Coach incentives active',
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: const [
              _HeroPill(text: 'AI guard-rails'),
              _HeroPill(text: 'Nigeria-first data'),
              _HeroPill(text: 'Regulated partners'),
            ],
                        ),
                      ],
                    ),
    );
  }

  Widget _buildSignInForm(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      backgroundColor: isDark ? AppColors.darkSurface : AppColors.neutral0,
      clipBehavior: Clip.none, // Prevent clipping of button
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min, // Don't expand unnecessarily
          children: [
                          Text(
              'Sign in to continue',
              style: AppTypography.headlineSmall.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
                          Text(
              'Use your email or single sign-on to access your workspace.',
              style: AppTypography.bodySmall.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildSSOButtons(isDark),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(child: Divider(color: isDark ? AppColors.darkBorder : AppColors.borderLight)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  child: Text(
                    'or sign in with email',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                ),
                Expanded(child: Divider(color: isDark ? AppColors.darkBorder : AppColors.borderLight)),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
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
            const SizedBox(height: AppSpacing.md),
                          OriginInputField(
                            label: 'Password',
              hint: '••••••••',
                            controller: _passwordController,
                            obscureText: true,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _handleSignIn(),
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
            const SizedBox(height: AppSpacing.sm),
            if (_errorMessage != null && _errorMessage!.isNotEmpty)
              _ErrorBanner(message: _errorMessage!),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _handleForgotPassword,
                              child: Text(
                                'Forgot password?',
                                style: AppTypography.bodySmall.copyWith(
                    color: isDark ? AppColors.brandMint : AppColors.brandPrimary,
                    fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
            const SizedBox(height: AppSpacing.md),
                          Consumer<AuthProvider>(
                            builder: (context, authProvider, _) {
                              return OriginButton(
                                text: 'Sign In',
                                onPressed: _handleSignIn,
                                isLoading: authProvider.isLoading,
                                backgroundColor: AppColors.brandPrimary,
                                textColor: AppColors.neutral0,
                              );
                            },
                          ),
            if (kOfflineDemoMvp) ...[
              const SizedBox(height: AppSpacing.md),
              OriginButton(
                text: 'Continue as guest (demo)',
                isOutlined: true,
                onPressed: () {
                  final auth = Provider.of<AuthProvider>(context, listen: false);
                  if (auth.isLoading) return;
                  _handleWebGuestDemo();
                },
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                kIsWeb
                    ? 'Explore the full UI without Firebase. Data stays in this browser.'
                    : 'Offline demo: explore the UI with mock data only (no server).',
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "Don't have an account? ",
                                style: AppTypography.bodyMedium.copyWith(
                                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(builder: (context) => const SignUpScreen()),
                                  );
                                },
                                child: Text(
                                  'Create one',
                                  style: AppTypography.bodyMedium.copyWith(
                                    color: isDark ? AppColors.brandMint : AppColors.brandPrimary,
                                    fontWeight: FontWeight.w700,
                                    decoration: TextDecoration.underline,
                                    decorationColor: isDark ? AppColors.brandMint : AppColors.brandPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
      ),
    );
  }

  Widget _buildSSOButtons(bool isDark) {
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

class _HeroMetric extends StatelessWidget {
  final String label;
  final String value;
  final String sublabel;

  const _HeroMetric({
    required this.label,
    required this.value,
    required this.sublabel,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(color: Colors.white.withValues(alpha: 0.8)),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTypography.headlineMedium.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 4),
          Text(
            sublabel,
            style: AppTypography.bodySmall.copyWith(color: Colors.white.withValues(alpha: 0.8)),
                  ),
                ],
              ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  final String text;
  const _HeroPill({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: AppTypography.labelSmall.copyWith(color: Colors.white),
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

