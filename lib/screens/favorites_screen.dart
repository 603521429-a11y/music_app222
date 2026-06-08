import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/player_provider.dart';
import '../models/song.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('我的收藏'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              showSearch(
                context: context,
                delegate: FavoriteSearchDelegate(
                  Provider.of<FavoritesProvider>(context, listen: false),
                ),
              );
            },
          ),
        ],
      ),
      body: Consumer<FavoritesProvider>(
        builder: (context, favoritesProvider, child) {
          if (favoritesProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          
          if (favoritesProvider.favorites.isEmpty) {
            return _buildEmptyState();
          }
          
          final songs = favoritesProvider.favorites;
          
          return ListView.builder(
            itemCount: songs.length,
            itemBuilder: (context, index) {
              final song = songs[index];
              return _buildSongTile(song, context);
            },
          );
        },
      ),
    );
  }
  
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.favorite_border,
            size: 80,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            '暂无收藏',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '点击歌曲旁边的 ♡ 添加收藏',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildSongTile(Song song, BuildContext context) {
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
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.favorite, color: Colors.red),
            onPressed: () {
              Provider.of<FavoritesProvider>(context, listen: false)
                  .toggleFavorite(song);
            },
          ),
        ],
      ),
      onTap: () {
        final player = Provider.of<PlayerProvider>(context, listen: false);
        final favoritesProvider = 
            Provider.of<FavoritesProvider>(context, listen: false);
        
        final playlist = favoritesProvider.favorites;
        final index = playlist.indexWhere((s) => s.path == song.path);
        
        player.setPlaylist(playlist, initialIndex: index);
        player.play(index);
      },
    );
  }
  
  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '$minutes:${secs.toString().padLeft(2, '0')}';
  }
}

class FavoriteSearchDelegate extends SearchDelegate<Song?> {
  final FavoritesProvider favoritesProvider;
  
  FavoriteSearchDelegate(this.favoritesProvider);
  
  @override
  String get searchFieldLabel => '搜索收藏歌曲';
  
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
    
    return FutureBuilder<List<Song>>(
      future: favoritesProvider.searchFavorites(query),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(
            child: Text('未找到匹配的收藏歌曲'),
          );
        }
        
        final songs = snapshot.data!;
        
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
                final player = Provider.of<PlayerProvider>(
                  context,
                  listen: false,
                );
                final playlist = favoritesProvider.favorites;
                final idx = playlist.indexWhere((s) => s.path == song.path);
                
                player.setPlaylist(playlist, initialIndex: idx);
                player.play(idx);
              },
            );
          },
        );
      },
    );
  }
}
