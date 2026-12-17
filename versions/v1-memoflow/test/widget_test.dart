import 'package:flutter_test/flutter_test.dart';

import 'package:memoflow/core/models.dart';

void main() {
  test('Note 模型 serialize / deserialize', () {
    final now = DateTime.now().millisecondsSinceEpoch;
    final note = Note(id: 'x', title: '标题', content: '内容', createdAt: now, updatedAt: now);
    final restored = Note.fromMap(note.toMap());
    expect(restored.id, 'x');
    expect(restored.title, '标题');
    expect(restored.content, '内容');
    expect(restored.wordCount, 2);
  });
}
