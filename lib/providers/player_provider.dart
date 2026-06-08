import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/song.dart';
import '../utils/error_handler.dart';
import '../utils/retry_helper.dart';

enum PlayMode {
  sequential,
  shuffle,
  singleLoop,
}

class PlayerProvider extends ChangeNotifier {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final _secureStorage = const FlutterSecureStorage();
  
  List<Song> _playlist = [];
  int _currentIndex = -1;
  
  bool _isPlaying = false;
  bool _isLoading = false;
  bool _isBuffering = false;
  
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  
  PlayMode _playMode = PlayMode.sequential;
  
  List<int> _shuffleIndices = [];
  int _shuffleIndex = 0;
  
  int _playbackRetryCount = 0;
  static const int _maxPlaybackRetries = 3;
  
  List<Song> get playlist => _playlist;
  Song? get currentSong => 
      _currentIndex >= 0 && _currentIndex < _playlist.length
          ? _playlist[_currentIndex]
          : null;
  int get currentIndex => _currentIndex;
  bool get isPlaying => _isPlaying;
  bool get isLoading => _isLoading;
  bool get isBuffering => _isBuffering;
  PlayMode get playMode => _playMode;
  Duration get position => _position;
  Duration get duration => _duration;
  double get progress => 
      _duration.inMilliseconds > 0
          ? _position.inMilliseconds / _duration.inMilliseconds
          : 0.0;
  
  PlayerProvider() {
    _initAudioPlayer();
  }
  
  void _initAudioPlayer() {
    _audioPlayer.playerStateStream.listen((state) {
      _isPlaying = state.playing;
      _isLoading = state.processingState == ProcessingState.loading;
      _isBuffering = state.processingState == ProcessingState.buffering;
      
      if (state.processingState == ProcessingState.completed) {
        _handlePlaybackComplete();
      }
      
      notifyListeners();
    });
    
    _audioPlayer.positionStream.listen((position) {
      _position = position;
      notifyListeners();
    });
    
    _audioPlayer.durationStream.listen((duration) {
      if (duration != null) {
        _duration = duration;
        notifyListeners();
      }
    });
    
    _audioPlayer.playbackEventStream.listen(
      (event) {},
      onError: (Object e, StackTrace st) {
        debugPrint('播放错误: $e');
        _handlePlaybackError(e);
      },
    );
  }
  
  void _handlePlaybackError(dynamic error) {
    _isLoading = false;
    _isBuffering = false;
    
    if (_playbackRetryCount < _maxPlaybackRetries) {
      _playbackRetryCount++;
      debugPrint('播放失败，重试 $_playbackRetryCount/$_maxPlaybackRetries...');
      
      Future.delayed(Duration(seconds: _playbackRetryCount), () {
        if (_currentIndex >= 0) {
          play(_currentIndex);
        }
      });
    } else {
      debugPrint('播放失败，跳过当前曲目');
      _playbackRetryCount = 0;
      
      Future.delayed(const Duration(seconds: 1), () {
        next();
      });
    }
    
    notifyListeners();
  }
  
  void setPlaylist(List<Song> songs, {int initialIndex = 0}) {
    _playlist = List.from(songs);
    _currentIndex = initialIndex.clamp(0, songs.length - 1);
    _playbackRetryCount = 0;
    
    if (_playMode == PlayMode.shuffle) {
      _generateShuffleIndices();
    }
    
    notifyListeners();
  }
  
  Future<void> play(int index) async {
    if (index < 0 || index >= _playlist.length) return;
    
    _currentIndex = index;
    _isLoading = true;
    _playbackRetryCount = 0;
    notifyListeners();
    
    try {
      final song = _playlist[index];
      
      final audioSource = await RetryHelper.webdavOperation(
        operation: () => _createAudioSource(song),
        operationName: '创建音频源',
        maxRetries: 2,
      );
      
      if (audioSource == null) {
        throw Exception('无法创建音频源');
      }
      
      await _audioPlayer.setAudioSource(audioSource);
      await _audioPlayer.play();
      
    } on TimeoutException {
      _handlePlaybackError('timeout');
    } on AppException catch (e) {
      debugPrint('播放失败: ${e.message}');
      _handlePlaybackError(e);
    } catch (e) {
      debugPrint('播放失败: $e');
      _handlePlaybackError(e);
    }
  }
  
