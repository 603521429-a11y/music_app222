class Song {
  final String path;          // WebDAV 路径
  final String fileName;       // 文件名
  String? title;              // 标题
  String? artist;             // 艺术家
  String? album;              // 专辑
  String? coverUrl;           // 封面图 URL
  int? duration;              // 时长（秒）
  int? fileSize;             // 文件大小
  DateTime? lastModified;     // 最后修改时间

  Song({
    required this.path,
    required this.fileName,
    this.title,
    this.artist,
    this.album,
    this.coverUrl,
    this.duration,
    this.fileSize,
    this.lastModified,
  });

  // 显示名称：优先使用标题，否则使用文件名（去掉扩展名）
  String get displayTitle => title ?? fileName.replaceAll(RegExp(r'\.[^.]+$'), '');

  // 显示艺术家：如果没有则显示"未知艺术家"
  String get displayArtist => artist ?? '未知艺术家';

  // 显示专辑
  String get displayAlbum => album ?? '未知专辑';

  @override
  String toString() {
    return 'Song{path: $path, title: $title, artist: $artist, album: $album}';
  }
}
