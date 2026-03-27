import 'package:flutter/foundation.dart';
import '../interfaces/insights_repository.dart';
import '../models/load_state.dart';
import '../../features/behavioral_intervention/models/intervention.dart';
import '../../features/insights/models/predictive_alert.dart';
import '../../features/insights/services/enhanced_predictive_alerts_service.dart';
import '../di/service_locator.dart';

/// Insights Provider - State Management for Insights & Alerts
class InsightsProvider extends ChangeNotifier {
  final IInsightsRepository _repository;
  final EnhancedPredictiveAlertsService _predictiveAlertsService;
  
  LoadState<List<Intervention>> _alertsState = const LoadingState();
  LoadState<List<PredictiveAlert>> _predictiveAlertsState = const LoadingState();

  InsightsProvider({
    IInsightsRepository? repository,
    EnhancedPredictiveAlertsService? predictiveAlertsService,
  })  : _repository = repository ?? ServiceLocator().insightsRepository,
        _predictiveAlertsService = predictiveAlertsService ?? 
            ServiceLocator().enhancedPredictiveAlertsService;

  /// Current alerts state
  LoadState<List<Intervention>> get alertsState => _alertsState;

  /// Current alerts (if loaded)
  List<Intervention> get currentAlerts => 
      _alertsState is SuccessState<List<Intervention>>
          ? (_alertsState as SuccessState<List<Intervention>>).data
          : [];

  /// Load alerts/interventions
  Future<void> loadAlerts() async {
    _alertsState = const LoadingState();
    notifyListeners();

    try {
      final alerts = await _repository.getAlerts();
      
      if (alerts.isEmpty) {
        _alertsState = const EmptyState();
      } else {
        _alertsState = SuccessState(alerts);
      }
    } catch (e) {
      _alertsState = ErrorState(
        'Failed to load alerts',
        error: e,
      );
    }
    
    notifyListeners();
  }

  /// Refresh alerts
  Future<void> refreshAlerts() async {
    await loadAlerts();
  }

  /// Current predictive alerts state
  LoadState<List<PredictiveAlert>> get predictiveAlertsState => _predictiveAlertsState;

  /// Current predictive alerts (if loaded)
  List<PredictiveAlert> get currentPredictiveAlerts => 
      _predictiveAlertsState is SuccessState<List<PredictiveAlert>>
          ? (_predictiveAlertsState as SuccessState<List<PredictiveAlert>>).data
          : [];

  /// Load predictive alerts (7-day forecasts)
  Future<void> loadPredictiveAlerts() async {
    _predictiveAlertsState = const LoadingState();
    notifyListeners();

    try {
      final alerts = await _predictiveAlertsService.getPredictiveAlerts();
      
      if (alerts.isEmpty) {
        _predictiveAlertsState = const EmptyState();
      } else {
        _predictiveAlertsState = SuccessState(alerts);
      }
    } catch (e) {
      _predictiveAlertsState = ErrorState(
        'Failed to load predictive alerts',
        error: e,
      );
    }
    
    notifyListeners();
  }

  /// Refresh predictive alerts
  Future<void> refreshPredictiveAlerts() async {
    await loadPredictiveAlerts();
  }

  /// Load both regular and predictive alerts
  Future<void> loadAllAlerts() async {
    await Future.wait([
      loadAlerts(),
      loadPredictiveAlerts(),
    ]);
  }
}

