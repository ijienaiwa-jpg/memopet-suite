import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/legacy.dart';

import 'app.dart';
import 'core/database.dart';
import 'core/desktop_service.dart';
import 'core/services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 启动兜底：任何未捕获错误都渲染错误页，避免白屏无反馈。
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    _startupError = details.exceptionAsString();
  };

  try {
    await AppDatabase.initPlatform();
    await AppDatabase.instance.database;

  final desktop = Platform.isWindows || Platform.isMacOS || Platform.isLinux;
  try {
    if (desktop) {
      await windowManager.ensureInitialized();
      const options = WindowOptions(
        size: Size(1280, 820),
        minimumSize: Size(940, 620),
        center: true,
        skipTaskbar: false,
        titleBarStyle: TitleBarStyle.hidden,
      );
      await windowManager.waitUntilReadyToShow(options, () async {
        await windowManager.show();
        await windowManager.focus();
      });
    }
  } catch (_) {}

  if (desktop) await DesktopService.instance.init();
  // 通知插件仅支持 Android / iOS，桌面端初始化会因缺少 windows 配置抛异常，
  // 导致 runApp 不执行而白屏。桌面端必须跳过。
  if (Platform.isAndroid || Platform.isIOS) {
    try {
      await NotificationService.instance.init();
    } catch (_) {}
  }
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  } catch (e, stack) {
    _startupError = '$e\n$stack';
  }

  runApp(const ProviderScope(child: MemoFlowApp()));
}

String? _startupError;

/// 供错误页读取；正常情况下为 null。
String? get startupError => _startupError;
