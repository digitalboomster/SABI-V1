import 'package:flutter/foundation.dart';

/// Compute Helper - Runs heavy computations in isolates
class ComputeHelper {
  /// Run computation in isolate
  static Future<R> compute<Q, R>(
    ComputeCallback<Q, R> callback,
    Q message, {
    String? debugLabel,
  }) async {
    return await compute(callback, message);
  }

  /// Run heavy computation
  static Future<R> run<Q, R>(
    R Function(Q) computation,
    Q input, {
    String? debugLabel,
  }) async {
    return await compute(computation, input);
  }

  /// Run batch computation
  static Future<List<R>> runBatch<Q, R>(
    R Function(Q) computation,
    List<Q> inputs, {
    String? debugLabel,
  }) async {
    final results = <R>[];
    
    // Process in batches to avoid overwhelming isolates
    const batchSize = 10;
    for (var i = 0; i < inputs.length; i += batchSize) {
      final batch = inputs.skip(i).take(batchSize).toList();
      final batchResults = await Future.wait(
        batch.map((input) => compute(computation, input)),
      );
      results.addAll(batchResults);
    }
    
    return results;
  }
}

