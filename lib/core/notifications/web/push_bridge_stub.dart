/// بديل غير مستخدم خارج الويب — حتى يُبنى التطبيق على Android/iOS.
class PushBridge {
  const PushBridge();

  bool get isSupported => false;
  bool get isIos => false;
  bool get isStandalone => false;
  String get permission => 'unsupported';

  Future<String> requestPermission() async => 'unsupported';
  Future<String?> subscribe(String vapidPublicKey) async => null;
  Future<String?> currentSubscription() async => null;
}
