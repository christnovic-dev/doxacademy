import 'package:doxacademy/core/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://weiirsylcmwbvhgewdtt.supabase.co',
    anonKey: 'sb_publishable_1B4RtZzif9rTTzq_pPX0rg_WVR69Tm8', // la clé "anon", jamais la service_role
  );
  runApp(const ProviderScope(child: DoxApp()));
}

class DoxApp extends StatelessWidget {
  const DoxApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'doxAcademy',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      routerConfig: appRouter,
    );
  }
}
