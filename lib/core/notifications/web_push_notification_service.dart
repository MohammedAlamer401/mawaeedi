import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../features/appointments/data/appointment_model.dart';
import '../formatting/arabic_plural.dart';
import '../formatting/date_formatter.dart';
import 'notification_service.dart';
import 'web/push_bridge.dart';

/// تذكيرات نسخة الويب عبر خادم الإشعارات (Web Push).
///
/// المتصفح لا يستطيع جدولة إشعار محلي يصل والتطبيق مغلق، فيحتفظ التطبيق
/// بقائمة التذكيرات القادمة ويرسلها كاملة إلى الخادم بعد كل تغيير، والخادم
/// يرسل كل تذكير في وقته. لا يُرسَل للخادم إلا عنوان الموعد ووقت التذكير.
class WebPushNotificationService extends NotificationService {
  WebPushNotificationService({this._bridge = const PushBridge(), http.Client? client, String? apiBase})
      : _client = client ?? http.Client(),
        _apiBase = apiBase ?? const String.fromEnvironment('MAWAEEDI_API');

  final PushBridge _bridge;
  final http.Client _client;

  /// عنوان الخادم؛ فارغ = نفس عنوان الموقع.
  final String _apiBase;

  /// التذكيرات القادمة حسب معرّف الموعد — تُرسل كلها في كل مزامنة.
  final _reminders = <int, Map<String, Object?>>{};

  String? _subscription;
  String? _vapidKey;
  Timer? _debounce;
  Future<void>? _syncing;
  var _dirty = false;
  var _initialized = false;

  static const _syncDelay = Duration(milliseconds: 400);

  Uri _api(String path) =>
      _apiBase.isEmpty ? Uri.base.resolve('/api/$path') : Uri.parse('$_apiBase/api/$path');

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    if (_bridge.isSupported && _bridge.permission == 'granted') {
      _subscription = await _bridge.currentSubscription();
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (!_bridge.isSupported) return false;
    final result = await _bridge.requestPermission();
    if (result != 'granted') return false;
    _dirty = true;
    _scheduleSync();
    return true;
  }

  @override
  Future<NotificationPermission> permissionStatus() async {
    if (!_bridge.isSupported) return NotificationPermission.unavailable;
    return switch (_bridge.permission) {
      'granted' => NotificationPermission.granted,
      // لم يُسأل بعد يُعامل كالرفض حتى يُطلب الإذن، كما في iOS.
      _ => NotificationPermission.denied,
    };
  }

  @override
  Future<void> openSystemSettings() async {}

  @override
  Future<bool> canScheduleExact() async => true;

  @override
  Future<bool> requestExactAlarms() async => true;

  @override
  Future<void> schedule(Appointment appointment) async {
    final id = appointment.notificationId ?? appointment.id;
    if (id == null) return;
    _reminders.remove(id);

    final remindAt = appointment.remindAt;
    if (!appointment.isCompleted && remindAt != null) {
      final now = DateTime.now();
      final fireAt = remindAt.isAfter(now) ? remindAt : appointment.startAt;
      if (fireAt.isAfter(now)) {
        _reminders[id] = {
          'id': id,
          'fireAt': fireAt.toUtc().toIso8601String(),
          'title': appointment.title,
          'body': _body(appointment, fireAt),
        };
      }
    }
    _markChanged();
  }

  String _body(Appointment a, DateTime fireAt) {
    final at = 'الساعة ${DateFormatter.time(a.startAt)}';
    final minutesLeft = a.startAt.difference(fireAt).inMinutes;
    if (minutesLeft <= 0) return 'حان موعدك الآن · $at';
    return 'يبدأ بعد ${ArabicPlural.minutes(minutesLeft)} · $at';
  }

  @override
  Future<void> cancel(int id) async {
    if (_reminders.remove(id) != null) _markChanged();
  }

  @override
  Future<void> cancelAll() async {
    _reminders.clear();
    _markChanged();
  }

  void _markChanged() {
    _dirty = true;
    _scheduleSync();
  }

  /// يجمع التغييرات المتتالية (مثل إعادة المزامنة عند التشغيل) في طلب واحد.
  void _scheduleSync() {
    _debounce?.cancel();
    _debounce = Timer(_syncDelay, () => unawaited(sync()));
  }

  /// يرسل قائمة التذكيرات الحالية للخادم إن تغيّرت. يُعاد المحاولة لاحقاً عند الفشل.
  Future<void> sync() {
    return _syncing ??= _doSync().whenComplete(() => _syncing = null);
  }

  Future<void> _doSync() async {
    if (!_dirty || !_bridge.isSupported || _bridge.permission != 'granted') return;
    try {
      final subscription = await _ensureSubscription();
      if (subscription == null) return;
      _dirty = false;
      final response = await _client.put(
        _api('reminders'),
        headers: {'content-type': 'application/json'},
        body: jsonEncode({
          'subscription': jsonDecode(subscription),
          'reminders': _reminders.values.toList(),
        }),
      );
      if (response.statusCode >= 300) {
        _dirty = true;
        debugPrint('mawaeedi: reminder sync failed (${response.statusCode}) ${response.body}');
      }
    } catch (e) {
      _dirty = true;
      debugPrint('mawaeedi: reminder sync failed: $e');
    }
  }

  Future<String?> _ensureSubscription() async {
    if (_subscription != null) return _subscription;
    _vapidKey ??= await _fetchVapidKey();
    _subscription = await _bridge.subscribe(_vapidKey!);
    return _subscription;
  }

  Future<String> _fetchVapidKey() async {
    final response = await _client.get(_api('config'));
    if (response.statusCode != 200) throw StateError('config ${response.statusCode}');
    return (jsonDecode(response.body) as Map<String, Object?>)['vapidPublicKey'] as String;
  }
}
