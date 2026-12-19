import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'app_svg_icon.dart';

// صفحات الإعدادات الموحّدة بين تطبيقاتي بأسلوب «مؤذن ليبيا».
// المصدر: D:\icon_kit\settings_kit.dart — يُنسخ لكل تطبيق بـ `python D:/icon_kit/gen_dart.py`.

/// ألوان صفحة الإعدادات: خلفية رمادية فاتحة وبطاقات بيضاء (وما يقابلها في الوضع الداكن).
abstract final class SettingsStyle {
  /// الهوية الزجاجية (تجريبية، مفعّلة في مواعيدي فقط): بطاقات شبه شفافة مموّهة فوق خلفية متدرّجة.
  static bool glass = false;

  static bool _dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

  static Color background(BuildContext c) => glass
      ? Colors.transparent
      : _dark(c)
          ? const Color(0xFF000000)
          : const Color(0xFFF2F2F7);

  static Color card(BuildContext c) => glass
      ? (_dark(c) ? const Color(0x8C1E2740) : const Color(0xD9FFFFFF))
      : (_dark(c) ? const Color(0xFF1C1C1E) : Colors.white);

  static Color muted(BuildContext c) =>
      _dark(c) ? const Color(0xFF98989F) : const Color(0xFF8E8E93);

  static Color divider(BuildContext c) => glass
      ? (_dark(c) ? const Color(0x1FFFFFFF) : const Color(0x8CFFFFFF))
      : (_dark(c) ? const Color(0xFF38383A) : const Color(0xFFE5E5EA));

  /// حافة البطاقة الزجاجية.
  static Color glassBorder(BuildContext c) =>
      _dark(c) ? const Color(0x1FFFFFFF) : const Color(0xCCFFFFFF);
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
          padding: EdgeInsets.fromLTRB(16, 8, 16, 40 + MediaQuery.paddingOf(context).bottom),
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
          _SectionCard(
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

/// شريط التنقل السفلي الزجاجي العائم (كما في «مؤذن ليبيا»): كبسولة شفافة مموّهة بحافة فاتحة،
/// أيقونة فوقها اسمها، والمختار بلون التطبيق خلف كبسولة باهتة.
/// يأخذ نفس [NavigationDestination] التي يأخذها NavigationBar.
class GlassNavBar extends StatelessWidget {
  const GlassNavBar({
    super.key,
    required this.selectedIndex,
    required this.destinations,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final List<NavigationDestination> destinations;
  final ValueChanged<int> onDestinationSelected;

  /// ارتفاع الكبسولة نفسها.
  static const double height = 68;

  /// الارتفاع الكلي مع الهوامش (بدون هامش النظام السفلي).
  static const double totalHeight = height + 18;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final radius = BorderRadius.circular(30);
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 6, 14, bottom > 0 ? bottom : 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: dark ? .45 : .12),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: dark
                      ? [const Color(0xCC3A3A3C), const Color(0xB81C1C1E)]
                      : [const Color(0xEBFFFFFF), const Color(0xC7F7F7FA)],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: dark ? .14 : .85),
                ),
              ),
              child: SizedBox(
                height: height,
                child: Row(
                  children: [
                    for (final (i, d) in destinations.indexed)
                      Expanded(
                        child: _GlassNavButton(
                          destination: d,
                          selected: i == selectedIndex,
                          onTap: () => onDestinationSelected(i),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassNavButton extends StatelessWidget {
  const _GlassNavButton({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final NavigationDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.primary : SettingsStyle.muted(context);
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: selected ? 54 : 40,
              height: 32,
              decoration: BoxDecoration(
                color: selected
                    ? scheme.primary.withValues(alpha: .14)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: IconTheme.merge(
                data: IconThemeData(color: color, size: 24),
                child: Center(
                  child: selected
                      ? destination.selectedIcon ?? destination.icon
                      : destination.icon,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              destination.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// بطاقة القسم: بيضاء مستديرة، أو زجاجية (تمويه + حافة فاتحة) عند تفعيل [SettingsStyle.glass].
class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(22);
    // Material (لا ColoredBox) حتى يظهر أثر الضغط في الصفوف وتعمل ListTile داخلها.
    final body = Material(color: SettingsStyle.card(context), child: child);
    if (!SettingsStyle.glass) {
      return ClipRRect(borderRadius: radius, child: body);
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .07),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: SettingsStyle.glassBorder(context)),
            ),
            child: body,
          ),
        ),
      ),
    );
  }
}

/// خلفية زجاجية: تدرّج ناعم مع بقع لونية كبيرة. تُوضع في `MaterialApp.builder` خلف كل الصفحات،
/// فتبدو البطاقات الشفافة فوقها كالزجاج.
class GlassBackdrop extends StatelessWidget {
  const GlassBackdrop({super.key, required this.child});

  final Widget child;

  /// لون أعلى الخلفية مائلاً قليلاً للون التطبيق (يُستعمل أيضاً لشريط الحالة وخلفية الصفحة في iPhone).
  static Color topColor(bool dark, Color primary) => Color.lerp(
        dark ? const Color(0xFF0A1122) : const Color(0xFFEFF3FB),
        primary,
        dark ? .05 : .035,
      )!;

  static String topHex(bool dark, Color primary) {
    final v = topColor(dark, primary).toARGB32() & 0xFFFFFF;
    return '#${v.toRadixString(16).padLeft(6, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final top = topColor(dark, primary);
    Widget blob(Color c, double size) => IgnorePointer(
          child: SizedBox(
            width: size,
            height: size,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [c, c.withValues(alpha: 0)]),
              ),
            ),
          ),
        );
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: dark
                  ? [top, Color.lerp(const Color(0xFF111B36), primary, .05)!, Color.lerp(const Color(0xFF0B1224), primary, .04)!]
                  : [top, Color.lerp(const Color(0xFFF4F6FC), primary, .02)!, Color.lerp(const Color(0xFFEBF0F9), primary, .03)!],
            ),
          ),
        ),
        PositionedDirectional(
          top: 40,
          end: -110,
          child: blob(primary.withValues(alpha: dark ? .40 : .13), 400),
        ),
        PositionedDirectional(
          top: 380,
          start: -190,
          child: blob(const Color(0xFF22D3EE).withValues(alpha: dark ? .20 : .10), 380),
        ),
        PositionedDirectional(
          bottom: -170,
          end: -60,
          child: blob(const Color(0xFF8B5CF6).withValues(alpha: dark ? .32 : .10), 440),
        ),
        child,
      ],
    );
  }
}

