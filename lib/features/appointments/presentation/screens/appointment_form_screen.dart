import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/formatting/arabic_plural.dart';
import '../../../../core/formatting/date_formatter.dart';
import '../../../../core/notifications/permission_flow.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/labeled_field.dart';
import '../../../settings/data/settings_repository.dart';
import '../../controllers/appointments_controller.dart';
import '../../data/appointment_model.dart';
import '../../data/appointment_repository.dart';

/// إضافة موعد أو تعديله (القسم 4.2).
class AppointmentFormScreen extends ConsumerStatefulWidget {
  const AppointmentFormScreen({super.key, this.appointmentId});

  /// `null` للإضافة.
  final int? appointmentId;

  @override
  ConsumerState<AppointmentFormScreen> createState() => _AppointmentFormScreenState();
}

class _AppointmentFormScreenState extends ConsumerState<AppointmentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _notes = TextEditingController();

  late final Future<Appointment?> _initial = widget.appointmentId == null
      ? Future.value(null)
      : ref.read(appointmentRepositoryProvider).getAppointment(widget.appointmentId!);

  Appointment? _original;
  var _loaded = false;
  DateTime? _date = DateFormatter.today();
  TimeOfDay? _time;
  int? _reminder = 15;
  var _dirty = false;
  var _saving = false;
  var _submitted = false;

  bool get _editing => widget.appointmentId != null;

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _fill(Appointment? a) {
    if (_loaded) return;
    _loaded = true;
    if (a == null) return;
    _original = a;
    _title.text = a.title;
    _notes.text = a.notes ?? '';
    _date = DateFormatter.dateOnly(a.startAt);
    _time = TimeOfDay.fromDateTime(a.startAt);
    _reminder = a.reminderMinutes;
  }

  DateTime? get _startAt =>
      _date == null || _time == null ? null : DateTime(_date!.year, _date!.month, _date!.day, _time!.hour, _time!.minute);

  void _touch(VoidCallback change) => setState(() {
        change();
        _dirty = true;
      });

  Future<void> _pickDate() async {
    final today = DateFormatter.today();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? today,
      firstDate: DateTime(today.year - 5),
      lastDate: DateTime(today.year + 10, 12, 31),
      helpText: 'تاريخ الموعد',
      cancelText: 'إلغاء',
      confirmText: 'تم',
    );
    if (picked != null) _touch(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final now = TimeOfDay.now();
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? TimeOfDay(hour: (now.hour + 1) % 24, minute: 0),
      helpText: 'وقت الموعد',
      cancelText: 'إلغاء',
      confirmText: 'تم',
    );
    if (picked != null) _touch(() => _time = picked);
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final valid = _formKey.currentState!.validate();
    final startAt = _startAt;
    if (!valid || startAt == null) return;

    // تنبيه قبل حفظ موعد في الماضي (القسم 5) — فقط إن تغيّر وقته.
    final timeChanged = _original == null || _original!.startAt != startAt;
    if (timeChanged && startAt.isBefore(DateTime.now())) {
      final proceed = await showConfirmDialog(
        context,
        title: 'موعد في الماضي',
        message: 'وقت هذا الموعد قد مضى، ولن يصلك تذكير به. هل تريد حفظه على أي حال؟',
        confirmLabel: 'حفظ على أي حال',
        cancelLabel: 'تعديل الوقت',
      );
      if (!proceed) return;
    }

    if (!mounted) return;
    if (_reminder != null && ref.read(settingsProvider).notificationsEnabled) {
      await ensureNotificationPermission(context, ref);
    }

    setState(() => _saving = true);
    final now = DateTime.now();
    final draft = (_original ??
            Appointment(title: '', startAt: startAt, createdAt: now, updatedAt: now))
        .copyWith(
      title: _title.text.trim(),
      notes: () => _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      startAt: startAt,
      reminderMinutes: () => _reminder,
    );
    try {
      final (_, outcome) = await ref.read(appointmentsControllerProvider).save(draft);
      if (!mounted) return;
      setState(() => _dirty = false);
      showAppSnackBar(context, switch (outcome) {
        ReminderOutcome.scheduled => 'تم حفظ الموعد وجدولة التذكير',
        ReminderOutcome.none => 'تم حفظ الموعد',
        ReminderOutcome.disabledInSettings => 'تم حفظ الموعد — التذكيرات متوقفة من الإعدادات',
        ReminderOutcome.permissionDenied => 'تم حفظ الموعد، لكن التذكير لن يصل حتى تفعيل الإشعارات',
      });
      context.pop();
    } catch (e, st) {
      debugPrint('mawaeedi: save failed: $e $st');
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnackBar(context, 'تعذّر حفظ الموعد. حاول مرة أخرى.');
    }
  }

  Future<void> _confirmLeave() async {
    if (await confirmDiscardChanges(context) && mounted) {
      setState(() => _dirty = false);
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 18);
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(_editing ? 'تعديل الموعد' : 'موعد جديد')),
        body: FutureBuilder(
          future: _initial,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (_editing && snapshot.data == null) {
              return Center(child: Text('هذا الموعد لم يعد موجوداً', style: context.text.labelMuted));
            }
            _fill(snapshot.data);
            return Form(
              key: _formKey,
              onChanged: () {
                if (!_dirty) setState(() => _dirty = true);
              },
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LabeledField(
                      label: 'عنوان الموعد',
                      required: true,
                      controller: _title,
                      hint: 'مثال: موعد الطبيب',
                      maxLength: 100,
                      autofocus: !_editing,
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'اكتب عنوان الموعد' : null,
                    ),
                    gap,
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: PickerField(
                            label: 'التاريخ',
                            required: true,
                            icon: Icons.calendar_month_rounded,
                            value: _date == null ? null : DateFormatter.short(_date!),
                            errorText: _submitted && _date == null ? 'اختر التاريخ' : null,
                            onTap: _pickDate,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: PickerField(
                            label: 'الوقت',
                            required: true,
                            icon: Icons.schedule_rounded,
                            value: _startAt == null ? null : DateFormatter.time(_startAt!),
                            errorText: _submitted && _time == null ? 'اختر الوقت' : null,
                            onTap: _pickTime,
                          ),
                        ),
                      ],
                    ),
                    if (_date != null) ...[
                      const SizedBox(height: 6),
                      Text(DateFormatter.full(_date!), style: context.text.caption),
                    ],
                    const SizedBox(height: 24),
                    const FormSectionTitle('التذكير'),
                    const SizedBox(height: 10),
                    _ReminderPicker(value: _reminder, onChanged: (v) => _touch(() => _reminder = v)),
                    if (_reminder != null && _startAt != null) ...[
                      const SizedBox(height: 16),
                      _ReminderSummary(startAt: _startAt!, minutes: _reminder!),
                    ],
                    gap,
                    LabeledField(
                      label: 'ملاحظات',
                      controller: _notes,
                      hint: 'اختياري',
                      maxLength: 500,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      maxLines: 4,
                    ),
                    const SizedBox(height: 28),
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                            )
                          : Text(_editing ? 'حفظ التعديلات' : 'حفظ الموعد'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(onPressed: () => Navigator.maybePop(context), child: const Text('إلغاء')),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// خيارات التذكير في صف واحد بعرض متساوٍ.
class _ReminderPicker extends StatelessWidget {
  const _ReminderPicker({required this.value, required this.onChanged});

  final int? value;
  final ValueChanged<int?> onChanged;

  static String _label(int? m) => switch (m) {
        null => 'بدون',
        60 => 'ساعة',
        _ => '$m د',
      };

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        for (final (i, m) in reminderOptions.indexed) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Material(
              color: value == m ? p.primarySoft : p.surface,
              shape: StadiumBorder(side: BorderSide(color: value == m ? p.primary : p.border)),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => onChanged(m),
                child: SizedBox(
                  height: 44,
                  child: Center(
                    child: Text(
                      _label(m),
                      style: AppTextStyles.tabular(AppTextStyles.style(
                        13.5,
                        value == m ? FontWeight.w700 : FontWeight.w500,
                        color: value == m ? p.primary : p.textPrimary,
                      )),
                      maxLines: 1,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// صندوق ناعم يوضح متى سيصل التذكير — مثل «مستحقاتي من الخدمة» في «نسبتي».
class _ReminderSummary extends StatelessWidget {
  const _ReminderSummary({required this.startAt, required this.minutes});

  final DateTime startAt;
  final int minutes;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final at = startAt.subtract(Duration(minutes: minutes));
    final now = DateTime.now();
    final passed = at.isBefore(now);
    final fireAt = passed ? startAt : at;
    final fg = passed ? p.warning : p.primaryDark;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: passed ? p.warningSoft : p.primarySoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('سيصلك التذكير', style: AppTextStyles.style(15, FontWeight.w500, color: fg)),
          const SizedBox(height: 6),
          Text(
            startAt.isBefore(now) ? 'لن يصل — الموعد مضى' : DateFormatter.time(fireAt),
            style: AppTextStyles.tabular(AppTextStyles.style(30, FontWeight.w700, color: fg, height: 1.3)),
          ),
          const SizedBox(height: 4),
          Text(
            passed
                ? 'وقت التذكير مضى، فستُنبَّه عند بدء الموعد'
                : '${DateFormatter.relativeDay(fireAt)} · ${ArabicPlural.reminder(minutes)}',
            style: context.text.caption,
          ),
        ],
      ),
    );
  }
}
