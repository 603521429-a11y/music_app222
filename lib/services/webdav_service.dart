import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:webdav_client/webdav_client.dart';
import '../models/song.dart';
import '../utils/error_handler.dart';
import '../utils/retry_helper.dart';

class WebDAVService extends ChangeNotifier {
  static const String _musicPath = '/music';
  static const List<String> _audioExtensions = ['.mp3', '.flac', '.wav', '.m4a'];
  static const Duration _timeout = Duration(seconds: 30);

  final _secureStorage = const FlutterSecureStorage();
  WebDavClient? _client;

  bool _isLoading = false;
  String? _errorMessage;
  List<Song> _songs = [];

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<Song> get songs => _songs;

  /// 检查是否已配置
  Future<bool> checkConfig() async {
    final server = await _secureStorage.read(key: 'webdav_server');
    final username = await _secureStorage.read(key: 'webdav_username');
    final password = await _secureStorage.read(key: 'webdav_password');

    return server != null && username != null && password != null;
  }

  /// 初始化客户端
  Future<bool> _initClient() async {
    final server = await _secureStorage.read(key: 'webdav_server');
    final username = await _secureStorage.read(key: 'webdav_username');
    final password = await _secureStorage.read(key: 'webdav_password');

    if (server == null || username == null || password == null) {
      _errorMessage = '未配置 WebDAV，请先配置';
      notifyListeners();
      return false;
    }

    try {
      _client = WebDavClient();
      final uri = Uri.parse(server);
      final port = uri.port == 0 ? (uri.scheme == 'https' ? 443 : 80) : uri.port;

      _client!.setConfig(
        server,
        username,
        password,
        port: port,
        protocol: uri.scheme == 'https' ? Protocol.https : Protocol.http,
      );

      // 测试连接
      await RetryHelper.webdavOperation(
        operation: () => _client!.readDir('/').timeout(_timeout),
        operationName: '连接测试',
      );

      return true;
    } on TimeoutException {
      _errorMessage = '连接超时，请检查网络或服务器地址';
      notifyListeners();
      return false;
    } catch (e) {
      final appException = ErrorHandler.handleWebDAVError(e, '连接');
      _errorMessage = appException.message;
      notifyListeners();
      return false;
    }
  }

  /// 扫描音乐文件
  Future<void> scanMusicFiles({bool refresh = false}) async {
    if (_isLoading) return;

    _isLoading = true;
    _errorMessage = null;
    if (refresh) _songs.clear();
    notifyListeners();

    try {
      final initialized = await RetryHelper.webdavOperation(
        operation: _initClient,
        operationName: '初始化客户端',
      );

      if (!initialized) {
        _isLoading = false;
        notifyListeners();
        return;
      }

      _songs = await RetryHelper.webdavOperation(
        operation: () => _scanDirectory(_musicPath),
        operationName: '扫描音乐文件',
      );

      _songs.sort((a, b) {
        final artistCompare = (a.artist ?? '').compareTo(b.artist ?? '');
        if (artistCompare != 0) return artistCompare;
        return (a.album ?? '').compareTo(b.album ?? '');
      });

      _errorMessage = null;
    } on TimeoutException {
      _errorMessage = '扫描超时，请检查网络连接';
    } on AppException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = '扫描失败: ${e.toString()}';
      debugPrint('扫描失败: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 递归扫描目录
  Future<List<Song>> _scanDirectory(String path) async {
    final songs = <Song>[];

    try {
      final files = await _client!.readDir(path).timeout(_timeout);

      for (final file in files) {
        final filePath = file.path;
        final fileName = file.name;

        if (file.isDir) {
          final subSongs = await _scanDirectory(filePath);
          songs.addAll(subSongs);
        } else {
          final isAudio = _audioExtensions.any(
            (ext) => fileName.toLowerCase().endsWith(ext),
          );

          if (isAudio) {
            songs.add(Song(
              path: filePath,
              fileName: fileName,
              fileSize: file.size,
              lastModified: file.modified,
            ));
          }
        }
      }
    } on TimeoutException {
      debugPrint('扫描目录超时: $path');
      rethrow;
    } catch (e) {
      debugPrint('扫描目录失败 $path: $e');
    }

    return songs;
  }

  /// 获取文件 URL
  Future<String?> _getFileUrl(String path) async {
    try {
      final server = await _secureStorage.read(key: 'webdav_server');
      if (server == null) return null;

      return '$server$path';
    } catch (e) {
      debugPrint('生成文件 URL 失败: $e');
      return null;
    }
  }

  /// 获取认证头
  Future<Map<String, String>> _getAuthHeaders() async {
    final username = await _secureStorage.read(key: 'webdav_username');
    final password = await _secureStorage.read(key: 'webdav_password');

    if (username == null || password == null) {
      return {};
    }

    final credentials = base64Encode(utf8.encode('$username:$password'));

    return {
      'Authorization': 'Basic $credentials',
      'User-Agent': 'MusicApp/1.0',
    };
  }

  @override
  void dispose() {
    _client = null;
    super.dispose();
  }
}
