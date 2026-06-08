import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:flutter/foundation.dart';
import '../models/song.dart';

enum PlayMode {
  sequential,
  shuffle,
  singleLoop,
}

class AudioPlayerHandler extends BaseAudioHandler 
    with QueueHandler, SeekHandler {
  final AudioPlayer _player = AudioPlayer();
  
  List<Song> _playlist = [];
  int _currentIndex = -1;
  
  PlayMode _playMode = PlayMode.sequential;
  List<int> _shuffleIndices = [];
  int _shuffleIndex = 0;
  
  Song? get currentSong => 
      _currentIndex >= 0 && _currentIndex < _playlist.length
          ? _playlist[_currentIndex]
          : null;
  
  AudioPlayerHandler() {
    _init();
  }
  
  void _init() {
    _player.playbackEventStream.listen(_broadcastState);
    
    _player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) {
        _handlePlaybackComplete();
      }
    });
  }
  
  void setPlaylist(List<Song> songs, {int initialIndex = 0}) {
    _playlist = List.from(songs);
    _currentIndex = initialIndex.clamp(0, songs.length - 1);
    _updateMediaItem();
    
    if (_playMode == PlayMode.shuffle) {
      _generateShuffleIndices();
    }
  }
  
  Future<void> playAtIndex(int index) async {
    if (index < 0 || index >= _playlist.length) return;
    
    _currentIndex = index;
    
    try {
      final song = _playlist[index];
      final audioSource = await _createAudioSource(song);
      
      if (audioSource != null) {
        await _player.setAudioSource(audioSource);
        await _player.play();
        _updateMediaItem();
        _updatePlaybackState();
      }
    } catch (e) {
      debugPrint('播放失败: $e');
    }
  }
  
  Future<AudioSource?> _createAudioSource(Song song) async {
    try {
      final url = 'https://your-nas.com${song.path}';
      
      return AudioSource.uri(
        Uri.parse(url),
        tag: MediaItem(
          id: song.path,
          title: song.displayTitle,
          artist: song.displayArtist,
          album: song.displayAlbum,
        ),
      );
    } catch (e) {
      debugPrint('创建音频源失败: $e');
      return null;
    }
  }
  
  void _updateMediaItem() {
    final song = currentSong;
    if (song == null) return;
    
    mediaItem.add(MediaItem(
      id: song.path,
      title: song.displayTitle,
      artist: song.displayArtist,
      album: song.displayAlbum,
      duration: _player.duration,
    ));
  }
  
  void _updatePlaybackState() {
    final controls = [
      MediaControl.skipToPrevious,
      _player.playing ? MediaControl.pause : MediaControl.play,
      MediaControl.skipToNext,
      MediaControl.stop,
    ];
    
    playbackState.add(PlaybackState(
      controls: controls,
      systemActions: const {
        MediaAction.seek,
      },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: _getProcessingState(_player.processingState),
      playing: _player.playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
      queueIndex: _currentIndex,
    ));
  }
  
  AudioProcessingState _getProcessingState(ProcessingState state) {
    switch (state) {
      case ProcessingState.idle:
        return AudioProcessingState.idle;
      case ProcessingState.loading:
        return AudioProcessingState.loading;
      case ProcessingState.buffering:
        return AudioProcessingState.buffering;
      case ProcessingState.ready:
        return AudioProcessingState.ready;
      case ProcessingState.completed:
        return AudioProcessingState.completed;
    }
  }
  
  void _handlePlaybackComplete() {
    switch (_playMode) {
      case PlayMode.sequential:
      case PlayMode.shuffle:
        skipToNext();
        break;
      case PlayMode.singleLoop:
        playAtIndex(_currentIndex);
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
  
  void setPlayMode(PlayMode mode) {
    _playMode = mode;
    if (mode == PlayMode.shuffle) {
      _generateShuffleIndices();
    }
  }
  
  void _broadcastState(PlaybackEvent event) {
    _updatePlaybackState();
  }
  
  @override
  Future<void> play() async {
    await _player.play();
    _updatePlaybackState();
  }
  
  @override
  Future<void> pause() async {
    await _player.pause();
    _updatePlaybackState();
  }
  
  @override
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }
  
  @override
  Future<void> seek(Duration position) async {
    await _player.seek(position);
  }
  
  @override
  Future<void> skipToNext() async {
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
    
    await playAtIndex(nextIndex);
  }
  
  @override
  Future<void> skipToPrevious() async {
    if (_playlist.isEmpty) return;
    
    if (_player.position.inSeconds > 3) {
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
    
    await playAtIndex(prevIndex);
  }
  
  @override
  Future<void> playFromMediaId(String mediaId) async {
    final index = _playlist.indexWhere((song) => song.path == mediaId);
    if (index >= 0) {
      await playAtIndex(index);
    }
  }
  
  @override
  Future<void> click([MediaButton button = MediaButton.media]) async {
    switch (button) {
      case MediaButton.media:
        if (_player.playing) {
          await pause();
        } else {
          await play();
        }
        break;
      case MediaButton.next:
        await skipToNext();
        break;
      case MediaButton.previous:
        await skipToPrevious();
        break;
    }
  }
}
