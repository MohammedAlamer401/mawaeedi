import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'app_svg_icon.dart';

// صفحات الإعدادات الموحّدة بين تطبيقاتي بأسلوب «مؤذن ليبيا».
// المصدر: D:\icon_kit\settings_kit.dart — يُنسخ لكل تطبيق بـ `python D:/icon_kit/gen_dart.py`.

/// ألوان صفحة الإعدادات: خلفية رمادية فاتحة وبطاقات بيضاء (وما يقابلها في الوضع الداكن).
abstract final class SettingsStyle {
  static bool _dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

  static Color background(BuildContext c) =>
      _dark(c) ? const Color(0xFF000000) : const Color(0xFFF2F2F7);

  static Color card(BuildContext c) =>
      _dark(c) ? const Color(0xFF1C1C1E) : Colors.white;

  static Color muted(BuildContext c) =>
      _dark(c) ? const Color(0xFF98989F) : const Color(0xFF8E8E93);

  static Color divider(BuildContext c) =>
      _dark(c) ? const Color(0xFF38383A) : const Color(0xFFE5E5EA);
}

/// زر دائري (رجوع أو إغلاق) أعلى الصفحة.
class SettingsCircleButton extends StatelessWidget {
  const SettingsCircleButton({
    super.key,
    required this.onTap,
    this.close = false,
    this.tooltip,
  });

  final VoidCallback onTap;
  final bool close;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Tooltip(
      message: tooltip ?? (close ? 'إغلاق' : 'رجوع'),
      child: Material(
        color: SettingsStyle.card(context),
        shape: CircleBorder(
          side: BorderSide(color: SettingsStyle.divider(context)),
        ),
        elevation: dark ? 0 : 2,
        shadowColor: Colors.black26,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              close ? Icons.close_rounded : Icons.arrow_back_ios_new_rounded,
              size: close ? 26 : 22,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

/// صفحة إعدادات: زر رجوع دائري (إن أمكن الرجوع)، عنوان كبير عريض، ثم الأقسام.
class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.title,
    required this.children,
    this.close = false,
    this.actions = const [],
    this.footer,
  });

  final String title;
  final List<Widget> children;

  /// زر «إغلاق» (×) بدل «رجوع» كما في الصفحة الرئيسية للإعدادات.
  final bool close;
  final List<Widget> actions;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    final base = Theme.of(context);
    // صفوف ListTile ومفاتيح Switch وبطاقات Card القديمة داخل الصفحة تأخذ نفس الشكل.
    return Theme(
      data: base.copyWith(
        cardTheme: base.cardTheme.copyWith(
          color: SettingsStyle.card(context),
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        ),
        dividerTheme: base.dividerTheme.copyWith(
          color: SettingsStyle.divider(context),
          thickness: .7,
          space: 1,
        ),
        listTileTheme: base.listTileTheme.copyWith(
          contentPadding: const EdgeInsetsDirectional.fromSTEB(14, 2, 10, 2),
          horizontalTitleGap: 14,
          minVerticalPadding: 10,
          iconColor: SettingsStyle.muted(context),
          titleTextStyle: base.textTheme.bodyLarge?.copyWith(
            fontSize: 16.5,
            fontWeight: FontWeight.w500,
            color: base.colorScheme.onSurface,
          ),
          subtitleTextStyle: base.textTheme.bodySmall?.copyWith(
            fontSize: 13.5,
            color: SettingsStyle.muted(context),
          ),
        ),
        switchTheme: SwitchThemeData(
          thumbColor: const WidgetStatePropertyAll(Colors.white),
          trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? AppBadgeColors.green
                : SettingsStyle.divider(context),
          ),
          trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        ),
      ),
      child: Scaffold(
      backgroundColor: SettingsStyle.background(context),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          children: [
            if (canPop || actions.isNotEmpty)
              Row(
                children: [
                  if (canPop)
                    SettingsCircleButton(
                      close: close,
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                  const Spacer(),
                  ...actions,
                ],
              ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(4, 14, 4, 6),
              child: Text(
                title,
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
            ...children,
            if (footer != null) ...[const SizedBox(height: 28), footer!],
          ],
        ),
      ),
      ),
    );
  }
}

