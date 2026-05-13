import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/aura_background.dart';
import '../../../core/widgets/primary_button.dart';
import '../providers/auth_controller.dart';

class AuthPage extends ConsumerStatefulWidget {
  const AuthPage({super.key});

  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage> {
  final _loginFormKey = GlobalKey<FormState>();
  final _registerFormKey = GlobalKey<FormState>();

  final _loginEmailController = TextEditingController();
  final _loginPasswordController = TextEditingController();

  final _registerEmailController = TextEditingController();
  final _registerNameController = TextEditingController();
  final _registerPasswordController = TextEditingController();

  @override
  void dispose() {
    _loginEmailController.dispose();
    _loginPasswordController.dispose();
    _registerEmailController.dispose();
    _registerNameController.dispose();
    _registerPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    final isLoading = authState.isLoading;
    final authError = authState.hasError ? _normalizeAuthError(authState.error) : null;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: AuraBackground(
          padding: const EdgeInsets.all(18),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 960;

              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1160),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isWide)
                        const Expanded(
                          child: Padding(padding: EdgeInsets.only(right: 18), child: _PremiumBrandPanel()),
                        ),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, panelConstraints) {
                            final isKeyboardVisible =
                                MediaQuery.viewInsetsOf(context).bottom > 0;
                            final showMobileHero = !isWide && !isKeyboardVisible;
                            final baseOffset = isWide ? 210.0 : (showMobileHero ? 260.0 : 190.0);
                            final tabViewHeight = panelConstraints.maxHeight.isFinite
                                ? (panelConstraints.maxHeight - baseOffset).clamp(170.0, 360.0)
                                : 360.0;

                            return SingleChildScrollView(
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight:
                                      isKeyboardVisible ? 0 : panelConstraints.maxHeight,
                                ),
                                child: Align(
                                  alignment:
                                      isKeyboardVisible ? Alignment.topCenter : Alignment.center,
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 470),
                                    child: Container(
                                      padding: const EdgeInsets.all(24),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(30),
                                        color: Colors.white.withOpacity(0.92),
                                        border: Border.all(color: const Color(0xFFDDE9EA)),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Color(0x1A0D1D22),
                                            blurRadius: 28,
                                            offset: Offset(0, 12),
                                          ),
                                        ],
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (showMobileHero) ...[
                                            const _MobileTopHero(),
                                            const SizedBox(height: 14),
                                          ],
                                          Text(
                                            'AI Fashion Advisor',
                                            style: Theme.of(context).textTheme.headlineMedium,
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            'Upload your wardrobe and get daily looks by weather + style.',
                                            textAlign: TextAlign.center,
                                            style: Theme.of(context).textTheme.bodyMedium,
                                          ),
                                          const SizedBox(height: 22),
                                          Container(
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(14),
                                              color: const Color(0xFFF1F6F7),
                                            ),
                                            child: const TabBar(
                                              indicatorSize: TabBarIndicatorSize.tab,
                                              dividerColor: Colors.transparent,
                                              tabs: [
                                                Tab(text: 'Sign in'),
                                                Tab(text: 'Create account'),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          SizedBox(
                                            height: tabViewHeight,
                                            child: TabBarView(
                                              children: [
                                                  _LoginForm(
                                                    formKey: _loginFormKey,
                                                    emailController: _loginEmailController,
                                                    passwordController:
                                                        _loginPasswordController,
                                                    onSubmit: _submitLogin,
                                                    isLoading: isLoading,
                                                    authError: authError,
                                                  ),
                                                  _RegisterForm(
                                                    formKey: _registerFormKey,
                                                    emailController:
                                                        _registerEmailController,
                                                  nameController:
                                                      _registerNameController,
                                                  passwordController:
                                                        _registerPasswordController,
                                                    onSubmit: _submitRegister,
                                                    isLoading: isLoading,
                                                    authError: authError,
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _submitLogin() async {
    if (!(_loginFormKey.currentState?.validate() ?? false)) {
      return;
    }

    await ref
        .read(authControllerProvider.notifier)
        .signIn(email: _loginEmailController.text, password: _loginPasswordController.text);
  }

  Future<void> _submitRegister() async {
    if (!(_registerFormKey.currentState?.validate() ?? false)) {
      return;
    }

    await ref
        .read(authControllerProvider.notifier)
        .signUp(
          email: _registerEmailController.text,
          displayName: _registerNameController.text,
          password: _registerPasswordController.text,
        );
  }
}

class _PremiumBrandPanel extends StatelessWidget {
  const _PremiumBrandPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(34),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0E5E62), Color(0xFF1E7A74), Color(0xFF0F4C53)],
        ),
        boxShadow: const [BoxShadow(color: Color(0x260B2427), blurRadius: 28, offset: Offset(0, 16))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(),
          const _Badge(text: 'Premium styling engine'),
          const SizedBox(height: 14),
          Text(
            'Build outfits with confidence.',
            style: Theme.of(context).textTheme.displayMedium?.copyWith(color: Colors.white, height: 1.1),
          ),
          const SizedBox(height: 14),
          Text(
            'Snap your wardrobe, tune your fashion identity, and get weather-aware outfit suggestions every day.',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(color: const Color(0xFFE2F2F3), height: 1.45),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: const [
              _StatPill(label: 'Vision AI', value: 'Photo aware'),
              _StatPill(label: 'Weather', value: 'Live forecast'),
              _StatPill(label: 'Mode', value: 'Daily premium'),
            ],
          ),
          const Spacer(),
        ],
      ),
    );
  }
}

