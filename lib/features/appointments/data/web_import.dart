import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'appointment_model.dart';
import 'appointment_repository.dart';

/// في نسخة الويب: يستلم مواعيد وضعها صاحب التطبيق على الخادم (مرة واحدة)
/// ويضيفها لقاعدة الجهاز. يعيد عدد ما أُضيف؛ أي فشل يُتجاهل بهدوء.
Future<int> claimPendingImport(AppointmentRepository repo, {http.Client? client, Uri? endpoint}) async {
  final c = client ?? http.Client();
  try {
    final response = await c.post(endpoint ?? Uri.base.resolve('/api/import/claim'));
    if (response.statusCode != 200) return 0;
    final list = (jsonDecode(response.body) as Map<String, Object?>)['appointments'] as List? ?? const [];
    final now = DateTime.now();
    var added = 0;
    for (final item in list.cast<Map<String, Object?>>()) {
      final title = (item['title'] as String?)?.trim();
      final startAt = DateTime.tryParse(item['startAt'] as String? ?? '');
      if (title == null || title.isEmpty || startAt == null) continue;
      final notes = (item['notes'] as String?)?.trim();
      final saved = await repo.insertAppointment(Appointment(
        title: title,
        notes: notes == null || notes.isEmpty ? null : notes,
        startAt: startAt.toLocal(),
        reminderMinutes: item['reminderMinutes'] as int?,
        createdAt: now,
        updatedAt: now,
      ));
      if (item['completed'] == true) await repo.markAppointmentCompleted(saved.id!);
      added++;
    }
    return added;
  } catch (e) {
    debugPrint('mawaeedi: import skipped: $e');
    return 0;
  } finally {
    if (client == null) c.close();
  }
}
