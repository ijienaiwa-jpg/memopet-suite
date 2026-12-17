# MemoFlow · 跨平台智能备忘录

本地优先（Local-First）的跨平台智能备忘录应用。基于 Flutter 3.50 + Dart 3.14，覆盖 Windows / macOS / Android / iOS / Web，所有数据默认存储在本机 SQLite，断网可用。

## 技术架构

| 层次 | 技术 |
|---|---|
| 客户端 | Flutter 3.50 / Dart 3.14 |
| 状态管理 | Riverpod 3（`StreamProvider` 响应数据库变更） |
| 本地存储 | SQLite（`sqflite` 移动端 / `sqflite_common_ffi` 桌面端） |
| 云同步（可选） | Supabase REST（OpenAPI 兼容，无强依赖） |
| 通知 | flutter_local_notifications（Android / iOS 真机调度） |
| 窗口适配 | window_manager（桌面窗口、拖拽区、置顶、隐藏） |
| 白噪音 | audioplayers + 运行时生成 WAV（雨声/海浪/森林） |
| 国际化 | 内置 zh / en 两套文案 |

## 功能清单（已实现）

- **首页**：今日待办、最近编辑、快捷创建、重要日程提醒、专注统计，响应式双列布局。
- **备忘录**：增/删/改/复制/置顶/收藏/归档/回收站；Markdown 编辑与预览；图片与任意附件插入；800ms 防抖自动保存；历史版本（30 版上限）可恢复；字数统计。
- **桌面便签**：多张便签、自由拖动、右下角缩放、6 种颜色、透明度、主窗口置顶。
- **待办**：4 级优先级、截止日期、提醒、子任务、重复规则（日/周/月）、进度条、系统通知。
- **日历**：月/周视图、日程增删改、待办截止联动。
- **专注**：番茄钟 25/5/15、自定义时长、白噪音、历史统计。
- **分类**：文件夹、标签、收藏、归档、回收站。
- **AI 助手（可选）**：摘要、润色、提取待办、翻译；OpenAI 兼容接口；密钥仅存本机；未配置不影响基础功能。
- **安全与数据**：应用锁 PIN、JSON 备份/导入、Markdown/TXT 导出、可选 Supabase 同步与冲突提示。

## 目录结构

```
lib/
  main.dart              应用入口、桌面窗口初始化
  app.dart               响应式外壳（桌面侧边栏 / 移动底部导航）
  core/
    models.dart          数据模型与序列化
    database.dart        SQLite 建表、CRUD、备份恢复
    providers.dart       Riverpod 状态与派生数据
    services.dart        通知 / AI / 云同步服务
    theme.dart           设计系统、明暗主题、毛玻璃
    l10n.dart            中英文文案
  ui/
    home_screen.dart     首页
    notes_screen.dart    备忘录列表 + 编辑器
    markdown_view.dart   轻量 Markdown 渲染器
    todos_screen.dart    待办管理
    calendar_screen.dart 日历
    focus_screen.dart    专注模式
    sticky_screen.dart   便签板
    settings_screen.dart 设置
    lock_screen.dart     应用锁
```

## 本地运行

```bash
flutter pub get
flutter run                  # 当前平台
flutter run -d windows       # Windows
flutter run -d android       # Android 设备/模拟器
```

## 打包

```bash
flutter build windows --release                 # build/windows/x64/runner/Release/
flutter build apk --release                     # build/app/outputs/flutter-apk/app-release.apk
flutter build appbundle --release               # build/app/outputs/bundle/release/app-release.aab
flutter build macos --release                   # 需 macOS + Xcode
flutter build ipa --release                     # 需 macOS + Xcode + 开发者签名
```

Windows MSIX 生成（需签名证书）：

```bash
flutter pub add dev:msix
dart run msix:create --cert-path <your-cert.pfx>
```

### Supabase 同步表（可选）

```sql
create table if not exists memoflow_data (
  user_key text primary key,
  payload text not null,
  updated_at timestamptz not null default now()
);
alter table memoflow_data enable row level security;
create policy "anon_full_access" on memoflow_data for all using (true) with check (true);
```

> 生产环境请改为按用户鉴权的 RLS 策略。

## 平台适配说明

- **Android**：通知权限、精确闹钟、系统分享文本入口已在 Manifest 声明。
- **iOS**：通知权限由插件运行时申请；Share Extension / Widget Extension 需在 Xcode 中追加目标。
- **Windows / macOS**：便签为应用内自由画布，主窗口支持置顶与关闭隐藏；独立系统级悬浮窗需引入 `desktop_multi_window`。
- **Web**：UI 可运行；桌面 SQLite FFI 在 Web 上需替换为 `sqflite_common_ffi_web`。

## 测试与文档

```bash
flutter analyze
flutter test
```

详见 `TEST_REPORT.md`（测试报告）与 `USER_GUIDE.md`（用户手册）。