  Future<AudioSource?> _createAudioSource(Song song) async {
    try {
      final url = await _getSongUrl(song);
      final headers = await _getAuthHeaders();
      
      if (url == null) {
        debugPrint('无法生成歌曲 URL');
        return null;
      }
      
      debugPrint('加载音频: $url');
      
      return LockCachingAudioSource(
        Uri.parse(url),
        headers: headers,
      );
    } catch (e) {
      debugPrint('创建音频源失败: $e');
      return null;
    }
  }
  
  Future<String?> _getSongUrl(Song song) async {
    try {
      final server = await _secureStorage.read(key: 'webdav_server');
      if (server == null) return null;
      
      return '$server${song.path}';
    } catch (e) {
      debugPrint('生成 URL 失败: $e');
      return null;
    }
  }
  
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
  
  Future<void> pause() async {
    await _audioPlayer.pause();
    _isPlaying = false;
    notifyListeners();
  }
  
  Future<void> resume() async {
    if (_audioPlayer.audioSource != null) {
      await _audioPlayer.play();
      _isPlaying = true;
      notifyListeners();
    } else if (_currentIndex >= 0) {
      await play(_currentIndex);
    }
  }
  
  Future<void> next() async {
    if (_playlist.isEmpty) return;
    
    int nextIndex;
    
    if (_playMode == PlayMode.shuffle) {
      if (_shuffleIndex < _shuffleIndices.length - 1) {
        _shuffleIndex++;
        nextIndex = _shuffleIndices[_shuffleIndex];
      } else {
        _generateShuffleIndices();
        nextIndex = _shuffleIndices[0];
      }
    } else {
      nextIndex = (_currentIndex + 1) % _playlist.length;
    }
    
    await play(nextIndex);
  }
  
  Future<void> previous() async {
    if (_playlist.isEmpty) return;
    
    if (_position.inSeconds > 3) {
      await seek(Duration.zero);
      return;
    }
    
    int prevIndex;
    
    if (_playMode == PlayMode.shuffle) {
      if (_shuffleIndex > 0) {
        _shuffleIndex--;
        prevIndex = _shuffleIndices[_shuffleIndex];
      } else {
        prevIndex = _currentIndex;
      }
    } else {
      prevIndex = (_currentIndex - 1 + _playlist.length) % _playlist.length;
    }
    
    await play(prevIndex);
  }
  
  Future<void> seek(Duration position) async {
    await _audioPlayer.seek(position);
    _position = position;
    notifyListeners();
  }
  
  void togglePlayMode() {
    switch (_playMode) {
      case PlayMode.sequential:
        _playMode = PlayMode.shuffle;
        _generateShuffleIndices();
        break;
      case PlayMode.shuffle:
        _playMode = PlayMode.singleLoop;
        break;
      case PlayMode.singleLoop:
        _playMode = PlayMode.sequential;
        break;
    }
    notifyListeners();
  }
  
  void _handlePlaybackComplete() {
    _playbackRetryCount = 0;
    
    switch (_playMode) {
      case PlayMode.sequential:
      case PlayMode.shuffle:
        next();
        break;
      case PlayMode.singleLoop:
        play(_currentIndex);
        break;
    }
  }
  
  void _generateShuffleIndices() {
    _shuffleIndices = List.generate(_playlist.length, (i) => i);
    _shuffleIndices.shuffle();
    
    if (_currentIndex >= 0) {
      _shuffleIndices.remove(_currentIndex);
      _shuffleIndices.insert(0, _currentIndex);
    }
    
    _shuffleIndex = 0;
  }
  
  String formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
  
  String get progressText => 
      '${formatDuration(_position)} / ${formatDuration(_duration)}';
  
  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }
}