/// مجموعة صفوف داخل بطاقة بيضاء مستديرة، بعنوان رمادي اختياري فوقها وملاحظة تحتها.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    this.title,
    this.footer,
    required this.children,
    this.dividerInset = 62,
    this.gap = 18,
  });

  final String? title;
  final String? footer;
  final List<Widget> children;

  /// بداية الفاصل بين الصفوف (بعد الشارة)؛ 16 للصفوف بلا أيقونات.
  final double dividerInset;

  /// المسافة فوق القسم.
  final double gap;

  @override
  Widget build(BuildContext context) {
    final rows = children.where((w) => w is! SizedBox || w.child != null);
    return Padding(
      padding: EdgeInsets.only(top: gap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 8, 10),
              child: Text(
                title!,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: SettingsStyle.muted(context),
                ),
              ),
            ),
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            // Material (لا ColoredBox) حتى يظهر أثر الضغط في الصفوف وتعمل ListTile داخلها.
            child: Material(
              color: SettingsStyle.card(context),
              child: Column(
                children: [
                  for (final (i, row) in rows.indexed) ...[
                    if (i > 0)
                      Padding(
                        padding: EdgeInsetsDirectional.only(start: dividerInset),
                        child: Divider(
                          height: 1,
                          thickness: .7,
                          color: SettingsStyle.divider(context),
                        ),
                      ),
                    row,
                  ],
                ],
              ),
            ),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 10, 0),
              child: Text(
                footer!,
                style: TextStyle(fontSize: 13.5, color: SettingsStyle.muted(context)),
              ),
            ),
        ],
      ),
    );
  }
}

/// صف إعدادات: شارة ملوّنة، عنوان (ووصف)، قيمة رمادية، وسهم «<» عند إمكانية الضغط.
class SettingsTile extends StatelessWidget {
  const SettingsTile({
    super.key,
    required this.title,
    this.icon,
    this.iconColor,
    this.leading,
    this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
    this.destructive = false,
    this.chevron = true,
  });

  final String title;

  /// مسار أيقونة من [AppSvgIcons] تُعرض داخل شارة دائرية.
  final String? icon;
  final Color? iconColor;

  /// بديل الشارة (صورة المستخدم مثلًا).
  final Widget? leading;
  final String? subtitle;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// للحذف وتسجيل الخروج: شارة وعنوان باللون الأحمر.
  final bool destructive;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final muted = SettingsStyle.muted(context);
    final red = Theme.of(context).colorScheme.error;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 58),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 10, 10),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 12)]
              else if (icon != null) ...[
                AppIconBadge(
                  icon!,
                  size: 34,
                  color: destructive ? AppBadgeColors.red : iconColor,
                ),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w500,
                        color: destructive
                            ? red
                            : Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    if (subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          subtitle!,
                          style: TextStyle(fontSize: 13.5, color: muted),
                        ),
                      ),
                  ],
                ),
              ),
              if (value != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 8),
                  child: Text(value!, style: TextStyle(fontSize: 15, color: muted)),
                ),
              if (trailing != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 8),
                  child: trailing!,
                )
              else if (onTap != null && chevron)
                // chevron_right يُعكس تلقائيًا في RTL فيظهر «<» كما في مؤذن ليبيا.
                Icon(Icons.chevron_right_rounded, size: 26, color: muted.withValues(alpha: .7)),
            ],
          ),
        ),
      ),
    );
  }
}

/// صف بمفتاح تشغيل/إيقاف أخضر بأسلوب iOS.
class SettingsSwitchTile extends StatelessWidget {
  const SettingsSwitchTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.icon,
    this.iconColor,
    this.subtitle,
  });

  final String title;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? icon;
  final Color? iconColor;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return SettingsTile(
      title: title,
      icon: icon,
      iconColor: iconColor,
      subtitle: subtitle,
      onTap: onChanged == null ? null : () => onChanged!(!value),
      trailing: CupertinoSwitch(
        value: value,
        onChanged: onChanged,
        activeTrackColor: AppBadgeColors.green,
      ),
    );
  }
}
