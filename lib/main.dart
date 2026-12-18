import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/theme/app_colors.dart';
import 'core/database/app_database.dart';
import 'core/widgets/app_svg_icon.dart';
import 'features/settings/data/settings_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // أول إطار يُرسم فورًا؛ فتح قاعدة البيانات والإعدادات يجريان بعده وبالتوازي.
  runApp(const _Bootstrap());
}

class _Bootstrap extends StatefulWidget {
  const _Bootstrap();

  @override
  State<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<_Bootstrap> {
  late final Future<(AppDatabase, SharedPreferences)> _ready = _init();

  Future<(AppDatabase, SharedPreferences)> _init() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    return (AppDatabase.open(), SharedPreferences.getInstance()).wait;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _ready,
      builder: (context, snap) {
        final data = snap.data;
        if (data == null) {
          return const ColoredBox(
            color: BrandColors.primaryDark,
            child: Center(child: MawaeediLogo(size: 110)),
          );
        }
        return ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(data.$1),
            sharedPreferencesProvider.overrideWithValue(data.$2),
          ],
          child: const MawaeediApp(),
        );
      },
    );
  }
}
