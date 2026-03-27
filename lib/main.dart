import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'firebase_options.dart';
import 'widgets/web_mobile_shell.dart';
import 'core/config/app_config.dart';
import 'core/config/demo_flags.dart';
import 'core/theme/app_theme.dart';
import 'core/providers/auth_provider.dart';
import 'core/providers/portfolio_provider.dart';
import 'core/providers/insights_provider.dart';
import 'core/providers/dashboard_provider.dart';
import 'core/providers/savings_provider.dart';
import 'core/di/service_locator.dart';
import 'core/services/mock_data_service.dart';
import 'features/auth/screens/splash_screen.dart';
import 'features/savings/services/smartsave_monitor_service.dart';
import 'features/demo/services/demo_mode_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Web demo MVP: no Firebase (local/mock data only).
  bool firebaseInitialized = false;
  if (!kOfflineDemoMvp) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      firebaseInitialized = true;
      if (kDebugMode) {
        debugPrint('✅ Firebase initialized successfully');
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('❌ Firebase initialization failed: $e');
        debugPrint('Stack trace: $stackTrace');
      }
    }
    if (!firebaseInitialized && kDebugMode) {
      debugPrint('⚠️ Firebase not initialized — native build may have limited features.');
    }
  } else if (kDebugMode) {
    debugPrint('🌐 Offline demo (web / Appetize) — Firebase skipped');
  }
  
  // Initialize app configuration (load .env file)
  await AppConfig.initialize();
  
  // Background monitor uses Firestore timestamps; skip on web demo.
  if (!kOfflineDemoMvp) {
    try {
      final monitorService = SmartSaveMonitorService();
      monitorService.startMonitoring();
      if (kDebugMode) {
        debugPrint('✅ SmartSaveMonitorService started');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('⚠️ SmartSaveMonitorService initialization failed: $e');
      }
    }
  }
  
  // Initialize Market Data Service
  try {
    await ServiceLocator().marketDataService.initialize();
    if (kDebugMode) {
      debugPrint('✅ MarketDataService initialized successfully');
    }
  } catch (e) {
    if (kDebugMode) {
      debugPrint('⚠️ MarketDataService initialization failed: $e');
    }
  }
  
  // Load demo scenario if demo mode is enabled
  await _loadDemoScenarioIfEnabled();
  
  runApp(const SavvyBeeApp());
}

/// Load demo scenario data if demo mode is enabled
Future<void> _loadDemoScenarioIfEnabled() async {
  try {
    final demoService = ServiceLocator().demoModeService;
    final isEnabled = await demoService.isDemoModeEnabled();
    
    if (isEnabled) {
      final scenario = await demoService.getCurrentScenario();
      if (scenario != null) {
        final scenarioData = await demoService.loadScenarioData(scenario.id);
        if (kDebugMode) {
          debugPrint('✅ Demo scenario "${scenario.name}" loaded');
          debugPrint('   Scenario data: ${scenarioData.keys.join(", ")}');
        }
        // Note: Scenario data will be used by MockDataService or providers
        // when they initialize. The data structure is ready for integration.
      }
    }
  } catch (e) {
    if (kDebugMode) {
      debugPrint('⚠️ Demo scenario loading failed: $e');
    }
    // Don't block app startup if demo mode fails
  }
}

class SavvyBeeApp extends StatelessWidget {
  const SavvyBeeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Auth Provider (must be first - other providers may depend on it)
        ChangeNotifierProvider(
          create: (_) => AuthProvider(),
        ),
        // Portfolio Provider (independent)
        ChangeNotifierProvider(
          create: (_) => PortfolioProvider(),
        ),
        // Insights Provider (independent)
        ChangeNotifierProvider(
          create: (_) => InsightsProvider(),
        ),
        // Dashboard Provider (depends on Portfolio Provider)
        ChangeNotifierProxyProvider<PortfolioProvider, DashboardProvider>(
          create: (_) => DashboardProvider(Provider.of<PortfolioProvider>(_, listen: false)),
          update: (_, portfolioProvider, previous) =>
              previous ?? DashboardProvider(portfolioProvider),
        ),
        // Savings Provider (independent)
        ChangeNotifierProvider(
          create: (_) => SavingsProvider(),
        ),
      ],
      child: MaterialApp(
        title: 'Savvy Bee Invest',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        themeMode: ThemeMode.light,
        builder: (context, child) =>
            WebMobileShell(child: child ?? const SizedBox.shrink()),
        home: const SplashScreen(),
      ),
    );
  }
}
