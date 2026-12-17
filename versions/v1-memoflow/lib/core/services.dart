import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tzdata;

import 'models.dart';

/// 本地通知服务（Android / iOS 真机通知）
class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'memoflow_reminders',
    'MemoFlow 提醒',
    description: '待办与日程提醒',
    importance: Importance.high,
  );

  Future<void> init() async {
    if (_initialized) return;
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      ),
    );
    await _plugin.initialize(settings: settings);
    if (!kIsWeb && Platform.isAndroid) {
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(_channel);
    }
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    if (!kIsWeb && Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? false;
    }
    if (!kIsWeb && Platform.isIOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      return await ios?.requestPermissions(alert: true, badge: true, sound: true) ?? false;
    }
    return true;
  }

  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime at,
  }) async {
    if (at.isBefore(DateTime.now())) return;
    await init();
    // timezone 库必须显式加载，否则 tz.local 未初始化会抛 LateInitializationError。
    try {
      tzdata.initializeTimeZones();
      // 用设备 UTC 偏移量匹配 IANA 时区，避免 Android 上 "GMT+08:00" 无法识别。
      final offset = DateTime.now().timeZoneOffset.inMinutes;
      final name = _tzNameForOffset(offset);
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }
    final local = at.toLocal();
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: _dateTimeToTz(local),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  /// 常见 UTC 偏移对应的 IANA 时区名。
  static String _tzNameForOffset(int minutes) {
    switch (minutes) {
      case 480: return 'Asia/Shanghai';
      case 540: return 'Asia/Tokyo';
      case 330: return 'Asia/Kolkata';
      case 0: return 'Etc/UTC';
      case -300: return 'America/New_York';
      case -420: return 'America/Denver';
      case -480: return 'America/Los_Angeles';
      default: return 'Etc/UTC';
    }
  }

  tz.TZDateTime _dateTimeToTz(DateTime dt) {
    return tz.TZDateTime.from(dt, tz.local);
  }

  Future<void> cancel(int id) async => _plugin.cancel(id: id);
  Future<void> cancelAll() async => _plugin.cancelAll();
}

/// AI 助手服务：使用 OpenAI 兼容接口，未配置时基础功能不受影响。
class AIService {
  static final AIService instance = AIService._();
  AIService._();

  Future<String> complete({
    required AppSettings settings,
    required String prompt,
  }) async {
    if (!settings.aiEnabled || settings.aiApiKey.trim().isEmpty) {
      throw const AIException('AI_NOT_CONFIGURED');
    }
    final base = settings.aiBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base/chat/completions');
    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${settings.aiApiKey.trim()}',
      },
      body: jsonEncode({
        'model': settings.aiModel,
        'messages': [
          {'role': 'system', 'content': '你是 MemoFlow 智能备忘录助手。请直接输出结果，不要额外解释。'},
          {'role': 'user', 'content': prompt},
        ],
        'temperature': 0.4,
      }),
    ).timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw AIException('HTTP ${response.statusCode}: ${response.body}');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = data['choices'] as List?;
    if (choices == null || choices.isEmpty) throw const AIException('EMPTY_RESPONSE');
    return (choices.first['message']?['content'] as String?)?.trim() ?? '';
  }

  Future<String> summarize(AppSettings s, String text) =>
      complete(settings: s, prompt: '请用简洁的中文总结以下内容（不超过120字）：\n$text');

  Future<String> polish(AppSettings s, String text) =>
      complete(settings: s, prompt: '请润色以下文本，使其更清晰流畅，保持原意：\n$text');

  Future<String> extractTodos(AppSettings s, String text) => complete(
      settings: s,
      prompt: '请从以下内容提取待办事项，每行一条，以“- ”开头，无待办则输出“无”：\n$text');

  Future<String> translate(AppSettings s, String text) =>
      complete(settings: s, prompt: '请将以下内容翻译成自然流畅的英文，只输出译文：\n$text');
}

class AIException implements Exception {
  final String message;
  const AIException(this.message);
  @override
  String toString() => message;
}

/// 云端同步服务（Supabase REST 兼容）。
/// 表结构见 README：memoflow_data(id, user_key, payload, updated_at)
class SyncService {
  static final SyncService instance = SyncService._();
  SyncService._();

  Map<String, String> _headers(AppSettings s) => {
        'apikey': s.syncKey,
        'Authorization': 'Bearer ${s.syncKey}',
        'Content-Type': 'application/json',
        'Prefer': 'resolution=merge-duplicates',
      };

  /// 上传本地全量数据；冲突由 updatedAt 决定，服务端保留最新。
  Future<void> push(AppSettings s, Map<String, dynamic> payload) async {
    if (s.syncUrl.trim().isEmpty || s.syncKey.trim().isEmpty) {
      throw const SyncException('SYNC_NOT_CONFIGURED');
    }
    final base = s.syncUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base/rest/v1/memoflow_data?on_conflict=user_key');
    final response = await http.post(
      uri,
      headers: _headers(s),
      body: jsonEncode([
        {
          'user_key': 'default',
          'payload': jsonEncode(payload),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        }
      ]),
    ).timeout(const Duration(seconds: 30));
    if (response.statusCode >= 300) {
      throw SyncException('HTTP ${response.statusCode}: ${response.body}');
    }
  }

  /// 拉取云端数据，返回 null 表示云端无记录。
  Future<Map<String, dynamic>?> pull(AppSettings s) async {
    if (s.syncUrl.trim().isEmpty || s.syncKey.trim().isEmpty) {
      throw const SyncException('SYNC_NOT_CONFIGURED');
    }
    final base = s.syncUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse(
        '$base/rest/v1/memoflow_data?select=payload,updated_at&user_key=eq.default&limit=1');
    final response = await http.get(uri, headers: _headers(s))
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw SyncException('HTTP ${response.statusCode}: ${response.body}');
    }
    final list = jsonDecode(response.body) as List;
    if (list.isEmpty) return null;
    final payload = list.first['payload'] as String;
    return jsonDecode(payload) as Map<String, dynamic>;
  }

  /// 双向同步：比较本地与云端 exportedAt，较新者覆盖较旧者。
  Future<bool> sync(AppSettings s, Map<String, dynamic> local) async {
    final remote = await pull(s);
    if (remote == null) {
      await push(s, local);
      return false;
    }
    final localTime = (local['exportedAt'] as num?)?.toInt() ?? 0;
    final remoteTime = (remote['exportedAt'] as num?)?.toInt() ?? 0;
    if (localTime >= remoteTime) {
      await push(s, local);
      return false;
    }
    return true; // 需要应用云端数据
  }
}

class SyncException implements Exception {
  final String message;
  const SyncException(this.message);
  @override
  String toString() => message;
}
