import 'package:flutter/material.dart';
import '../models/song.dart';
import '../services/database_helper.dart';

class FavoritesProvider extends ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  
  List<Song> _favorites = [];
  final Set<String> _favoritePaths = {};
  bool _isLoading = false;
  
  List<Song> get favorites => _favorites;
  bool get isLoading => _isLoading;
  int get favoritesCount => _favorites.length;
  
  FavoritesProvider() {
    _loadFavorites();
  }
  
  Future<void> _loadFavorites() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      _favorites = await _dbHelper.getAllFavorites();
      _favoritePaths.clear();
      for (final song in _favorites) {
        _favoritePaths.add(song.path);
      }
    } catch (e) {
      debugPrint('加载收藏失败: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  bool isFavorite(String path) {
    return _favoritePaths.contains(path);
  }
  
  Future<void> toggleFavorite(Song song) async {
    try {
      if (isFavorite(song.path)) {
        await _dbHelper.removeFavorite(song.path);
        _favorites.removeWhere((s) => s.path == song.path);
        _favoritePaths.remove(song.path);
      } else {
        await _dbHelper.addFavorite(song);
        _favorites.insert(0, song);
        _favoritePaths.add(song.path);
      }
      
      notifyListeners();
    } catch (e) {
      debugPrint('切换收藏失败: $e');
      rethrow;
    }
  }
  
  Future<List<Song>> searchFavorites(String query) async {
    if (query.isEmpty) {
      return _favorites;
    }
    return await _dbHelper.searchFavorites(query);
  }
  
  Future<void> refresh() async {
    await _loadFavorites();
  }
}
