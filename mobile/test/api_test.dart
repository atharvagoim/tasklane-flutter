// Runs against a live backend: flutter test --dart-define=API_URL=http://localhost:5000
import 'package:flutter_test/flutter_test.dart';
import 'package:tasklane/api.dart';
import 'package:tasklane/models.dart';

class MemoryStore implements SessionStore {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String? v) async => value = v;
}

void main() {
  const live = bool.hasEnvironment('API_URL');

  Future<Api> register(String name) async {
    final api = Api(MemoryStore());
    await api.post('/auth/register', {
      'name': name,
      'email': '$name${DateTime.now().microsecondsSinceEpoch}@example.com',
      'password': 'test-password-1',
    });
    return api;
  }

  Matcher status(int code) => throwsA(isA<ApiException>().having((e) => e.status, 'status', code));

  test('session, task actions, privacy and password change', () async {
    final asha = await register('asha');
    final ben = await register('ben');
    expect(asha.hasSession, isTrue);

    final made = await asha.post('/tasks', {
      'title': 'Private',
      'priority': 'high',
      'dueAt': DateTime.now().add(const Duration(days: 1)).toUtc().toIso8601String(),
    });
    final id = Task.fromJson(made['task'] as Map<String, dynamic>).id;

    await expectLater(ben.get('/tasks/$id'), status(404));
    await expectLater(ben.patch('/tasks/$id', {'completed': true}), status(404));
    await expectLater(ben.delete('/tasks/$id'), status(404));
    expect((await ben.get('/tasks'))['tasks'], isEmpty);

    await asha.patch('/tasks/$id', {'completed': true});
    expect((await asha.get('/tasks', {'status': 'completed', 'q': 'priv', 'priority': 'high'}))['tasks'], hasLength(1));
    await asha.patch('/tasks/$id', {'completed': false, 'title': 'Edited'});
    expect((await asha.get('/tasks/overview'))['counts']['pending'], 1);

    await asha.put('/auth/password', {'currentPassword': 'test-password-1', 'newPassword': 'test-password-2'});
    await asha.delete('/tasks/$id'); // the renewed cookie still works

    await asha.post('/auth/logout');
    expect(asha.hasSession, isFalse);
    await expectLater(asha.get('/tasks'), status(401));
  }, skip: live ? false : 'needs a running backend');
}
