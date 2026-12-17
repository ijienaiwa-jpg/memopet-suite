# 绵绵手记 · Mellow Notes

一款清新可爱的跨平台备忘录应用，桌宠小猫「团团」会陪伴你记录生活，并随着你的操作变换表情。

![风格](./assets/logo.png)

## 特色

- 🐱 **桌宠团团**：一只会呼吸、眨眼的小猫，新增/编辑/保存/删除/收藏都会触发不同表情（开心 ^ ^、思考、难过、爱心、睡觉），点击还能互动。
- 🎨 **清新浅色设计**：奶油黄、蜜桃粉、薄荷绿、晴空蓝、薰衣草木屋风格便签配色，圆角、柔和渐变与阴影，统一视觉语言。
- 📱 **响应式布局**：桌面端三栏（侧边栏 / 列表 / 编辑区），移动端单列 + 底部导航 + 全屏编辑面板。
- ✨ **流畅动效**：卡片错落入场、视图切换、桌宠跳跃、表情切换动画。
- 💾 **本地优先**：SQLite 本地持久化，断网可用，数据完全保存在本机。
- 🔍 **高效管理**：搜索、分类、收藏、置顶、便签配色、字数统计、网格/列表视图切换、自动保存。

## 技术栈

- Flutter 3 + Dart（跨平台 UI）
- SQLite（`sqflite` + `sqflite_common_ffi` 桌面支持）
- 纯 Dart 自绘桌宠（`CustomPainter`，无外部图片依赖）

## 目录结构

```
lib/
  main.dart    应用入口、主题、桌面三栏/移动布局、备忘录 CRUD
  core.dart    数据模型、分类/配色定义、SQLite 存储
  pet.dart     桌宠团团组件与 CustomPainter 表情绘制
```

## 本地运行

```bash
flutter pub get
flutter run              # 默认平台
flutter run -d windows   # Windows 桌面
flutter run -d chrome    # Web 预览
```

## 打包构建

```bash
# Windows x64
flutter build windows --release
# 产物：build/windows/x64/runner/Release/

# Android
flutter build apk --release
# 产物：build/app/outputs/flutter-apk/app-release.apk

# macOS（需 macOS + Xcode）
flutter build macos --release

# iOS（需 macOS + Xcode + 签名）
flutter build ipa --release
```

> 注：Windows 构建依赖 `nuget.exe` 下载运行库，请确保 `nuget` 在 PATH 中，或预先联网一次。

## 数据说明

数据保存在应用数据目录的 `memopet.db`（SQLite），不会上传。卸载应用前如需保留数据请自行备份该文件。
