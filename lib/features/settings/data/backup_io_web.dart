import 'dart:js_interop';

@JS('appBackup.save')
external JSPromise<JSBoolean> _save(String name, String text);

@JS('appBackup.pick')
external JSPromise<JSString?> _pick();

bool get backupSupported => true;

/// يحفظ الملف عبر قائمة المشاركة («الحفظ في الملفات» في iPhone) أو تنزيل مباشر.
Future<bool> saveBackupFile(String name, String text) async {
  try {
    return (await _save(name, text).toDart).toDart;
  } catch (_) {
    return false;
  }
}

/// يفتح اختيار الملفات ويعيد نص الملف، أو null عند الإلغاء.
Future<String?> pickBackupFile() async {
  try {
    return (await _pick().toDart)?.toDart;
  } catch (_) {
    return null;
  }
}
