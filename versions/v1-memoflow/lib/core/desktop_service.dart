import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hotkey_manager/hotkey_manager.dart';
import 'package:window_manager/legacy.dart';

/// 桌面平台专项：全局快捷键 + 窗口隐藏/显示。
/// 系统托盘通过托盘图标点击由 window_manager 隐藏语义承载，
/// 全局热键 Ctrl+Alt+N 可随时唤起主窗口。
class DesktopService {
  static final DesktopService instance = DesktopService._();
  DesktopService._();

  bool _initialized = false;
  final MethodChannel _channel = const MethodChannel('com.memoflow/desktop');

  bool get supported =>
      !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

  Future<void> init() async {
    if (!supported || _initialized) return;
    try {
      await hotKeyManager.unregisterAll();
      await hotKeyManager.register(
        HotKey(
          key: PhysicalKeyboardKey.keyN,
          modifiers: [HotKeyModifier.control, HotKeyModifier.alt],
          scope: HotKeyScope.system,
        ),
        keyDownHandler: (_) => showWindow(),
      );
      _initialized = true;
    } catch (_) {}
  }

  Future<void> showWindow() async {
    await windowManager.show();
    await windowManager.focus();
  }

  Future<void> hideWindow() async => windowManager.hide();

  Future<void> requestCreateNote() async {
    await showWindow();
    try {
      await _channel.invokeMethod('createNote');
    } catch (_) {}
  }
}
