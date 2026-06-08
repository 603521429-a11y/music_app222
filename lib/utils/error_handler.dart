import 'dart:io';
import 'package:flutter/material.dart';

class AppException implements Exception {
  final String message;
  final String? details;
  final ExceptionType type;
  
  AppException({
    required this.message,
    this.details,
    this.type = ExceptionType.unknown,
  });
  
  factory AppException.noNetwork() => AppException(
    message: '无网络连接',
    details: '请检查网络设置后重试',
    type: ExceptionType.network,
  );
  
  factory AppException.authFailed() => AppException(
    message: '认证失败',
    details: '请检查用户名和密码是否正确',
    type: ExceptionType.auth,
  );
  
  factory AppException.fileNotFound(String path) => AppException(
    message: '文件不存在',
    details: '无法找到文件: $path',
    type: ExceptionType.fileNotFound,
  );
  
  factory AppException.timeout() => AppException(
    message: '连接超时',
    details: '服务器响应时间过长，请稍后重试',
    type: ExceptionType.timeout,
  );
  
  factory AppException.serverError(int code) => AppException(
    message: '服务器错误',
    details: '服务器返回错误代码: $code',
    type: ExceptionType.server,
  );
  
  @override
  String toString() => 'AppException: $message (${details ?? ''})';
}

enum ExceptionType {
  network,
  auth,
  fileNotFound,
  timeout,
  server,
  unknown,
}

class ErrorHandler {
  static void showError(BuildContext context, dynamic error) {
    final message = getErrorMessage(error);
    final snackBar = SnackBar(
      content: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.white),
          const SizedBox(width: 8),
          Expanded(child: Text(message)),
        ],
      ),
      backgroundColor: Colors.red.shade600,
      duration: const Duration(seconds: 3),
    );
    
    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }
  
  static String getErrorMessage(dynamic error) {
    if (error is AppException) {
      return error.message;
    }
    
    if (error is SocketException) {
      return '网络连接失败，请检查网络设置';
    }
    
    final errorStr = error.toString().toLowerCase();
    
    if (errorStr.contains('timeout')) {
      return '连接超时，请稍后重试';
    }
    
    if (errorStr.contains('auth') || errorStr.contains('unauthorized')) {
      return '认证失败，请检查用户名和密码';
    }
    
    if (errorStr.contains('not found') || errorStr.contains('404')) {
      return '请求的资源不存在';
    }
    
    return '未知错误: ${error.toString()}';
  }
  
  static AppException handleWebDAVError(dynamic error, String operation) {
    final errorStr = error.toString().toLowerCase();
    
    if (errorStr.contains('timeout') || errorStr.contains('timed out')) {
      return AppException.timeout();
    }
    
    if (errorStr.contains('auth') || 
        errorStr.contains('unauthorized') || 
        errorStr.contains('403')) {
      return AppException.authFailed();
    }
    
    if (errorStr.contains('not found') || errorStr.contains('404')) {
      return AppException.fileNotFound(operation);
    }
    
    if (errorStr.contains('network') || errorStr.contains('connection')) {
      return AppException.noNetwork();
    }
    
    return AppException(
      message: '操作失败: $operation',
      details: error.toString(),
    );
  }
}
