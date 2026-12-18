import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/router.dart';
import 'core/theme.dart';
import 'core/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://weiirsylcmwbvhgewdtt.supabase.co',
    anonKey: 'sb_publishable_1B4RtZzif9rTTzq_pPX0rg_WVR69Tm8',
  );
  await loadThemeMode();
  runApp(const ProviderScope(child: DoxApp()));
}

class DoxApp extends ConsumerWidget {
  const DoxApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'doxAcademy',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: appRouter,
    );
  }
}
