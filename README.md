# MemoPet Suite · 跨平台备忘录与桌面桌宠

[![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20macOS%20%7C%20Android%20%7C%20iOS-blue.svg)](https://github.com/)
[![Flutter](https://img.shields.io/badge/Flutter-3.50%2B-02569B?logo=flutter)](https://flutter.dev)
[![License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

> 本地优先的跨平台备忘录三部曲 + 哆啦风格桌面桌宠。数据存在本机 SQLite，离线可用，无需账号。
> A local-first cross-platform note-taking trilogy plus a Dora-style desktop pet. Data lives in local SQLite — offline-ready, no account required.

[简体中文](#简体中文) · [English](#english)

---

## 简体中文

### 应用介绍

MemoPet Suite 是一个持续迭代的备忘录项目集，包含三个递进版本，覆盖了从「清新可爱」到「极客炫酷」的两种设计取向：

- **V1 · MemoFlow**：功能完整的本地优先智能备忘录，Markdown、待办、日历、番茄专注、桌面便签、应用锁、可选云同步。
- **V2 · 绵绵手记（Mellow Notes）**：明亮的奶油浅色风格，三栏桌面 / 底部导航移动布局，桌宠团团随操作变化表情。
- **V3 · 极客手记（Geek Memo）**：7 套男生向炫酷主题、统一线性图标与霓虹动效，右下角悬浮哆啦风格桌宠「小哆」——单击显示今日剩余待办，双击返回主窗口。

全部版本基于 Flutter + Dart 构建，目标平台为 Windows / macOS / Android / iOS；数据默认保存在本机 SQLite，开箱即用，断网可写。

### 功能特点

| 能力 | V1 MemoFlow | V2 绵绵手记 | V3 极客手记 |
|---|:---:|:---:|:---:|
| 备忘录增删改查 | ✅ | ✅ | ✅ |
| Markdown 编辑 / 预览 | ✅ | — | — |
| 搜索 / 分类 / 收藏 / 置顶 | ✅ | ✅ | ✅ |
| 自动保存 | ✅ | ✅ | ✅ |
| 待办事项 | ✅（优先级/重复/提醒） | ✅（今日待办） | ✅（今日待办） |
| 日历 / 日程 | ✅ | — | — |
| 番茄专注 + 白噪音 | ✅ | — | — |
| 桌面便签 | ✅ | — | — |
| 应用锁 PIN | ✅ | — | — |
| JSON 备份 / 导入导出 | ✅ | — | — |
| 可选云同步（Supabase） | ✅ | — | — |
| 明暗主题 | ✅ | 浅色 | 7 套炫酷主题 |
| 桌面桌宠 | — | 表情联动 | 悬浮「小哆」，单击/双击交互 |

### 快速开始

```bash
# 进入任一版本目录，例如 V3
cd versions/v3-geek-memo
flutter pub get
flutter run -d windows     # 或 android / macos / ios
```

**直接体验（无需 Flutter）**
- 在线预览：打开本仓库 `web/index.html`（或启用 GitHub Pages 后的站点）。
- Windows 安装包：下载 [`releases/MemoPet-V3-Windows-x64-Portable.zip`](releases/MemoPet-V3-Windows-x64-Portable.zip)，解压后运行 `GeekMemo.exe`。

### 打包

```bash
flutter build windows --release
flutter build apk --release
flutter build macos --release   # 需 macOS + Xcode
flutter build ipa --release     # 需 macOS + Xcode + Apple 签名
```

> 说明：Windows 包已在本机实测构建成功；Android 受本机 dartvm/Gradle 环境故障限制未产出 APK，macOS/iOS 需在 Apple 工具链上构建。工程与命令均已完整提供。

### 目录结构

```
.
├── versions/
│   ├── v1-memoflow/        # MemoFlow 完整功能版
│   ├── v2-mellow-notes/    # 绵绵手记 · 清新浅色版
│   └── v3-geek-memo/       # 极客手记 · 7 主题 + 悬浮桌宠
├── web/                    # GitHub Pages 在线预览（V3）
├── releases/               # Windows 便携包、源码包
├── docs/                   # 介绍 / 功能 / 使用 / 关键词
└── screenshots/            # 截图
```

详见 [应用介绍](docs/INTRODUCTION.md)、[功能清单](docs/FEATURES.md)、[使用指南](docs/USAGE.md) 与 [关键词与仓库元数据](docs/KEYWORDS.md)。

### 关键词

备忘录 · 笔记 · 便签 · 待办 · 跨平台 · Flutter · Dart · SQLite · 本地优先 · 桌面桌宠 · 哆啦A梦 · 主题切换 · Windows · macOS · Android · iOS · note taking · cross platform notes · desktop pet · offline notes

### 许可证

MIT — 详见 [LICENSE](LICENSE)。桌宠形象仅用于个人项目演示，版权归原作者所有。

---

## English

### About

MemoPet Suite is an evolving note-taking project with three progressive versions, spanning two design directions — from fresh and cute to geek and cool.

- **V1 · MemoFlow**: a full-featured local-first smart memo app — Markdown, todos, calendar, Pomodoro focus, desktop sticky notes, app lock, optional cloud sync.
- **V2 · Mellow Notes**: a bright, creamy light theme with a three-column desktop / bottom-nav mobile layout and a mood-reactive pet.
- **V3 · Geek Memo**: seven cool themes, unified line icons and neon motion, plus a Dora-style floating desktop pet — single-click shows today's remaining todos, double-click returns to the main window.

All versions are built with Flutter + Dart for Windows / macOS / Android / iOS. Data is stored in local SQLite by default — offline-ready, no account needed.

### Features

| Capability | V1 MemoFlow | V2 Mellow Notes | V3 Geek Memo |
|---|:---:|:---:|:---:|
| Note CRUD | ✅ | ✅ | ✅ |
| Markdown edit / preview | ✅ | — | — |
| Search / categorize / favorite / pin | ✅ | ✅ | ✅ |
| Auto-save | ✅ | ✅ | ✅ |
| Todos | ✅ (priority/repeat/reminder) | ✅ (today) | ✅ (today) |
| Calendar / schedule | ✅ | — | — |
| Pomodoro + white noise | ✅ | — | — |
| Desktop sticky notes | ✅ | — | — |
| App lock PIN | ✅ | — | — |
| JSON backup / export | ✅ | — | — |
| Optional cloud sync (Supabase) | ✅ | — | — |
| Light / dark theme | ✅ | Light | 7 cool themes |
| Desktop pet | — | Mood-linked | Floating pet, click/double-click |

### Quick Start

```bash
cd versions/v3-geek-memo
flutter pub get
flutter run -d windows     # or android / macos / ios
```

**Try without Flutter**
- Live preview: open `web/index.html` (or the GitHub Pages site).
- Windows build: download [`releases/MemoPet-V3-Windows-x64-Portable.zip`](releases/MemoPet-V3-Windows-x64-Portable.zip) and run `GeekMemo.exe`.

### Build

```bash
flutter build windows --release
flutter build apk --release
flutter build macos --release   # macOS + Xcode
flutter build ipa --release     # macOS + Xcode + Apple signing
```

> The Windows build was verified locally. The Android APK was not produced due to a local dartvm/Gradle environment fault; macOS/iOS require Apple toolchains. Complete projects and commands are provided.

### License

MIT — see [LICENSE](LICENSE). The pet character is for personal demo use only; rights belong to the original creator.
