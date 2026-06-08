@echo off
chcp 65001 >nul
echo ========================================
echo Flutter 音乐 App 打包脚本
echo ========================================
echo.

REM 检查 Flutter 是否安装
where flutter >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    echo [错误] 未检测到 Flutter SDK
    echo.
    echo 请先安装 Flutter SDK:
    echo 1. 访问 https://docs.flutter.dev/get-started/install
    echo 2. 下载并解压 Flutter SDK
    echo 3. 将 Flutter bin 目录添加到 PATH 环境变量
    echo 4. 运行 flutter doctor 检查环境
    echo.
    pause
    exit /b 1
)

echo [1/5] 检查 Flutter 版本...
flutter --version
echo.

echo [2/5] 安装项目依赖...
flutter pub get
if %ERRORLEVEL% NEQ 0 (
    echo [错误] 依赖安装失败
    pause
    exit /b 1
)
echo.

echo [3/5] 检查 Flutter 环境...
flutter doctor -v
echo.

echo ========================================
echo 选择打包平台:
echo ========================================
echo 1. Android APK (推荐)
echo 2. Android App Bundle
echo 3. Windows 可执行文件
echo 4. 所有平台
echo ========================================
set /p choice="请输入选项 (1-4): "

if "%choice%"=="1" goto android_apk
if "%choice%"=="2" goto android_bundle
if "%choice%"=="3" goto windows
if "%choice%"=="4" goto all
goto end

:android_apk
echo.
echo [4/5] 构建 Android APK (Release)...
flutter build apk --release
if %ERRORLEVEL% EQU 0 (
    echo.
    echo [5/5] 构建成功！
    echo.
    echo APK 文件位置:
    echo %cd%\build\app\outputs\flutter-apk\app-release.apk
    echo.
    echo 你可以将此 APK 文件安装到 Android 设备上。
) else (
    echo [错误] 构建失败
)
goto end

:android_bundle
echo.
echo [4/5] 构建 Android App Bundle (Release)...
flutter build appbundle --release
if %ERRORLEVEL% EQU 0 (
    echo.
    echo [5/5] 构建成功！
    echo.
    echo App Bundle 文件位置:
    echo %cd%\build\app\outputs\bundle\release\app-release.aab
) else (
    echo [错误] 构建失败
)
goto end

:windows
echo.
echo [4/5] 构建 Windows 可执行文件 (Release)...
flutter build windows --release
if %ERRORLEVEL% EQU 0 (
    echo.
    echo [5/5] 构建成功！
    echo.
    echo Windows 应用位置:
    echo %cd%\build\windows\runner\Release\
    echo.
    echo 你可以将整个 Release 文件夹复制到其他 Windows 电脑运行。
) else (
    echo [错误] 构建失败
)
goto end

:all
echo.
echo [4/5] 构建所有平台...
echo.
echo 构建 Android APK...
flutter build apk --release
echo.
echo 构建 Windows 应用...
flutter build windows --release
echo.
echo [5/5] 构建完成！
echo.
echo 输出文件位置:
echo - Android APK: %cd%\build\app\outputs\flutter-apk\app-release.apk
echo - Windows 应用: %cd%\build\windows\runner\Release\
goto end

:end
echo.
pause
