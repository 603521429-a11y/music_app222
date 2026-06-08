import 'dart:io';
import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'services/audio_player_handler.dart';
import 'providers/player_provider.dart';
import 'providers/favorites_provider.dart';
import 'services/webdav_service.dart';
import 'screens/webdav_config_screen.dart';
import 'screens/music_list_screen.dart';
import 'services/permission_service.dart';

late AudioPlayerHandler audioHandler;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 初始化数据库（Windows 支持）
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  
  // 初始化音频服务
  audioHandler = await AudioService.init(
    builder: () => AudioPlayerHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.example.music_app.channel.audio',
      androidNotificationChannelName: 'Music App 播放',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
      androidNotificationIcon: 'mipmap/ic_launcher',
    ),
  );
  
  // 请求权限
  await _requestPermissions();
  
  runApp(const MyApp());
}

Future<void> _requestPermissions() async {
  await PermissionService.requestAllPermissions();
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PlayerProvider()),
        ChangeNotifierProvider(create: (_) => WebDAVService()),
        ChangeNotifierProvider(create: (_) => FavoritesProvider()),
      ],
      child: MaterialApp(
        title: 'Music App',
        theme: ThemeData(
          primarySwatch: Colors.blue,
          useMaterial3: true,
        ),
        home: const HomePage(),
        routes: {
          '/webdav-config': (context) => const WebDAVConfigScreen(),
          '/music-list': (context) => const MusicListScreen(),
        },
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    _checkWebDAVConfig();
  }
  
  Future<void> _checkWebDAVConfig() async {
    final webdavService = Provider.of<WebDAVService>(context, listen: false);
    final isConfigured = await webdavService.checkConfig();
    
    if (!isConfigured && mounted) {
      Navigator.pushReplacementNamed(context, '/webdav-config');
    } else if (mounted) {
      Navigator.pushReplacementNamed(context, '/music-list');
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('正在初始化...'),
          ],
        ),
      ),
    );
  }
}
