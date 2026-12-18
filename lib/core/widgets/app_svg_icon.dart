import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// مسارات أيقونات SVG الخطّية الموحّدة بين تطبيقاتي (assets/icons، شبكة 64×64، بأسلوب «مؤذن ليبيا»).
/// المصدر: D:\icon_kit — أعد التوليد بـ `python D:/icon_kit/sync_icons.py` ولا تعدّل الملفات يدويًا.
abstract final class AppSvgIcons {
  static const _base = 'assets/icons';

  /// يوجد مجلد assets/icons/dark بنسخة أفتح للوضع الداكن.
  static const hasDark = false;

  static const add = '$_base/add.svg';
  static const adhkar = '$_base/adhkar.svg';
  static const alarm = '$_base/alarm.svg';
  static const alarmOff = '$_base/alarm_off.svg';
  static const apps = '$_base/apps.svg';
  static const audio = '$_base/audio.svg';
  static const backup = '$_base/backup.svg';
  static const badge = '$_base/badge.svg';
  static const bell = '$_base/bell.svg';
  static const bellActive = '$_base/bell_active.svg';
  static const bellOff = '$_base/bell_off.svg';
  static const booking = '$_base/booking.svg';
  static const bookmark = '$_base/bookmark.svg';
  static const brush = '$_base/brush.svg';
  static const calendar = '$_base/calendar.svg';
  static const calendarBusy = '$_base/calendar_busy.svg';
  static const chat = '$_base/chat.svg';
  static const check = '$_base/check.svg';
  static const clients = '$_base/clients.svg';
  static const clock = '$_base/clock.svg';
  static const close = '$_base/close.svg';
  static const cloud = '$_base/cloud.svg';
  static const cloudOff = '$_base/cloud_off.svg';
  static const collections = '$_base/collections.svg';
  static const compass = '$_base/compass.svg';
  static const copy = '$_base/copy.svg';
  static const dashboard = '$_base/dashboard.svg';
  static const delete = '$_base/delete.svg';
  static const devices = '$_base/devices.svg';
  static const doc = '$_base/doc.svg';
  static const download = '$_base/download.svg';
  static const edit = '$_base/edit.svg';
  static const emergency = '$_base/emergency.svg';
  static const export = '$_base/export.svg';
  static const eye = '$_base/eye.svg';
  static const eyeOff = '$_base/eye_off.svg';
  static const filter = '$_base/filter.svg';
  static const fingerprint = '$_base/fingerprint.svg';
  static const flag = '$_base/flag.svg';
  static const globe = '$_base/globe.svg';
  static const heart = '$_base/heart.svg';
  static const help = '$_base/help.svg';
  static const history = '$_base/history.svg';
  static const home = '$_base/home.svg';
  static const inbox = '$_base/inbox.svg';
  static const info = '$_base/info.svg';
  static const kaaba = '$_base/kaaba.svg';
  static const key = '$_base/key.svg';
  static const layers = '$_base/layers.svg';
  static const location = '$_base/location.svg';
  static const lock = '$_base/lock.svg';
  static const logout = '$_base/logout.svg';
  static const map = '$_base/map.svg';
  static const more = '$_base/more.svg';
  static const mosque = '$_base/mosque.svg';
  static const navigation = '$_base/navigation.svg';
  static const personAdd = '$_base/person_add.svg';
  static const phone = '$_base/phone.svg';
  static const play = '$_base/play.svg';
  static const profile = '$_base/profile.svg';
  static const pulse = '$_base/pulse.svg';
  static const quran = '$_base/quran.svg';
  static const refresh = '$_base/refresh.svg';
  static const reports = '$_base/reports.svg';
  static const search = '$_base/search.svg';
  static const services = '$_base/services.svg';
  static const settings = '$_base/settings.svg';
  static const share = '$_base/share.svg';
  static const shield = '$_base/shield.svg';
  static const sms = '$_base/sms.svg';
  static const sparkles = '$_base/sparkles.svg';
  static const star = '$_base/star.svg';
  static const sun = '$_base/sun.svg';
  static const textSize = '$_base/text_size.svg';
  static const theme = '$_base/theme.svg';
  static const timer = '$_base/timer.svg';
  static const tune = '$_base/tune.svg';
  static const userLock = '$_base/user_lock.svg';
  static const wallet = '$_base/wallet.svg';
  static const warning = '$_base/warning.svg';
  static const widgets = '$_base/widgets.svg';
  static const wind = '$_base/wind.svg';

  static const all = [add, adhkar, alarm, alarmOff, apps, audio, backup, badge, bell, bellActive, bellOff, booking, bookmark, brush, calendar, calendarBusy, chat, check, clients, clock, close, cloud, cloudOff, collections, compass, copy, dashboard, delete, devices, doc, download, edit, emergency, export, eye, eyeOff, filter, fingerprint, flag, globe, heart, help, history, home, inbox, info, kaaba, key, layers, location, lock, logout, map, more, mosque, navigation, personAdd, phone, play, profile, pulse, quran, refresh, reports, search, services, settings, share, shield, sms, sparkles, star, sun, textSize, theme, timer, tune, userLock, wallet, warning, widgets, wind];
}

