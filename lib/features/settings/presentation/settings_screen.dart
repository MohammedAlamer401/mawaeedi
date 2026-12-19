import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/notifications/permission_flow.dart';
import '../../../core/widgets/app_svg_icon.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/labeled_field.dart';
import '../../../core/widgets/settings_kit.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../appointments/controllers/appointments_controller.dart';
import '../../appointments/data/appointment_repository.dart';
import '../data/backup_service.dart';
import '../data/settings_repository.dart';

/// حالة الإذن من النظام ودقة التنبيهات؛ تُحدَّث عند العودة إلى التطبيق.
final notificationSystemStateProvider =
    FutureProvider.autoDispose<(NotificationPermission, bool exact)>((ref) async {
  final service = ref.watch(notificationServiceProvider);
  return (await service.permissionStatus(), await service.canScheduleExact());
});

/// «حسابي»: بطاقة الاسم ثم الإعدادات (القسم 4.4) — بنفس ترتيب إعدادات «نسبتي».
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  static const version = '1.0.0';

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // بعد الرجوع من إعدادات الهاتف قد يتغير الإذن.
    _lifecycle = AppLifecycleListener(onResume: () => ref.invalidate(notificationSystemStateProvider));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _backup() async {
    final service = BackupService(ref.read(appointmentRepositoryProvider));
    final (result, count) = await service.export();
    if (!mounted) return;
    showAppSnackBar(
      context,
      switch (result) {
        BackupResult.saved => 'تم حفظ نسخة بـ $count موعد',
        BackupResult.cancelled => 'لم تُحفظ النسخة',
        BackupResult.unsupported => 'النسخ الاحتياطي متاح في نسخة الويب فقط',
      },
    );
  }

  Future<void> _restore() async {
    final service = BackupService(ref.read(appointmentRepositoryProvider));
    if (!service.supported) {
      showAppSnackBar(context, 'الاستعادة متاحة في نسخة الويب فقط');
      return;
    }
    try {
      final added = await service.restore();
      if (!mounted || added == null) return;
      await ref.read(appointmentsControllerProvider).resyncAll();
      ref.read(appointmentsRevisionProvider.notifier).bump();
      if (!mounted) return;
      showAppSnackBar(context, added == 0 ? 'كل مواعيد الملف موجودة بالفعل' : 'تمت استعادة $added موعد');
    } catch (_) {
      if (mounted) showAppSnackBar(context, 'هذا الملف ليس نسخة احتياطية من مواعيدي');
    }
  }

  Future<void> _toggleNotifications(bool on) async {
    if (on && !await ensureNotificationPermission(context, ref, force: true)) {
      ref.invalidate(notificationSystemStateProvider);
      return;
    }
    await ref.read(settingsProvider.notifier).setNotificationsEnabled(on);
    await ref.read(appointmentsControllerProvider).resyncAll();
    ref.invalidate(notificationSystemStateProvider);
    if (mounted) showAppSnackBar(context, on ? 'تم تفعيل التذكيرات' : 'تم إيقاف كل التذكيرات');
  }

  Future<void> _requestExact() async {
    await ref.read(notificationServiceProvider).requestExactAlarms();
    // يُعاد الحساب عند العودة من شاشة النظام عبر onResume.
  }

  Future<void> _editName(String? current) async {
    final controller = TextEditingController(text: current ?? '');
    final formKey = GlobalKey<FormState>();
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 24),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('اسمك', style: context.text.cardTitle),
              const SizedBox(height: 16),
              LabeledField(
                label: 'الاسم',
                controller: controller,
                hint: 'مثال: محمد',
                maxLength: 40,
                autofocus: true,
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 8),
              Text('يظهر في التحية على الشاشة الرئيسية فقط، ويبقى على هاتفك.', style: context.text.caption),
              const SizedBox(height: 20),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('حفظ')),
            ],
          ),
        ),
      ),
    );
    if (saved == true) await ref.read(settingsProvider.notifier).setDisplayName(controller.text);
    controller.dispose();
  }

  Future<void> _pickTheme(ThemeMode current) async {
    final picked = await showModalBottomSheet<ThemeMode>(
      context: context,
      builder: (context) => SafeArea(
        child: RadioGroup<ThemeMode>(
          groupValue: current,
          onChanged: (value) => Navigator.pop(context, value),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('مظهر التطبيق', style: context.text.cardTitle),
              ),
              for (final mode in [ThemeMode.system, ThemeMode.light, ThemeMode.dark])
                RadioListTile<ThemeMode>(value: mode, title: Text(themeModeLabel(mode))),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (picked != null) await ref.read(settingsProvider.notifier).setThemeMode(picked);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final system = ref.watch(notificationSystemStateProvider).value;
    final permission = system?.$1;
    final denied = permission?.isBlocked ?? false;
    final isAndroid = defaultTargetPlatform == TargetPlatform.android;
    final p = context.palette;

    return SettingsPage(
      title: 'حسابي',
      footer: Column(
        children: [
          const MawaeediLogo(size: 56),
          const SizedBox(height: 8),
          Text('مواعيدي — جدولي في متناول يدي', style: context.text.caption, textAlign: TextAlign.center),
        ],
      ),
      children: [
        SettingsSection(children: [
          SettingsTile(
            leading: const CurrentUserAvatar(radius: 28),
            title: settings.displayName ?? 'أضف اسمك',
            subtitle: 'مواعيدي الشخصية',
            onTap: () => _editName(settings.displayName),
          ),
        ]),
        SettingsSection(title: 'الإشعارات', children: [
          SettingsSwitchTile(
            icon: AppSvgIcons.bell,
            title: 'تذكيرات المواعيد',
            subtitle: settings.notificationsEnabled ? 'تنبيه قبل كل موعد له تذكير' : 'لن تصلك أي تذكيرات',
            value: settings.notificationsEnabled && !denied,
            onChanged: _toggleNotifications,
          ),
          if (settings.notificationsEnabled && denied)
            SettingsTile(
              icon: AppSvgIcons.warning,
              title: permission == NotificationPermission.unavailable
                  ? 'ثبّت التطبيق لتصلك التذكيرات'
                  : 'الإشعارات ممنوعة من النظام',
              subtitle: switch (permission) {
                NotificationPermission.unavailable => notificationsUnavailableHint(),
                _ when kIsWeb => webPermissionDeniedHint(),
                _ => 'اضغط لفتح إعدادات الهاتف والسماح بها',
              },
              onTap: kIsWeb ? null : () => ref.read(notificationServiceProvider).openSystemSettings(),
            ),
          if (isAndroid && settings.notificationsEnabled && !denied)
            SettingsTile(
              icon: AppSvgIcons.alarm,
              title: 'تذكير بدقة الدقيقة',
              subtitle: system?.$2 ?? true
                  ? 'مفعّل — يصل التذكير في وقته تماماً'
                  : 'قد يتأخر التذكير دقائق لتوفير البطارية. اضغط للسماح بالدقة',
              trailing: system?.$2 ?? true ? Icon(Icons.check_circle_rounded, color: p.success) : null,
              onTap: system?.$2 ?? true ? null : _requestExact,
            ),
        ]),
        SettingsSection(title: 'المظهر', children: [
          SettingsTile(
            icon: AppSvgIcons.theme,
            title: 'مظهر التطبيق',
            value: themeModeLabel(settings.themeMode),
            onTap: () => _pickTheme(settings.themeMode),
          ),
        ]),
        SettingsSection(
          title: 'النسخ الاحتياطي',
          footer: 'مواعيدك محفوظة على هذا الجهاز فقط، وتُحذف إن حذفتَ التطبيق من الشاشة الرئيسية. احفظ نسخة في «الملفات» بين حين وآخر، واستعدها عند الحاجة (لا يُحذف شيء، وتُضاف المواعيد غير الموجودة فقط).',
          children: [
            SettingsTile(
              icon: AppSvgIcons.cloud,
              title: 'حفظ نسخة احتياطية',
              onTap: _backup,
            ),
            SettingsTile(
              icon: AppSvgIcons.refresh,
              title: 'استعادة من نسخة',
              onTap: _restore,
            ),
          ],
        ),
        SettingsSection(title: 'عن التطبيق', children: [
          const SettingsTile(
            icon: AppSvgIcons.info,
            title: 'الخصوصية',
            subtitle: kIsWeb
                ? 'مواعيدك محفوظة على هذا الجهاز. لإيصال التذكير يُرسَل عنوان الموعد ووقت تذكيره فقط إلى خادم الإشعارات، ويُحذف بعد الإرسال.'
                : 'كل مواعيدك محفوظة على هذا الهاتف فقط، ولا تُرسَل لأي جهة.',
          ),
          SettingsTile(
            icon: AppSvgIcons.calendar,
            title: 'الإصدار',
            value: SettingsScreen.version,
          ),
        ]),
      ],
    );
  }
}
