# Music App - Flutter 音乐播放器

一个支持 WebDAV 的 Flutter 音乐播放器应用。

## 功能特性

- ✅ WebDAV 连接配置
- ✅ 音乐文件扫描和列表展示
- ✅ 在线播放和缓存
- ✅ 后台播放（通知栏控制）
- ✅ 收藏功能
- ✅ 搜索功能
- ✅ 播放模式（顺序/随机/单曲循环）
- ✅ 全屏播放界面
- ✅ 错误处理和重试机制

## 项目结构

```
music_app/
├── lib/
│   ├── main.dart                 # 应用入口
│   ├── models/
│   │   └── song.dart            # 歌曲模型
│   ├── services/
│   │   ├── webdav_service.dart  # WebDAV 服务
│   │   ├── audio_player_handler.dart  # 音频播放处理
│   │   ├── database_helper.dart # 数据库帮助类
│   │   └── permission_service.dart # 权限服务
│   ├── providers/
│   │   ├── player_provider.dart # 播放状态管理
│   │   └── favorites_provider.dart # 收藏状态管理
│   ├── screens/
│   │   ├── webdav_config_screen.dart # WebDAV 配置页
│   │   ├── music_list_screen.dart    # 音乐列表页
│   │   ├── fullscreen_player_screen.dart # 全屏播放页
│   │   └── favorites_screen.dart     # 收藏页
│   ├── widgets/
│   │   └── player_bottom_bar.dart    # 底部播放栏
│   └── utils/
│       ├── error_handler.dart   # 错误处理
│       └── retry_helper.dart    # 重试逻辑
├── android/
│   └── app/src/main/
│       └── AndroidManifest.xml  # Android 配置
├── ios/
│   └── Runner/
│       └── Info.plist           # iOS 配置
└── pubspec.yaml                 # 依赖配置
```

## 安装和运行

### 1. 环境要求

- Flutter SDK >= 3.10.0
- Dart SDK >= 3.0.0

### 2. 安装依赖

```bash
cd music_app
flutter pub get
```

### 3. 运行应用

```bash
# 调试模式
flutter run

# 指定设备
flutter run -d windows
flutter run -d android
flutter run -d ios

# 发布模式
flutter run --release
```

### 4. 打包应用

```bash
# Android APK
flutter build apk --release

# Android App Bundle
flutter build appbundle --release

# iOS
flutter build ios --release

# Windows
flutter build windows --release
```

## 使用说明

### 首次使用

1. 启动应用后会自动跳转到 WebDAV 配置页面
2. 输入 WebDAV 服务器地址（例如：`http://192.168.1.100:5005`）
3. 输入用户名和密码
4. 点击"测试连接并保存"

### 播放音乐

1. 配置成功后自动跳转到音乐列表
2. 点击歌曲即可开始播放
3. 底部会显示播放控制栏
4. 点击底部控制栏可打开全屏播放界面

### 收藏功能

- 点击歌曲列表右侧的心形图标添加/移除收藏
- 在 AppBar 点击心形图标查看收藏列表

### 搜索功能

- 点击 AppBar 的搜索图标
- 输入歌曲名、艺术家或专辑名进行搜索

## 依赖说明

### 核心依赖

- `webdav_client`: WebDAV 客户端，用于连接 NAS
- `just_audio`: 音频播放引擎
- `audio_service`: 后台播放和通知栏控制
- `provider`: 状态管理
- `sqflite`: 本地数据库（收藏功能）
- `flutter_secure_storage`: 安全存储（WebDAV 凭证）

### 平台支持

- ✅ Android
- ✅ iOS
- ✅ Windows
- ✅ macOS
- ✅ Linux

## WebDAV 配置示例

### 飞牛 NAS

```
服务器地址: http://YOUR_NAS_IP:5005
用户名: your_username
密码: your_password
```

### 群晖 NAS

```
服务器地址: http://YOUR_NAS_IP:5005
用户名: your_username
密码: your_password
```

## 常见问题

### 1. 无法连接 WebDAV

- 检查 NAS 的 WebDAV 服务是否已启用
- 确认 IP 地址和端口正确
- 检查防火墙设置

### 2. 播放失败

- 检查网络连接
- 确认文件格式支持（MP3、FLAC、WAV、M4A）
- 查看日志输出

### 3. 后台播放不工作

- 检查应用权限（通知、后台运行）
- Android 需要在设置中允许后台活动

## 开发说明

### 状态管理

使用 Provider 进行状态管理：

- `PlayerProvider`: 管理播放状态、播放列表
- `FavoritesProvider`: 管理收藏列表
- `WebDAVService`: 管理 WebDAV 连接和文件列表

### 错误处理

- `ErrorHandler`: 统一错误处理和提示
- `RetryHelper`: 网络请求重试机制

### 数据存储

- WebDAV 凭证: `flutter_secure_storage` 加密存储
- 收藏列表: `sqflite` 本地数据库

## License

MIT License
