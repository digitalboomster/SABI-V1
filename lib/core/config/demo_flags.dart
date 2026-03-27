import 'package:flutter/foundation.dart';

import 'app_config.dart';

/// Set at compile time for Appetize.io simulator uploads, e.g.:
/// `flutter build ios --simulator --dart-define=APPETIZE_DEMO=true`
const bool kAppetizeDemo =
    bool.fromEnvironment('APPETIZE_DEMO', defaultValue: false);

const bool _kAuthBypassDefine =
    bool.fromEnvironment('AUTH_BYPASS', defaultValue: false);

/// Email/password sign-in & sign-up skip Firebase; use mocks + fixed test uid.
/// Enable: `.env` → `AUTH_BYPASS=true`, or `flutter run --dart-define=AUTH_BYPASS=true`
bool get kAuthBypassForTesting =>
    _kAuthBypassDefine || AppConfig.isAuthBypassEnabled;

/// Shareable web build or Appetize MVP: skip Firebase-backed flows; use mocks.
bool get kOfflineDemoMvp => kIsWeb || kAppetizeDemo;
