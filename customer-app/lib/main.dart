import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/session/session.dart';
import 'core/theme/app_theme.dart';
import 'router/app_router.dart';

const _darkIcons = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light, // iOS
  systemNavigationBarColor: Colors.white,
  systemNavigationBarIconBrightness: Brightness.dark,
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(_darkIcons);
  final prefs = await SharedPreferences.getInstance();
  runApp(ProviderScope(overrides: [sharedPrefsProvider.overrideWithValue(prefs)], child: const FixPapaApp()));
}

class FixPapaApp extends ConsumerStatefulWidget {
  const FixPapaApp({super.key});
  @override
  ConsumerState<FixPapaApp> createState() => _FixPapaAppState();
}

class _FixPapaAppState extends ConsumerState<FixPapaApp> {
  @override
  void initState() {
    super.initState();
    // App.js initializeApp + Header.refreshUserData on launch.
    Future.microtask(() => ref.read(sessionProvider.notifier).refresh());
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'FixPapa',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        routerConfig: ref.watch(routerProvider),
        // RN disabled font scaling (`allowFontScaling = false`); keep layouts stable but allow a little.
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15)),
          // Dark clock / battery icons unless the screen sets its own (orange headers use white ones).
          child: AnnotatedRegion<SystemUiOverlayStyle>(value: _darkIcons, child: child!),
        ),
      );
}
