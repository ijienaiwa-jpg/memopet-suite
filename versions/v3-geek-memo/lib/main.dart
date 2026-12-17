import 'dart:io';
import 'package:flutter/material.dart';
import 'package:window_manager/legacy.dart';

import 'core.dart';
import 'v3.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NoteStore.instance.init();
  final desktop = Platform.isWindows || Platform.isMacOS || Platform.isLinux;
  if (desktop) {
    try {
      await windowManager.ensureInitialized();
      const opts = WindowOptions(
        size: Size(1280, 820),
        minimumSize: Size(940, 620),
        center: true,
        titleBarStyle: TitleBarStyle.hidden,
      );
      await windowManager.waitUntilReadyToShow(opts, () async {
        await windowManager.show();
        await windowManager.focus();
      });
    } catch (_) {}
  }
  runApp(const GeekMemoApp());
}
