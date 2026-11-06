import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mawaeedi/features/appointments/data/appointment_model.dart';
import 'package:mawaeedi/features/appointments/data/web_import.dart';

import 'helpers/fakes.dart';

void main() {
  test('يضيف المواعيد المستلمة بحالتها وتذكيرها', () async {
    final repo = FakeAppointmentRepository();
    final client = MockClient((_) async => http.Response(
          '{"appointments":['
          '{"title":"مركز الفرح","notes":"تدريب","startAt":"2026-11-05T14:00:00","reminderMinutes":30,"completed":true},'
          '{"title":"مركز الدولفين","startAt":"2026-11-10T11:00:00","reminderMinutes":30},'
          '{"title":"","startAt":"2026-11-10T11:00:00"}]}',
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ));
    final added = await claimPendingImport(repo, client: client, endpoint: Uri.parse('https://app.test/api/import/claim'));
    expect(added, 2);
    final first = repo.items.firstWhere((a) => a.title == 'مركز الفرح');
    expect(first.status, AppointmentStatus.completed);
    expect(first.notes, 'تدريب');
    expect(first.startAt, DateTime(2026, 11, 5, 14));
    final second = repo.items.firstWhere((a) => a.title == 'مركز الدولفين');
    expect(second.reminderMinutes, 30);
    expect(second.isCompleted, isFalse);
  });

  test('فشل الشبكة لا يضيف شيئاً', () async {
    final repo = FakeAppointmentRepository();
    final added = await claimPendingImport(repo,
        client: MockClient((_) async => throw Exception('offline')), endpoint: Uri.parse('https://app.test/x'));
    expect(added, 0);
    expect(repo.items, isEmpty);
  });
}
