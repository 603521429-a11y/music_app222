import 'dart:async';
import 'package:flutter/foundation.dart';

class RetryHelper {
  static Future<T> retry<T>({
    required Future<T> Function() operation,
    int maxRetries = 3,
    Duration delay = const Duration(seconds: 1),
    bool Function(Exception)? shouldRetry,
    void Function(int attempt, Exception error)? onRetry,
  }) async {
    int attempt = 0;
    
    while (attempt < maxRetries) {
      attempt++;
      
      try {
        return await operation();
      } catch (e) {
        final exception = e is Exception ? e : Exception(e.toString());
        
        if (shouldRetry != null && !shouldRetry(exception)) {
          rethrow;
        }
        
        if (attempt >= maxRetries) {
          rethrow;
        }
        
        onRetry?.call(attempt, exception);
        
        final waitTime = delay * (attempt);
        debugPrint('重试 $attempt/$maxRetries  after ${waitTime.inSeconds}s...');
        await Future.delayed(waitTime);
      }
    }
    
    throw Exception('重试失败');
  }
  
  static bool isRetriableError(Exception e) {
    final errorStr = e.toString().toLowerCase();
    
    return errorStr.contains('timeout') ||
           errorStr.contains('network') ||
           errorStr.contains('connection') ||
           errorStr.contains('temporary') ||
           errorStr.contains('500') ||
           errorStr.contains('502') ||
           errorStr.contains('503') ||
           errorStr.contains('504');
  }
  
  static Future<T> webdavOperation<T>({
    required Future<T> Function() operation,
    required String operationName,
    int maxRetries = 3,
  }) async {
    return retry(
      operation: operation,
      maxRetries: maxRetries,
      delay: const Duration(seconds: 2),
      shouldRetry: isRetriableError,
      onRetry: (attempt, error) {
        debugPrint('WebDAV $operationName 失败 (尝试 $attempt): $error');
      },
    );
  }
}
