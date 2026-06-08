import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/player_provider.dart';
import '../providers/favorites_provider.dart';

class FullscreenPlayerScreen extends StatefulWidget {
  const FullscreenPlayerScreen({super.key});

  @override
  State<FullscreenPlayerScreen> createState() => _FullscreenPlayerScreenState();
}

class _FullscreenPlayerScreenState extends State<FullscreenPlayerScreen> {
  bool _isSeeking = false;
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<PlayerProvider>(
        builder: (context, player, child) {
          final song = player.currentSong;
          
          if (song == null) {
            return const Center(
              child: Text('暂无播放歌曲'),
            );
          }
          
          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Theme.of(context).primaryColor.withOpacity(0.8),
                  Theme.of(context).colorScheme.surface,
                ],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  _buildTopBar(context, player),
                  const SizedBox(height: 40),
                  _buildAlbumArt(song),
                  const SizedBox(height: 40),
                  _buildSongInfo(song),
                  const Spacer(),
                  _buildProgressBar(player),
                  const SizedBox(height: 20),
                  _buildPlayControls(player),
                  const SizedBox(height: 40),
                  _buildBottomOptions(player),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
  
  Widget _buildTopBar(BuildContext context, PlayerProvider player) {
    return Consumer<FavoritesProvider>(
      builder: (context, favoritesProvider, child) {
        final song = player.currentSong;
        final isFavorite = song != null && 
            favoritesProvider.isFavorite(song.path);
        
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.keyboard_arrow_down, size: 32),
                onPressed: () => Navigator.of(context).pop(),
              ),
              const Text('在线播放', style: TextStyle(fontSize: 14)),
              Row(
                children: [
                  if (song != null)
                    IconButton(
                      icon: Icon(
                        isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: isFavorite ? Colors.red : null,
                      ),
                      onPressed: () {
                        favoritesProvider.toggleFavorite(song);
                      },
                    ),
                  IconButton(
                    icon: const Icon(Icons.more_vert),
                    onPressed: () {
                      // 显示更多选项
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
  
  Widget _buildAlbumArt(song) {
    return Container(
      width: 300,
      height: 300,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          color: Colors.grey.shade200,
          child: const Icon(
            Icons.music_note,
            size: 120,
            color: Colors.grey,
          ),
        ),
      ),
    );
  }
  
  Widget _buildSongInfo(song) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          Text(
            song.displayTitle,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            song.displayArtist,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
  
  Widget _buildProgressBar(PlayerProvider player) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: Theme.of(context).primaryColor,
              inactiveTrackColor: Colors.grey.shade300,
              thumbColor: Theme.of(context).primaryColor,
              overlayColor: Theme.of(context).primaryColor.withOpacity(0.2),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            ),
            child: Slider(
              value: player.progress.clamp(0.0, 1.0),
              onChanged: (value) {
                setState(() {
                  _isSeeking = true;
                });
                final position = Duration(
                  milliseconds: (value * player.duration.inMilliseconds).round(),
                );
                player.seek(position);
              },
              onChangeEnd: (value) {
                setState(() {
                  _isSeeking = false;
                });
              },
            ),
          ),
          
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  player.formatDuration(player.position),
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
                Text(
                  player.formatDuration(player.duration),
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildPlayControls(PlayerProvider player) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconButton(
          icon: _getPlayModeIcon(player.playMode),
          iconSize: 28,
          onPressed: () => player.togglePlayMode(),
        ),
        
        IconButton(
          icon: const Icon(Icons.skip_previous, size: 48),
          onPressed: player.previous,
        ),
        
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Theme.of(context).primaryColor,
          ),
          child: IconButton(
            icon: _getPlayPauseIcon(player),
            iconSize: 36,
            color: Colors.white,
            onPressed: () {
              if (player.isPlaying) {
                player.pause();
              } else {
                if (player.currentIndex >= 0) {
                  player.resume();
                } else if (player.playlist.isNotEmpty) {
                  player.play(0);
                }
              }
            },
          ),
        ),
        
        IconButton(
          icon: const Icon(Icons.skip_next, size: 48),
          onPressed: player.next,
        ),
        
        IconButton(
          icon: const Icon(Icons.favorite_border, size: 28),
          onPressed: () {
            // 添加到收藏
          },
        ),
      ],
    );
  }
  
  Widget _buildBottomOptions(PlayerProvider player) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          IconButton(
            icon: const Icon(Icons.lyrics),
            onPressed: () {
              // 显示歌词
            },
          ),
          
          IconButton(
            icon: const Icon(Icons.queue_music),
            onPressed: () {
              // 显示播放列表
            },
          ),
          
          IconButton(
            icon: const Icon(Icons.tune),
            onPressed: () {
              // 显示更多设置
            },
          ),
        ],
      ),
    );
  }
  
  Widget _getPlayModeIcon(PlayMode mode) {
    switch (mode) {
      case PlayMode.sequential:
        return const Icon(Icons.repeat);
      case PlayMode.shuffle:
        return const Icon(Icons.shuffle);
      case PlayMode.singleLoop:
        return const Icon(Icons.repeat_one);
    }
  }
  
  Widget _getPlayPauseIcon(PlayerProvider player) {
    if (player.isLoading || player.isBuffering) {
      return SizedBox(
        width: 28,
        height: 28,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      );
    }
    
    return Icon(
      player.isPlaying ? Icons.pause : Icons.play_arrow,
    );
  }
}
