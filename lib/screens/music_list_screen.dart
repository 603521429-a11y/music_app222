import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/webdav_service.dart';
import '../providers/player_provider.dart';
import '../providers/favorites_provider.dart';
import '../models/song.dart';
import 'favorites_screen.dart';
import 'fullscreen_player_screen.dart';

class MusicListScreen extends StatefulWidget {
  const MusicListScreen({super.key});

  @override
  State<MusicListScreen> createState() => _MusicListScreenState();
}

class _MusicListScreenState extends State<MusicListScreen> {
  String _searchQuery = '';
  
  @override
  void initState() {
    super.initState();
    Future.delayed(Duration.zero, () {
      Provider.of<WebDAVService>(context, listen: false).scanMusicFiles();
    });
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('音乐库'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              showSearch(
                context: context,
                delegate: MusicSearchDelegate(
                  Provider.of<WebDAVService>(context, listen: false),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.favorite),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const FavoritesScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              Provider.of<WebDAVService>(context, listen: false)
                  .scanMusicFiles(refresh: true);
            },
          ),
        ],
      ),
      body: Consumer<WebDAVService>(
        builder: (context, webdavService, child) {
          if (webdavService.isLoading) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('正在扫描音乐文件...'),
                ],
              ),
            );
          }
          
          if (webdavService.errorMessage != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    webdavService.errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red),
                  ),
                ],
              ),
            );
          }
          
          final songs = _searchQuery.isEmpty
              ? webdavService.songs
              : webdavService.songs.where((song) {
                  final query = _searchQuery.toLowerCase();
                  return song.displayTitle.toLowerCase().contains(query) ||
                         song.displayArtist.toLowerCase().contains(query) ||
                         song.displayAlbum.toLowerCase().contains(query);
                }).toList();
          
          if (songs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.music_off, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    '未找到音乐文件',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }
          
          return Column(
            children: [
              if (_searchQuery.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: TextField(
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: '搜索歌曲、艺术家...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                  ),
                ),
              
              Expanded(
                child: ListView.builder(
                  itemCount: songs.length,
                  itemBuilder: (context, index) {
                    final song = songs[index];
                    return _buildSongTile(song, context);
                  },
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: Consumer<PlayerProvider>(
        builder: (context, player, child) {
          final song = player.currentSong;
          if (song == null) return const SizedBox.shrink();
          
          return _buildBottomPlayer(player, song, context);
        },
      ),
    );
  }
  
  Widget _buildSongTile(Song song, BuildContext context) {
    return Consumer<FavoritesProvider>(
      builder: (context, favoritesProvider, child) {
        final isFavorite = favoritesProvider.isFavorite(song.path);
        
        return ListTile(
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Icon(Icons.music_note, color: Colors.grey),
          ),
          title: Text(
            song.displayTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            song.displayArtist,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (song.duration != null)
                Text(
                  _formatDuration(song.duration!),
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              IconButton(
                icon: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: isFavorite ? Colors.red : null,
                ),
                onPressed: () {
                  favoritesProvider.toggleFavorite(song);
                },
              ),
            ],
          ),
          onTap: () {
            final player = Provider.of<PlayerProvider>(context, listen: false);
            final webdavService = Provider.of<WebDAVService>(
              context,
              listen: false,
            );
            
            final index = webdavService.songs.indexWhere(
              (s) => s.path == song.path,
            );
            
            player.setPlaylist(webdavService.songs, initialIndex: index);
            player.play(index);
            
            // 打开全屏播放页面
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const FullscreenPlayerScreen(),
              ),
            );
          },
        );
      },
    );
  }
  
  Widget _buildBottomPlayer(
    PlayerProvider player,
    Song song,
    BuildContext context,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LinearProgressIndicator(
            value: player.progress.clamp(0.0, 1.0),
            backgroundColor: Colors.grey.shade300,
            valueColor: AlwaysStoppedAnimation<Color>(
              Theme.of(context).primaryColor,
            ),
            minHeight: 2,
          ),
          ListTile(
            leading: const Icon(Icons.music_note),
            title: Text(
              song.displayTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              song.displayArtist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: IconButton(
              icon: Icon(player.isPlaying ? Icons.pause : Icons.play_arrow),
              onPressed: () {
                if (player.isPlaying) {
                  player.pause();
                } else {
                  player.resume();
                }
              },
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const FullscreenPlayerScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
  
  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '$minutes:${secs.toString().padLeft(2, '0')}';
  }
}

class MusicSearchDelegate extends SearchDelegate<Song?> {
  final WebDAVService webdavService;
  
  MusicSearchDelegate(this.webdavService);
  
  @override
  String get searchFieldLabel => '搜索歌曲';
  
  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear),
          onPressed: () {
            query = '';
            showSuggestions(context);
          },
        ),
    ];
  }
  
  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () {
        close(context, null);
      },
    );
  }
  
  @override
  Widget buildResults(BuildContext context) {
    return _buildSearchResults();
  }
  
  @override
  Widget buildSuggestions(BuildContext context) {
    return _buildSearchResults();
  }
  
  Widget _buildSearchResults() {
    if (query.isEmpty) {
      return const Center(
        child: Text('输入歌曲名或艺术家搜索'),
      );
    }
    
    final songs = webdavService.songs.where((song) {
      final q = query.toLowerCase();
      return song.displayTitle.toLowerCase().contains(q) ||
             song.displayArtist.toLowerCase().contains(q) ||
             song.displayAlbum.toLowerCase().contains(q);
    }).toList();
    
    if (songs.isEmpty) {
      return const Center(
        child: Text('未找到匹配的歌曲'),
      );
    }
    
    return ListView.builder(
      itemCount: songs.length,
      itemBuilder: (context, index) {
        final song = songs[index];
        return ListTile(
          leading: const Icon(Icons.music_note),
          title: Text(song.displayTitle),
          subtitle: Text(song.displayArtist),
          onTap: () {
            close(context, song);
            final player = Provider.of<PlayerProvider>(context, listen: false);
            final idx = webdavService.songs.indexWhere(
              (s) => s.path == song.path,
            );
            
            player.setPlaylist(webdavService.songs, initialIndex: idx);
            player.play(idx);
          },
        );
      },
    );
  }
}
