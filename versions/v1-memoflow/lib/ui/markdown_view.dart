import 'package:flutter/material.dart';

/// 轻量 Markdown 渲染器：标题、粗体、斜体、行内代码、代码块、列表、引用、分割线。
class MarkdownView extends StatelessWidget {
  final String data;
  final TextStyle? style;
  const MarkdownView(this.data, {super.key, this.style});

  @override
  Widget build(BuildContext context) {
    final lines = data.split('\n');
    final widgets = <Widget>[];
    var inCode = false;
    final buffer = <String>[];

    void flushCode() {
      if (buffer.isEmpty) return;
      widgets.add(Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF242838)
              : const Color(0xFFEEF0F7),
          borderRadius: BorderRadius.circular(10),
        ),
        child: SelectableText(
          buffer.join('\n'),
          style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
        ),
      ));
      buffer.clear();
    }

    for (final line in lines) {
      if (line.trim().startsWith('```')) {
        if (inCode) {
          flushCode();
          inCode = false;
        } else {
          inCode = true;
        }
        continue;
      }
      if (inCode) {
        buffer.add(line);
        continue;
      }
      if (line.trim() == '---' || line.trim() == '***') {
        widgets.add(const Divider(height: 20));
        continue;
      }
      final heading = RegExp(r'^(#{1,6})\s+(.*)$').firstMatch(line);
      if (heading != null) {
        final level = heading.group(1)!.length;
        widgets.add(Padding(
          padding: EdgeInsets.only(top: 8 + (4 - level).clamp(0, 4) * 2.0, bottom: 4),
          child: Text(
            heading.group(2)!,
            style: TextStyle(
              fontSize: 24 - level * 2.0,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
        ));
        continue;
      }
      final bullet = RegExp(r'^\s*[-*+]\s+(.*)$').firstMatch(line);
      if (bullet != null) {
        widgets.add(Padding(
          padding: const EdgeInsets.fromLTRB(10, 2, 0, 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 9, right: 8),
                child: Icon(Icons.circle, size: 5),
              ),
              Expanded(child: _inline(bullet.group(1)!, context, style)),
            ],
          ),
        ));
        continue;
      }
      final numbered = RegExp(r'^\s*\d+\.\s+(.*)$').firstMatch(line);
      if (numbered != null) {
        widgets.add(Padding(
          padding: const EdgeInsets.fromLTRB(10, 2, 0, 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1, right: 8),
                child: Text('•', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              Expanded(child: _inline(numbered.group(1)!, context, style)),
            ],
          ),
        ));
        continue;
      }
      if (line.trim().startsWith('> ')) {
        widgets.add(Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.06),
            borderRadius: const BorderRadius.horizontal(left: Radius.circular(6)),
          ),
          child: _inline(line.trim().substring(2), context, style),
        ));
        continue;
      }
      widgets.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: _inline(line, context, style),
      ));
    }
    flushCode();

    return SelectableText.rich(
      TextSpan(
        style: style ?? DefaultTextStyle.of(context).style,
        children: [
          for (final w in widgets)
            WidgetSpan(child: w, alignment: PlaceholderAlignment.top),
        ],
      ),
    );
  }

  Widget _inline(String text, BuildContext context, TextStyle? base) {
    final spans = <InlineSpan>[];
    final reg = RegExp(r'(\*\*[^*]+\*\*|\*[^*]+\*|`[^`]+`|\[[^\]]+\]\([^)]+\))');
    var last = 0;
    for (final m in reg.allMatches(text)) {
      if (m.start > last) spans.add(TextSpan(text: text.substring(last, m.start)));
      final token = m.group(0)!;
      if (token.startsWith('**')) {
        spans.add(TextSpan(
            text: token.substring(2, token.length - 2),
            style: const TextStyle(fontWeight: FontWeight.bold)));
      } else if (token.startsWith('*')) {
        spans.add(TextSpan(
            text: token.substring(1, token.length - 1),
            style: const TextStyle(fontStyle: FontStyle.italic)));
      } else if (token.startsWith('`')) {
        spans.add(TextSpan(
            text: token.substring(1, token.length - 1),
            style: const TextStyle(fontFamily: 'monospace')));
      } else {
        final link = RegExp(r'^\[([^\]]+)\]\(([^)]+)\)$').firstMatch(token)!;
        spans.add(TextSpan(
          text: link.group(1),
          style: TextStyle(
              color: Theme.of(context).colorScheme.primary,
              decoration: TextDecoration.underline),
          recognizer: null,
        ));
      }
      last = m.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    if (text.isEmpty) spans.add(const TextSpan(text: '\n'));
    return SelectableText.rich(
      TextSpan(style: base ?? DefaultTextStyle.of(context).style, children: spans),
    );
  }
}