/// أيقونة SVG خطّية. بلا [color] تظهر بلون هوية التطبيق (وبنسخة الوضع الداكن إن وُجدت)،
/// و[color] يلوّنها بلون واحد (مثل أيقونة غير محدّدة في شريط التنقل)، و[muted] رمادي باهت.
class AppSvgIcon extends StatelessWidget {
  const AppSvgIcon(
    this.asset, {
    super.key,
    this.size = 24,
    this.muted = false,
    this.color,
    this.themed = false,
    this.semanticLabel,
  });

  /// يرث لون [IconTheme] مثل `Icon` العادي (أزرار، شريط التنقل، ListTile)، فيتغير مع الحالة والثيم.
  const AppSvgIcon.themed(this.asset, {super.key, this.size = 24, this.color, this.semanticLabel})
    : muted = false,
      themed = true;

  final String asset;
  final double size;
  final bool muted;
  final Color? color;
  final bool themed;
  final String? semanticLabel;

  static const _grayscale = ColorFilter.matrix([
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0, 0, 0, 0.55, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    var path = asset;
    final tint = color ?? (themed ? IconTheme.of(context).color : null);
    if (AppSvgIcons.hasDark &&
        tint == null &&
        !muted &&
        Theme.of(context).brightness == Brightness.dark) {
      path = asset.replaceFirst('assets/icons/', 'assets/icons/dark/');
    }
    final icon = SvgPicture.asset(
      path,
      width: size,
      height: size,
      colorFilter: tint == null ? null : ColorFilter.mode(tint, BlendMode.srcIn),
      semanticsLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
    return muted ? ColorFiltered(colorFilter: _grayscale, child: icon) : icon;
  }
}

/// ألوان شارات الأيقونات الدائرية (قوائم الإعدادات بأسلوب «مؤذن ليبيا»).
abstract final class AppBadgeColors {
  static const green = Color(0xFF34C759);
  static const blue = Color(0xFF3B82F6);
  static const purple = Color(0xFFAF52DE);
  static const indigo = Color(0xFF5856D6);
  static const orange = Color(0xFFFF9F0A);
  static const red = Color(0xFFFF453A);
  static const grey = Color(0xFF8E8E93);
  static const all = [green, blue, purple, indigo, orange, red, grey];

  static const _byIcon = {
    'location': green, 'navigation': green, 'map': green, 'share': green, 'export': green, 'phone': green, 'sms': green, 'kaaba': green, 'mosque': green, 'compass': green,
    'clock': blue, 'timer': blue, 'alarm': blue, 'widgets': blue, 'dashboard': blue, 'profile': blue, 'clients': blue, 'person_add': blue, 'audio': blue, 'download': blue, 'backup': blue,
    'calendar': purple, 'booking': purple, 'calendar_busy': purple, 'sparkles': purple, 'adhkar': purple, 'quran': purple, 'bookmark': purple, 'apps': purple,
    'help': indigo, 'info': indigo, 'lock': indigo, 'fingerprint': indigo, 'shield': indigo, 'user_lock': indigo, 'history': indigo,
    'theme': orange, 'brush': orange, 'star': orange, 'sun': orange, 'text_size': orange, 'collections': orange, 'reports': orange, 'services': orange,
    'devices': blue, 'key': indigo, 'chat': green, 'wallet': green,
    'flag': orange, 'edit': orange, 'check': green, 'refresh': green, 'play': green, 'wind': green,
    'home': blue, 'search': blue, 'filter': blue, 'globe': blue, 'copy': blue, 'inbox': blue, 'cloud': blue, 'cloud_off': blue,
    'layers': purple, 'doc': indigo, 'badge': indigo, 'eye': indigo, 'eye_off': indigo, 'pulse': red,
    'bell': red, 'bell_active': red, 'bell_off': red, 'alarm_off': red, 'heart': red, 'emergency': red, 'logout': red, 'delete': red, 'warning': red,
  };

  /// لون الشارة الافتراضي حسب الأيقونة (نفس اللون لنفس المعنى في كل التطبيقات)، والرمادي لغير المعروف.
  static Color of(String asset) =>
      _byIcon[asset.split('/').last.replaceAll('.svg', '')] ?? grey;
}

/// شارة أيقونة: دائرة ملوّنة وفوقها الرمز أبيض، كما في قوائم إعدادات مؤذن ليبيا.
class AppIconBadge extends StatelessWidget {
  const AppIconBadge(this.asset, {super.key, this.color, this.size = 36, this.circle = true});

  final String asset;
  final Color? color;
  final double size;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final bg = color ?? AppBadgeColors.of(asset);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(size * .28),
      ),
      alignment: Alignment.center,
      child: AppSvgIcon(asset, size: size * .58, color: Colors.white),
    );
  }
}

/// شعار التطبيق (أيقونة مواعيدي).
class MawaeediLogo extends StatelessWidget {
  const MawaeediLogo({super.key, this.size = 120});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset('assets/brand/app_icon.svg', width: size, height: size, semanticsLabel: 'مواعيدي');
  }
}
