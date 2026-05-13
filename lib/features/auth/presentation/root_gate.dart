import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/center_loader.dart';
import '../../home/presentation/home_shell.dart';
import '../providers/auth_controller.dart';
import 'auth_page.dart';

class RootGate extends ConsumerWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);

    return authState.when(
      data: (user) {
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: user == null ? const AuthPage() : const HomeShell(),
        );
      },
      loading: () => const Scaffold(
        body: CenterLoader(message: 'Chargement du profil...'),
      ),
      error: (error, _) => const AuthPage(),
    );
  }
}