class _MobileTopHero extends StatelessWidget {
  const _MobileTopHero();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(colors: [Color(0xFF0E5E62), Color(0xFF2A8A7B)]),
      ),
      child: Row(
        children: [
          const Icon(Icons.auto_awesome, color: Colors.white),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Your personal AI stylist starts here',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.14), borderRadius: BorderRadius.circular(999)),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 158,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: const Color(0xFFD3E9EA))),
          const SizedBox(height: 3),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _LoginForm extends StatelessWidget {
  const _LoginForm({
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.onSubmit,
    required this.isLoading,
    required this.authError,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final VoidCallback onSubmit;
  final bool isLoading;
  final String? authError;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: ListView(
        padding: EdgeInsets.zero,
        primary: false,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          AppTextField(
            controller: emailController,
            label: 'Email',
            prefixIcon: Icons.mail_outline,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            validator: _emailValidator,
          ),
          const SizedBox(height: 12),
          AppTextField(
            controller: passwordController,
            label: 'Password',
            prefixIcon: Icons.lock_outline,
            obscureText: true,
            validator: _passwordValidator,
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: PrimaryButton(
              label: 'Enter dashboard',
              icon: Icons.login,
              isLoading: isLoading,
              onPressed: onSubmit,
            ),
          ),
          if (authError != null && authError!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              authError!,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
    );
  }
}

class _RegisterForm extends StatelessWidget {
  const _RegisterForm({
    required this.formKey,
    required this.emailController,
    required this.nameController,
    required this.passwordController,
    required this.onSubmit,
    required this.isLoading,
    required this.authError,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController nameController;
  final TextEditingController passwordController;
  final VoidCallback onSubmit;
  final bool isLoading;
  final String? authError;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: ListView(
        padding: EdgeInsets.zero,
        primary: false,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          AppTextField(
            controller: nameController,
            label: 'Display name',
            prefixIcon: Icons.person_outline,
            validator: (value) {
              if (value == null || value.trim().length < 2) {
                return 'Enter a valid name';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          AppTextField(
            controller: emailController,
            label: 'Email',
            prefixIcon: Icons.mail_outline,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            validator: _emailValidator,
          ),
          const SizedBox(height: 12),
          AppTextField(
            controller: passwordController,
            label: 'Password',
            prefixIcon: Icons.lock_outline,
            obscureText: true,
            validator: _passwordValidator,
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: PrimaryButton(
              label: 'Create account',
              icon: Icons.person_add_alt_1,
              isLoading: isLoading,
              onPressed: onSubmit,
            ),
          ),
          if (authError != null && authError!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              authError!,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
    );
  }
}

String? _emailValidator(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty || !v.contains('@')) {
    return 'Invalid email';
  }
  return null;
}

String? _passwordValidator(String? value) {
  final v = value?.trim() ?? '';
  if (v.length < 6) {
    return 'Minimum 6 characters';
  }
  return null;
}

String? _normalizeAuthError(Object? error) {
  if (error == null) {
    return null;
  }

  final raw = error.toString().trim();
  if (raw.isEmpty) {
    return null;
  }

  return raw.replaceFirst('Exception: ', '');
}
