import 'dart:async';
import 'dart:collection';
import 'package:flutter/foundation.dart';

/// Rate Limiter Service
/// Prevents hitting API rate limits by queuing and throttling requests
class RateLimiter {
  final int maxRequestsPerWindow;
  final Duration windowDuration;
  final List<DateTime> _requestTimestamps = [];
  final Queue<_QueuedRequest> _queue = Queue<_QueuedRequest>();
  bool _isProcessing = false;

  RateLimiter({
    this.maxRequestsPerWindow = 5,
    this.windowDuration = const Duration(minutes: 1),
  });

  /// Execute a request with rate limiting
  Future<T> execute<T>(
    Future<T> Function() request, {
    String? identifier,
  }) async {
    final completer = Completer<T>();
    _queue.add(_QueuedRequest(
      completer: completer,
      request: request,
      identifier: identifier ?? 'default',
      timestamp: DateTime.now(),
    ));

    _processQueue();
    return completer.future;
  }

  void _processQueue() async {
    if (_isProcessing || _queue.isEmpty) return;
    _isProcessing = true;

    while (_queue.isNotEmpty) {
      // Remove old timestamps outside the window
      final now = DateTime.now();
      _requestTimestamps.removeWhere(
        (timestamp) => now.difference(timestamp) > windowDuration,
      );

      // Wait if we've hit the rate limit
      if (_requestTimestamps.length >= maxRequestsPerWindow) {
        final oldestRequest = _requestTimestamps.first;
        final waitTime = windowDuration - now.difference(oldestRequest);
        if (waitTime.inMilliseconds > 0) {
          final waitSeconds = waitTime.inSeconds + 1;
          debugPrint('⏳ Rate limit reached. Waiting ${waitSeconds}s before next request...');
          await Future.delayed(waitTime + const Duration(seconds: 1));
          // Clean up old timestamps after waiting
          _requestTimestamps.removeWhere(
            (timestamp) => now.difference(timestamp) > windowDuration,
          );
        }
      }

      // Process the next request
      if (_queue.isEmpty) break;
      
      final queuedRequest = _queue.removeFirst();
      _requestTimestamps.add(DateTime.now());

      try {
        final result = await queuedRequest.request();
        if (!queuedRequest.completer.isCompleted) {
          queuedRequest.completer.complete(result);
        }
      } catch (e) {
        if (!queuedRequest.completer.isCompleted) {
          queuedRequest.completer.completeError(e);
        }
      }
    }

    _isProcessing = false;
  }

  /// Get current queue size
  int get queueSize => _queue.length;

  /// Clear the queue
  void clear() {
    while (_queue.isNotEmpty) {
      _queue.removeFirst().completer.completeError(
        Exception('Rate limiter cleared'),
      );
    }
  }
}

class _QueuedRequest {
  final Completer completer;
  final Future Function() request;
  final String identifier;
  final DateTime timestamp;

  _QueuedRequest({
    required this.completer,
    required this.request,
    required this.identifier,
    required this.timestamp,
  });
}

/// Global rate limiter instances for different services
class RateLimiters {
  static final RateLimiter firestore = RateLimiter(
    maxRequestsPerWindow: 100,
    windowDuration: const Duration(minutes: 1),
  );
}

