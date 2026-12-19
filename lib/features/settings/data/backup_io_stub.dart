/// خارج الويب: لا يوجد حفظ ملفات/اختيارها بعد.
bool get backupSupported => false;

Future<bool> saveBackupFile(String name, String text) async => false;

Future<String?> pickBackupFile() async => null;
