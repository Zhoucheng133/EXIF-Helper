import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';
import 'i18n/strings.dart';
import 'services/photo_files.dart';
import 'studio/design.dart';
import 'studio/workspace.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (desktop) {
    await windowManager.ensureInitialized();
    const options = WindowOptions(
      size: Size(1200, 820),
      minimumSize: Size(840, 600),
      center: true,
      title: 'EXIF Helper',
      titleBarStyle: TitleBarStyle.hidden,
      windowButtonVisibility: true,
    );
    windowManager.waitUntilReadyToShow(options, () async {
      await windowManager.show();
      await windowManager.focus();
    });
  }
  runApp(MainApp(preferences: await SharedPreferences.getInstance()));
}

class MainApp extends StatefulWidget {
  const MainApp({super.key, this.preferences});
  final SharedPreferences? preferences;
  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  late int language =
      (widget.preferences?.getInt('langIndex') ??
              systemLanguage(PlatformDispatcher.instance.locale))
          .clamp(0, languages.length - 1);
  late int mode = (widget.preferences?.getInt('themeMode') ?? 0).clamp(0, 2);

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'EXIF Helper',
    debugShowCheckedModeBanner: false,
    locale: languages[language].$1,
    supportedLocales: languages.map((item) => item.$1),
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: studioTheme(Brightness.light),
    darkTheme: studioTheme(Brightness.dark),
    themeMode: ThemeMode.values[mode],
    home: Workspace(
      desktop: desktop,
      language: language,
      themeMode: mode,
      onSettings: (lang, theme) {
        setState(() {
          language = lang;
          mode = theme;
        });
        widget.preferences?.setInt('langIndex', lang);
        widget.preferences?.setInt('themeMode', theme);
      },
    ),
  );
}
