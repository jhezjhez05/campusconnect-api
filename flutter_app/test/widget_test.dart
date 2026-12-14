// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/models/announcement.dart';

void main() {
  test('announcement model preserves owner and display fields', () {
    final announcement = Announcement.fromJson({
      'id': 7,
      'user_id': 3,
      'title': 'Campus update',
      'body': 'Library hours updated.',
      'category': 'general',
      'priority': 'high',
      'is_pinned': true,
      'created_at': '2026-12-14 08:00:00',
    });

    expect(announcement.ownerId, 3);
    expect(announcement.title, 'Campus update');
    expect(announcement.isPinned, isTrue);
  });
}
