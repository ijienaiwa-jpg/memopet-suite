# 使用说明 · Usage Guide

## 一、直接体验（无需开发环境）

### Windows
1. 下载 `releases/MemoPet-V3-Windows-x64-Portable.zip`。
2. 解压到任意目录，双击 `GeekMemo.exe` 运行。
3. 免安装，数据保存在本机用户数据目录。

### 浏览器在线预览
1. 打开仓库 `web/index.html`，或访问启用后的 GitHub Pages 站点。
2. 可体验主题切换、备忘录增删改查、搜索、待办与桌宠交互（浏览器版用 localStorage 持久化）。

## 二、从源码运行

### 环境要求
- Flutter SDK 3.50+ / Dart 3.14+
- Windows：Visual Studio 2022（Desktop C++ workload）
- Android：Android SDK + JDK 17
- macOS / iOS：Xcode + CocoaPods

### 步骤
```bash
cd versions/v3-geek-memo   # 或 v1-memoflow / v2-mellow-notes
flutter pub get

flutter run -d windows
flutter run -d android
flutter run -d macos
flutter run -d ios
```

### 打包
```bash
flutter build windows --release
flutter build apk --release
flutter build macos --release
flutter build ipa --release
```

## 三、核心操作（V3 为例）

- **新建备忘录**：点击「+」或空白处，输入标题与内容，自动保存。
- **编辑/删除**：点击卡片进入编辑；删除后底部出现「撤销」提示。
- **搜索**：顶部搜索框按标题与正文实时过滤。
- **分类/收藏/置顶**：卡片操作菜单或侧栏筛选。
- **切换主题**：侧栏「主题外观」或顶部调色板图标，7 套主题任选，自动记住选择。
- **桌面桌宠**：侧栏「桌面桌宠」把窗口缩到右下角并置顶；单击桌宠看今日剩余待办，双击回主窗口。
- **今日待办**：侧栏「今日待办」新增/勾选/删除，数量实时同步到桌宠气泡。

## 四、数据位置与备份

- SQLite 数据库位于应用数据目录（V2/V3 文件名 `memopet.db`）。
- V1 提供 JSON 备份/导入与 Markdown/TXT 导出入口（设置页）。
- 卸载前如需保留数据，请先导出备份。

## 五、已知限制

- Android APK：本机 dartvm/Gradle `assemble*` 阶段环境故障，未在此仓库附带 APK；代码本身可构建，换用正常环境执行 `flutter build apk --release` 即可。
- macOS / iOS：需在 macOS + Xcode 环境构建与签名。
- 桌宠形象源自用户提供的参考图，仅用于个人项目演示。
