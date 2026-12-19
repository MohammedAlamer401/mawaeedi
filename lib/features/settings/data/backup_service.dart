import 'dart:convert';

import '../../appointments/data/appointment_repository.dart';
import 'backup_io_stub.dart' if (dart.library.js_interop) 'backup_io_web.dart' as io;

enum BackupResult { saved, cancelled, unsupported }

/// نسخ احتياطي لمواعيد المستخدم إلى ملف JSON واستعادتها منه (المواعيد مخزّنة على الجهاز فقط).
class BackupService {
  BackupService(this._repo);

  final AppointmentRepository _repo;

  bool get supported => io.backupSupported;

  Future<(BackupResult, int)> export() async {
    if (!supported) return (BackupResult.unsupported, 0);
    final items = await _repo.exportAll();
    final now = DateTime.now();
    final stamp = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final text = const JsonEncoder.withIndent('  ').convert({
      'app': 'mawaeedi',
      'version': 1,
      'exportedAt': now.toIso8601String(),
      'appointments': items,
    });
    final ok = await io.saveBackupFile('mawaeedi-backup-$stamp.json', text);
    return (ok ? BackupResult.saved : BackupResult.cancelled, items.length);
  }

  /// يعيد عدد المواعيد المضافة، أو null إن أُلغي الاختيار، أو يرمي [FormatException] لملف غير صالح.
  Future<int?> restore() async {
    final text = await io.pickBackupFile();
    if (text == null) return null;
    final decoded = jsonDecode(text);
    if (decoded is! Map || decoded['app'] != 'mawaeedi' || decoded['appointments'] is! List) {
      throw const FormatException('not a mawaeedi backup');
    }
    return _repo.importBackup((decoded['appointments'] as List).whereType<Map<String, Object?>>().toList());
  }
}
