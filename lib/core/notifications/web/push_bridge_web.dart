import 'dart:js_interop';

/// واجهة `window.mawaeediPush` المعرّفة في `web/push.js`.
extension type _MawaeediPush._(JSObject _) implements JSObject {
  external JSBoolean isSupported();
  external JSBoolean isIos();
  external JSBoolean isStandalone();
  external JSString permission();
  external JSPromise<JSString> requestPermission();
  external JSPromise<JSString?> subscribe(JSString vapidPublicKey);
  external JSPromise<JSString?> currentSubscription();
}

@JS('mawaeediPush')
external _MawaeediPush? get _push;

/// يستدعي دوال إشعارات المتصفح (Web Push) من Dart.
class PushBridge {
  const PushBridge();

  bool get isSupported => _push?.isSupported().toDart ?? false;
  bool get isIos => _push?.isIos().toDart ?? false;
  bool get isStandalone => _push?.isStandalone().toDart ?? false;

  /// `granted` | `denied` | `default` | `unsupported`
  String get permission => _push?.permission().toDart ?? 'unsupported';

  Future<String> requestPermission() async {
    final push = _push;
    if (push == null) return 'unsupported';
    return (await push.requestPermission().toDart).toDart;
  }

  /// اشتراك المتصفح بصيغة JSON (`endpoint` و`keys`)، أو `null` إن تعذّر.
  Future<String?> subscribe(String vapidPublicKey) async {
    final push = _push;
    if (push == null) return null;
    return (await push.subscribe(vapidPublicKey.toJS).toDart)?.toDart;
  }

  Future<String?> currentSubscription() async {
    final push = _push;
    if (push == null) return null;
    return (await push.currentSubscription().toDart)?.toDart;
  }
}
