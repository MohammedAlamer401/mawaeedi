import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mawaeedi/app/router.dart';
import 'package:mawaeedi/features/appointments/controllers/appointments_controller.dart';
import 'package:mawaeedi/features/appointments/data/appointment_model.dart';

import 'helpers/test_app.dart';

/// الحذف من لوحة تفاصيل الموعد (كما يفعل المستخدم) يحذفه فعلاً.
void main() {
  testWidgets('حذف موعد من لوحة التفاصيل', (tester) async {
    final app = await TestApp.create();
    addTearDown(app.dispose);
    final now = DateTime.now();
    final startAt = DateTime(now.year, now.month, now.day, 23, 50);
    await app.container.read(appointmentsControllerProvider).save(
          Appointment(title: 'موعد للحذف', startAt: startAt, reminderMinutes: null, createdAt: now, updatedAt: now),
        );

    await app.pump(tester);
    app.go(AppRoutes.appointmentsTab('today'));
    await settle(tester);

    await tapVisible(tester, find.text('موعد للحذف').first);
    await tapVisible(tester, find.widgetWithText(OutlinedButton, 'حذف'));
    expect(find.text('حذف الموعد'), findsOneWidget);
    await tapVisible(tester, find.widgetWithText(TextButton, 'حذف'));

    expect(app.repo.items, isEmpty);
    expect(find.text('تم حذف الموعد'), findsOneWidget);
  });
}
