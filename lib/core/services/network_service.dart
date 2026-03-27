import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../errors/app_exceptions.dart';

/// Network connectivity state
enum NetworkStatus {
  connected,
  disconnected,
  unknown,
}

/// Network Service - Monitors network connectivity
class NetworkService {
  final Connectivity _connectivity = Connectivity();
  StreamController<NetworkStatus>? _statusController;
  StreamSubscription<ConnectivityResult>? _subscription;

  NetworkService() {
    _initialize();
  }

  /// Initialize network monitoring
  Future<void> _initialize() async {
    _statusController = StreamController<NetworkStatus>.broadcast();

    // Listen to connectivity changes
    _subscription = _connectivity.onConnectivityChanged.listen((result) {
      final status = _mapConnectivityResult(result);
      _statusController?.add(status);
    });

    // Get initial status
    final initialResult = await _connectivity.checkConnectivity();
    final initialStatus = _mapConnectivityResult(initialResult);
    _statusController?.add(initialStatus);
  }

  /// Map connectivity result to network status
  NetworkStatus _mapConnectivityResult(ConnectivityResult result) {
    // Handle both single ConnectivityResult (newer versions) and List (older versions)
    if (result == ConnectivityResult.none) {
      return NetworkStatus.disconnected;
    }
    
    return NetworkStatus.connected;
  }

  /// Get current network status
  Future<NetworkStatus> getNetworkStatus() async {
    try {
      final result = await _connectivity.checkConnectivity();
      return _mapConnectivityResult(result);
    } catch (e) {
      return NetworkStatus.unknown;
    }
  }

  /// Check if network is connected
  Future<bool> isConnected() async {
    final status = await getNetworkStatus();
    return status == NetworkStatus.connected;
  }

  /// Stream of network status changes
  Stream<NetworkStatus> get onStatusChanged {
    return _statusController?.stream ?? const Stream.empty();
  }

  /// Dispose resources
  void dispose() {
    _subscription?.cancel();
    _statusController?.close();
    _statusController = null;
    _subscription = null;
  }
}

/// Network-aware exception
class NetworkUnavailableException extends NetworkException {
  const NetworkUnavailableException()
      : super('Network is unavailable. Please check your connection.');
}

