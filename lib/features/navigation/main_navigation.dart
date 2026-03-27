import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/di/service_locator.dart';
import '../../core/services/onboarding_service.dart';
import '../../core/services/mock_data_service.dart';
import '../../core/providers/auth_provider.dart';
import 'package:provider/provider.dart';
import '../dashboard/screens/dashboard_screen.dart';
import '../discovery/screens/asset_discovery_screen.dart';
import '../portfolio/screens/trading_screen.dart';
import '../activity/screens/activity_screen.dart';
import '../account/screens/account_screen.dart';
import '../insights/screens/insights_screen.dart';

/// Main Navigation Wrapper with Premium Bottom Navigation Bar
class MainNavigation extends StatefulWidget {
  final int? initialIndex;

  const MainNavigation({super.key, this.initialIndex});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  late AnimationController _animationController;

  final List<Widget> _screens = [
    const DashboardScreen(), // HOME
    const AssetDiscoveryScreen(), // DISCOVER
    const TradingScreen(), // TRADE
    const InsightsScreen(), // INSIGHTS
    const ActivityScreen(), // ACTIVITY
    const AccountScreen(), // ACCOUNT
  ];

  late   final List<_NavItem> _navItems = const [
    _NavItem(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Home',
    ),
    _NavItem(
      icon: Icons.search_rounded,
      activeIcon: Icons.search_rounded,
      label: 'Discover',
    ),
    _NavItem(
      icon: Icons.swap_horiz_rounded,
      activeIcon: Icons.swap_horiz_rounded,
      label: 'Trade',
    ),
    _NavItem(
      icon: Icons.insights_outlined,
      activeIcon: Icons.insights_rounded,
      label: 'Insights',
    ),
    _NavItem(
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
      label: 'Activity',
    ),
    _NavItem(
      icon: Icons.person_outline,
      activeIcon: Icons.person_rounded,
      label: 'Account',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    
    // Check onboarding status on init
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkOnboardingStatus();
      _seedMockDataForDemo();
      // Use initialIndex if provided
      if (widget.initialIndex != null) {
        setState(() {
          _currentIndex = widget.initialIndex!;
        });
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }
  
  /// Seed mock data for demo presentation
  Future<void> _seedMockDataForDemo() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.userId ?? 'demo-user';
      
      // Seed all mock data in background
      final mockDataService = MockDataService();
      await mockDataService.seedAllMockData(userId: userId);
    } catch (e) {
      debugPrint('⚠️ Error seeding mock data: $e');
      // Don't block UI - seed data is optional for demo
    }
  }

  Future<void> _checkOnboardingStatus() async {
    try {
      final onboardingService = ServiceLocator().onboardingService;
      final status = await onboardingService.getOnboardingStatus()
          .timeout(
            const Duration(seconds: 3),
            onTimeout: () {
              return OnboardingStatus.profileComplete;
            },
          );
      
      if (!mounted) return;

      if (kDebugMode) {
        debugPrint('Onboarding status in MainNavigation: $status');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error checking onboarding status in MainNavigation: $e');
      }
    }
  }

  void _switchToTab(int index) {
    if (index >= 0 && index < _screens.length && index != _currentIndex) {
      _animationController.forward(from: 0.0).then((_) {
        _animationController.reverse();
      });
      setState(() {
        _currentIndex = index;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: _buildPremiumNavBar(isDark),
    );
  }

  Widget _buildPremiumNavBar(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
            spreadRadius: 0,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Container(
          height: 70,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: AppSpacing.xs),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(
              _navItems.length,
              (index) => _buildPremiumNavItem(
                item: _navItems[index],
                index: index,
                isDark: isDark,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPremiumNavItem({
    required _NavItem item,
    required int index,
    required bool isDark,
  }) {
    final bool isSelected = _currentIndex == index;
    final Color accent = isDark ? AppColors.brandMint : AppColors.brandPrimary;
    
    return Expanded(
      child: GestureDetector(
        onTap: () => _switchToTab(index),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            color: isSelected
                ? accent.withValues(alpha: 0.08)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isSelected ? item.activeIcon : item.icon,
                size: 22,
                color: isSelected
                    ? accent
                    : (isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary),
              ),
              const SizedBox(height: 4),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelSmall.copyWith(
                  color: isSelected
                      ? accent
                      : (isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary),
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  fontSize: 11,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}
