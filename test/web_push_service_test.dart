import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mawaeedi/core/notifications/notification_service.dart';
import 'package:mawaeedi/core/notifications/web/push_bridge.dart';
import 'package:mawaeedi/core/notifications/web_push_notification_service.dart';
import 'package:mawaeedi/features/appointments/data/appointment_model.dart';

class _FakeBridge implements PushBridge {
  _FakeBridge({this.isSupported = true, this.permission = 'granted'});

  @override
  final bool isSupported;
  @override
  String permission;
  @override
  bool get isIos => true;
  @override
  bool get isStandalone => true;

  String? subscribedWith;

  @override
  Future<String> requestPermission() async => permission = 'granted';

  @override
  Future<String?> subscribe(String vapidPublicKey) async {
    subscribedWith = vapidPublicKey;
    return jsonEncode({
      'endpoint': 'https://web.push.apple.com/abc',
      'keys': {'p256dh': 'P', 'auth': 'A'},
    });
  }

  @override
  Future<String?> currentSubscription() async => null;
}

Appointment _appointment(int id, Duration fromNow, {int? reminder = 10}) {
  final now = DateTime.now();
  return Appointment(
    id: id,
    notificationId: id,
    title: 'موعد $id',
    startAt: now.add(fromNow),
    reminderMinutes: reminder,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  late List<http.Request> requests;
  late MockClient client;

  setUp(() {
    requests = [];
    client = MockClient((request) async {
      requests.add(request);
      if (request.url.path == '/api/config') return http.Response('{"vapidPublicKey":"KEY"}', 200);
      return http.Response('{"ok":true}', 200);
    });
  });

  test('batches changes into one full-list sync to the server', () async {
    final bridge = _FakeBridge();
    final service = WebPushNotificationService(bridge: bridge, client: client, apiBase: 'https://app.test');
    await service.initialize();

    await service.cancelAll();
    await service.schedule(_appointment(1, const Duration(hours: 2)));
    await service.schedule(_appointment(2, const Duration(hours: 3)));
    await service.schedule(_appointment(3, const Duration(hours: 1), reminder: null)); // بلا تذكير
    await service.cancel(2);
    await Future<void>.delayed(const Duration(milliseconds: 600));
    await service.sync();

    expect(bridge.subscribedWith, 'KEY');
    final puts = requests.where((r) => r.method == 'PUT').toList();
    expect(puts, hasLength(1));
    expect(puts.single.url.toString(), 'https://app.test/api/reminders');
    final body = jsonDecode(puts.single.body) as Map<String, Object?>;
    expect((body['subscription'] as Map)['endpoint'], 'https://web.push.apple.com/abc');
    final reminders = (body['reminders'] as List).cast<Map<String, Object?>>();
    expect(reminders.map((r) => r['id']), [1]);
    expect(reminders.single['title'], 'موعد 1');
    expect(reminders.single['body'], startsWith('يبدأ بعد 10 دقائق'));
    expect(DateTime.parse(reminders.single['fireAt'] as String).isUtc, isTrue);
  });

  test('does not sync without notification permission, and reports it', () async {
    final bridge = _FakeBridge(permission: 'default');
    final service = WebPushNotificationService(bridge: bridge, client: client, apiBase: 'https://app.test');
    await service.schedule(_appointment(1, const Duration(hours: 2)));
    await service.sync();
    expect(requests, isEmpty);
    expect(await service.permissionStatus(), NotificationPermission.denied);

    expect(await service.requestPermission(), isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 600));
    await service.sync();
    expect(requests.where((r) => r.method == 'PUT'), hasLength(1));
  });

  test('unsupported browser (iPhone Safari before install) is unavailable', () async {
    final service = WebPushNotificationService(bridge: _FakeBridge(isSupported: false), client: client);
    expect(await service.permissionStatus(), NotificationPermission.unavailable);
    expect(NotificationPermission.unavailable.isBlocked, isTrue);
    expect(await service.requestPermission(), isFalse);
  });

  test('failed sync is retried on the next change', () async {
    var fail = true;
    final flaky = MockClient((request) async {
      requests.add(request);
      if (request.url.path == '/api/config') return http.Response('{"vapidPublicKey":"KEY"}', 200);
      return http.Response('', fail ? 503 : 200);
    });
    final service = WebPushNotificationService(bridge: _FakeBridge(), client: flaky, apiBase: 'https://app.test');
    await service.schedule(_appointment(1, const Duration(hours: 2)));
    await Future<void>.delayed(const Duration(milliseconds: 600)); // المحاولة الأولى تفشل
    int puts() => requests.where((r) => r.method == 'PUT').length;
    expect(puts(), 1);
    fail = false;
    await service.sync(); // يعيد المحاولة وتنجح
    expect(puts(), 2);
    await service.sync(); // لا تغيير جديد: لا طلب
    expect(puts(), 2);
  });
}
