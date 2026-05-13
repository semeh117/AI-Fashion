import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_constants.dart';
import 'core/providers/theme_provider.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/root_gate.dart';

class FashionAdvisorApp extends ConsumerWidget {  // 👈 StatelessWidget → ConsumerWidget
  const FashionAdvisorApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {  // 👈 add WidgetRef ref
    final themeMode = ref.watch(themeModeProvider);    // 👈 watch theme

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.darkTheme(),   // 👈 add this
      themeMode: themeMode,              // 👈 add this
      home: const RootGate(),
    );
  }
}