import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/data/settings_repository.dart';
import '../widgets/confirm_dialog.dart';
import 'notification_service.dart';
import 'web/push_bridge.dart';

/// يطلب إذن الإشعارات في الوقت المناسب: أول مرة يحتاج فيها المستخدم تذكيراً.
///
/// يعيد `true` إن كانت الإشعارات مسموحة (أو حالتها غير معروفة).
Future<bool> ensureNotificationPermission(BuildContext context, WidgetRef ref, {bool force = false}) async {
  final service = ref.read(notificationServiceProvider);
  final status = await service.permissionStatus();
  if (!status.isBlocked) return true;

  if (status == NotificationPermission.unavailable) {
    if (context.mounted) await showNotificationsUnavailableDialog(context);
    return false;
  }

  final settings = ref.read(settingsProvider);
  if (!settings.permissionPrompted || force) {
    await ref.read(settingsProvider.notifier).markPermissionPrompted();
    if (await service.requestPermission()) return true;
  }
  if (context.mounted) await showPermissionDeniedDialog(context, ref);
  return false;
}

/// رسالة توضح أن التذكيرات لن تعمل حتى تفعيل الإشعارات من إعدادات الهاتف.
Future<void> showPermissionDeniedDialog(BuildContext context, WidgetRef ref) async {
  if (kIsWeb) {
    await showConfirmDialog(
      context,
      title: 'الإشعارات غير مفعّلة',
      message: webPermissionDeniedHint(),
      confirmLabel: 'حسناً',
      cancelLabel: 'إغلاق',
    );
    return;
  }
  final open = await showConfirmDialog(
    context,
    title: 'الإشعارات غير مفعّلة',
    message: 'لن تصلك تذكيرات المواعيد حتى تسمح لـ«مواعيدي» بالإشعارات من إعدادات الهاتف.',
    confirmLabel: 'فتح الإعدادات',
    cancelLabel: 'لاحقاً',
  );
  if (open) await ref.read(notificationServiceProvider).openSystemSettings();
}

/// في الويب: المتصفح لا يدعم الإشعارات هنا (غالباً iPhone قبل التثبيت).
Future<void> showNotificationsUnavailableDialog(BuildContext context) async {
  await showConfirmDialog(
    context,
    title: 'ثبّت «مواعيدي» أولاً',
    message: notificationsUnavailableHint(),
    confirmLabel: 'حسناً',
    cancelLabel: 'إغلاق',
  );
}

String notificationsUnavailableHint() {
  const bridge = PushBridge();
  if (bridge.isIos && !bridge.isStandalone) {
    return 'في iPhone تصل التذكيرات فقط عندما يكون التطبيق على الشاشة الرئيسية: '
        'افتح الموقع في Safari، ثم زر المشاركة ← «إضافة إلى الشاشة الرئيسية»، وافتحه من أيقونته.';
  }
  return 'هذا المتصفح لا يدعم الإشعارات. حدّث النظام أو جرّب متصفحاً آخر.';
}

String webPermissionDeniedHint() {
  if (const PushBridge().isIos) {
    return 'لن تصلك التذكيرات حتى تسمح بها: الإعدادات ← الإشعارات ← مواعيدي ← السماح بالإشعارات.';
  }
  return 'لن تصلك التذكيرات حتى تسمح بالإشعارات لهذا الموقع من إعدادات المتصفح.';
}