/// انتقال الصفحات للهوية الزجاجية: تلاشٍ مع انزلاق خفيف. الخلفية ثابتة خلف المتصفّح كله
/// (`MaterialApp.builder` → [GlassBackdrop])، والصفحات شفافة فوقها.
class GlassPageTransitionsBuilder extends PageTransitionsBuilder {
  const GlassPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, .025), end: Offset.zero).animate(curved),
        child: child,
      ),
    );
  }
}

/// يحوّل ثيم التطبيق للهوية الزجاجية: صفحات وشريط علوي شفافان، بطاقات وحقول شبه شفافة بحافة فاتحة.
/// يُستخدم مع `SettingsStyle.glass = true` ومع [GlassPageTransitionsBuilder] (يضيفه هذا الثيم).
ThemeData applyGlassTheme(ThemeData t) {
  final dark = t.brightness == Brightness.dark;
  final card = dark ? const Color(0x8C1E2740) : const Color(0xD9FFFFFF);
  final border = dark ? const Color(0x1FFFFFFF) : const Color(0xCCFFFFFF);
  final line = dark ? const Color(0x1FFFFFFF) : const Color(0x8CFFFFFF);
  final solid = dark ? const Color(0xF2182038) : const Color(0xF2FFFFFF);
  OutlineInputBorder field(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c, width: w),
      );
  return t.copyWith(
    scaffoldBackgroundColor: Colors.transparent,
    appBarTheme: t.appBarTheme.copyWith(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    cardTheme: t.cardTheme.copyWith(
      color: card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: border),
      ),
    ),
    dividerTheme: t.dividerTheme.copyWith(color: line, thickness: .7, space: 1),
    inputDecorationTheme: t.inputDecorationTheme.copyWith(
      filled: true,
      fillColor: card,
      border: field(border),
      enabledBorder: field(border),
      focusedBorder: field(t.colorScheme.primary, 1.6),
    ),
    dialogTheme: t.dialogTheme.copyWith(
      backgroundColor: solid,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
    ),
    bottomSheetTheme: t.bottomSheetTheme.copyWith(
      backgroundColor: solid,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: GlassPageTransitionsBuilder(),
        TargetPlatform.iOS: GlassPageTransitionsBuilder(),
        TargetPlatform.macOS: GlassPageTransitionsBuilder(),
        TargetPlatform.windows: GlassPageTransitionsBuilder(),
        TargetPlatform.linux: GlassPageTransitionsBuilder(),
        TargetPlatform.fuchsia: GlassPageTransitionsBuilder(),
      },
    ),
  );
}
