import 'package:flutter/material.dart';

import '../core/theme.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? action;
  final IconData? icon;
  const SectionHeader({super.key, required this.title, this.action, this.icon});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 17, color: isDark ? Colors.white60 : Colors.black54),
            const SizedBox(width: 7),
          ],
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          const Spacer(),
          if (action != null) action!,
        ],
      ),
    );
  }
}

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final VoidCallback? onTap;
  final double? width;
  final double? height;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.color,
    this.onTap,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final content = Container(
      width: width,
      height: height,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: AppTheme.gradient(
        isDark,
        color: color,
      ),
      child: child,
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusL),
        child: content,
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: AppTheme.seed.withOpacity(isDark ? 0.14 : 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 30, color: AppTheme.seed.withOpacity(0.7)),
            ),
            const SizedBox(height: 16),
            Text(title,
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!,
                  style: TextStyle(
                      fontSize: 12, color: isDark ? Colors.white54 : Colors.black45),
                  textAlign: TextAlign.center),
            ],
            if (action != null) ...[const SizedBox(height: 18), action!],
          ],
        ),
      ),
    );
  }
}

class ConfirmDialog extends StatelessWidget {
  final String title;
  final String message;
  final String confirmLabel;
  final bool danger;
  const ConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    this.confirmLabel = '确定',
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(L10nStub.cancelOf(context))),
        FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: danger ? Colors.redAccent : null),
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel),
        ),
      ],
    );
  }
}

/// 避免 common.dart 依赖 l10n 造成循环：由各页面传入文案时使用
class L10nStub {
  static String cancelOf(BuildContext context) => '取消';
}

String formatTime(int ms) {
  final dt = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}

String formatDate(int ms) {
  final dt = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${dt.month}月${dt.day}日';
}

String formatDateTime(int ms) => '${formatDate(ms)} ${formatTime(ms)}';
