import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import 'package:animations/animations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/services/onboarding_service.dart';
import 'sign_in_screen.dart';
import '../../navigation/main_navigation.dart';
import '../../risk_profiling/screens/risk_profiling_screen.dart';
import '../../portfolio/screens/portfolio_builder_screen.dart';
import '../../risk_profiling/models/risk_question.dart';
import '../../../core/config/demo_flags.dart';
import '../../../core/services/mock_data_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  VideoPlayerController? _videoController;
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _initializeVideo();
    
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));

    _controller.forward();
    
    // Don't auto-navigate - let user click "Get Started" to proceed
    // This ensures users can always access the sign-in screen
    // _checkAuthState() will be called when user clicks "Get Started"
  }

  Future<void> _checkAuthState() async {
    // Wait a bit more to ensure Firebase is fully initialized
    await Future.delayed(const Duration(milliseconds: 500));
    
    if (!mounted) return;
    
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      
      // Double-check: verify user is actually authenticated
      // by checking if we can access the user ID
      final isAuthenticated = authProvider.isAuthenticated && 
                              authProvider.userId != null &&
                              authProvider.userId!.isNotEmpty;
      
      if (!isAuthenticated) {
        // User not logged in, go to sign in
        if (mounted) {
          _handleGetStarted();
        }
        return;
      }

      // User is authenticated, check onboarding status
      final onboardingService = ServiceLocator().onboardingService;
      final onboardingStatus = await onboardingService.getOnboardingStatus();
      
      if (!mounted) return;

      // CRITICAL: Seed mock data for demo/presentation before navigating
      final userId = authProvider.userId ?? 'demo-user';
      debugPrint('🎬 Seeding mock data for authenticated user: $userId');
      try {
        final mockDataService = MockDataService();
        await mockDataService.seedAllMockData(userId: userId);
        debugPrint('✅ Mock data seeded successfully');
      } catch (e) {
        debugPrint('⚠️ Error seeding mock data: $e');
        // Continue anyway - don't block navigation
      }

      // Route based on onboarding status
      // Be lenient - if Firestore is unavailable, default to MainNavigation
      switch (onboardingStatus) {
        case OnboardingStatus.notStarted:
          // No risk profile - go to risk profiling
          Navigator.of(context).pushReplacement(
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) =>
                  const RiskProfilingScreen(),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
                return FadeThroughTransition(
                  animation: animation,
                  secondaryAnimation: secondaryAnimation,
                  child: child,
                );
              },
              transitionDuration: const Duration(milliseconds: 500),
            ),
          );
          break;
        case OnboardingStatus.profileComplete:
          // Risk profile complete but no portfolio - go to main app
          // User can access portfolio builder from dashboard
          // This prevents getting stuck if portfolio creation failed
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => const MainNavigation(),
            ),
          );
          break;
        case OnboardingStatus.portfolioComplete:
          // Fully onboarded - go to main app
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => const MainNavigation(),
            ),
          );
          break;
      }
    } catch (e) {
      // If there's any error checking auth/onboarding, go to sign in
      debugPrint('Error checking auth/onboarding state: $e');
      if (mounted) {
        _handleGetStarted();
      }
    }
  }

  Future<void> _initializeVideo() async {
    // .mov is unreliable in browsers; Appetize MVP omits the large asset from the zip.
    if (kOfflineDemoMvp) {
      if (mounted) setState(() {});
      return;
    }
    try {
      _videoController = VideoPlayerController.asset('assets/videos/MVI_0434_Bee_lotus.mov');
      await _videoController!.initialize();
      _videoController!.setLooping(true);
      _videoController!.setVolume(0);
      _videoController!.play();
      setState(() {});
    } catch (e) {
      debugPrint('Video not found: $e');
      _videoController = null;
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _handleGetStarted() async {
    // First check if user is already authenticated
    // If so, route to appropriate screen based on onboarding status
    // If not, go to sign-in screen
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final isAuthenticated = authProvider.isAuthenticated && 
                              authProvider.userId != null &&
                              authProvider.userId!.isNotEmpty;
      
      if (isAuthenticated) {
        // User is authenticated, check onboarding and route accordingly
        await _checkAuthState();
      } else {
        // User not authenticated, go to sign-in screen
        if (mounted) {
          Navigator.of(context).pushReplacement(
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) =>
                  const SignInScreen(),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
                return FadeThroughTransition(
                  animation: animation,
                  secondaryAnimation: secondaryAnimation,
                  child: child,
                );
              },
              transitionDuration: const Duration(milliseconds: 500),
            ),
          );
        }
      }
    } catch (e) {
      // On error, go to sign-in screen
      if (mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                const SignInScreen(),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return FadeThroughTransition(
                animation: animation,
                secondaryAnimation: secondaryAnimation,
                child: child,
              );
            },
            transitionDuration: const Duration(milliseconds: 500),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background Video - FULL SCREEN, LOOPING
          if (_videoController != null && _videoController!.value.isInitialized)
            SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _videoController!.value.size.width,
                  height: _videoController!.value.size.height,
                  child: VideoPlayer(_videoController!),
                ),
              ),
            )
          else
            Container(
              color: AppColors.charcoal,
            ),

          // Content Overlay
          SafeArea(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Opacity(
                  opacity: _fadeAnimation.value,
                  child: Column(
                    children: [
                      // Spacer to push content to center
                      const Spacer(),
                      
                      // Centered App Title - OUTLINE FONT (subtle, inspired by MUBI GO)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.screenPadding,
                        ),
                        child: _OutlinedText(
                          text: 'Savvy Bee Invest',
                          fontSize: 64,
                          strokeWidth: 1.5,
                          strokeColor: AppColors.white.withOpacity(0.9),
                        ),
                      ),
                      
                      // Spacer to push button to bottom
                      const Spacer(),
                      
                      // Get Started - JUST TEXT, NO BACKGROUND
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
                        child: TextButton(
                          onPressed: _handleGetStarted,
                          style: TextButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor: AppColors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xl,
                              vertical: AppSpacing.md,
                            ),
                          ),
                          child: _OutlinedText(
                            text: 'Get Started',
                            fontSize: 18,
                            strokeWidth: 1.0,
                            strokeColor: AppColors.white.withOpacity(0.9),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Outlined Text Widget - Creates subtle stroke outline effect
class _OutlinedText extends StatelessWidget {
  final String text;
  final double fontSize;
  final double strokeWidth;
  final Color strokeColor;
  final FontWeight fontWeight;

  const _OutlinedText({
    required this.text,
    required this.fontSize,
    required this.strokeWidth,
    required this.strokeColor,
    this.fontWeight = FontWeight.w700,
  });

  @override
  Widget build(BuildContext context) {
    // Adjust letter spacing based on font size
    final letterSpacing = fontSize > 50 ? -1.0 : 0.0;
    
    return Stack(
      alignment: Alignment.center,
      children: [
        // Outline/Stroke layer
        Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: fontWeight,
            height: 1.1,
            letterSpacing: letterSpacing,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth
              ..color = strokeColor,
          ),
        ),
        // Filled layer (very subtle fill for depth)
        Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: fontWeight,
            height: 1.1,
            letterSpacing: letterSpacing,
            color: strokeColor.withOpacity(0.2), // Very subtle fill
          ),
        ),
      ],
    );
  }
}

