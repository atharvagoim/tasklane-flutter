import 'package:flutter_test/flutter_test.dart';
import 'package:tasklane/models.dart';

void main() {
  test('offline quick add reads day, time and priority', () {
    final now = DateTime(2026, 12, 17, 18); // a Thursday
    final a = parseQuickAdd('DBMS revision friday 6pm high', now);
    expect((a.title, a.priority, a.dueAt), ('DBMS revision', 'high', DateTime(2026, 12, 18, 18)));
    final b = parseQuickAdd('Buy milk tomorrow', now);
    expect((b.title, b.priority, b.dueAt), ('Buy milk', 'medium', DateTime(2026, 12, 18, 23, 59)));
    expect(parseQuickAdd('Call mum 9am', now).dueAt, DateTime(2026, 12, 18, 9));
    expect(parseQuickAdd('Gym thursday', now).dueAt, DateTime(2026, 12, 24, 23, 59));
  });
}
