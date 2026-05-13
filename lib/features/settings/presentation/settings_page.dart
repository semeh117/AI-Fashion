import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/theme_provider.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/center_loader.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../models/user_preferences.dart';
import '../../advisor/providers/advisor_controller.dart';
import '../providers/preferences_controller.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final _formKey      = GlobalKey<FormState>();
  final _cityController = TextEditingController();

  bool _didLoadInitialValues = false;
  String _bodyType          = 'rectangle';
  String _languageCode      = 'en';
  String _styleGoal         = 'smart casual';
  String _preferredOccasion = 'daily';

  static const _languageOptions = [
    ('en', '🇬🇧  English'),
    ('fr', '🇫🇷  Français'),
    ('es', '🇪🇸  Español'),
    ('de', '🇩🇪  Deutsch'),
    ('ar', '🇹🇳  العربية'),
  ];
  static const _styleGoalValues = [
    'smart casual', 'streetwear', 'minimal',
    'classic', 'chic', 'sporty', 'business formal', 'boho', 'edgy',
  ];
  static const _occasionValues = [
    'daily', 'work', 'formal', 'party', 'date', 'travel', 'sport',
  ];

  @override
  void dispose() {
    _cityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prefsState = ref.watch(userPreferencesControllerProvider);
    final themeMode  = ref.watch(themeModeProvider);

    ref.listen(userPreferencesControllerProvider, (_, next) {
      next.whenOrNull(
        error: (error, _) =>
            showAppSnackBar(context, error.toString(), isError: true),
      );
    });

    final preferences = prefsState.valueOrNull;
    if (preferences != null && !_didLoadInitialValues) {
      _applyValues(preferences);
      _didLoadInitialValues = true;
    }

    if (prefsState.isLoading && !_didLoadInitialValues) {
      return const CenterLoader(message: 'Loading settings...');
    }

    if (prefsState.hasError && preferences == null) {
      return Center(
        child: EmptyStateCard(
          icon: Icons.settings_backup_restore,
          title: 'Settings error',
          subtitle: prefsState.error.toString(),
        ),
      );
    }

    final selectedBodyType = _bodyTypeOptions.firstWhere(
      (o) => o.key == _bodyType,
      orElse: () => _bodyTypeOptions.first,
    );

    return Align(
      alignment: Alignment.topCenter,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // ── Header ───────────────────────────────────────────────
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1F4756), Color(0xFF0E5E62)],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Settings',
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(color: Colors.white)),
                      const SizedBox(height: 6),
                      Text(
                        'Personalise the app to match your style and preferences.',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: const Color(0xFFE2F2F4)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ── Appearance ───────────────────────────────────────────
                _SectionTitle(icon: Icons.palette_outlined, label: 'Appearance'),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Theme',
                            style: Theme.of(context).textTheme.labelLarge),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _ThemeChip(
                              icon: Icons.light_mode_outlined,
                              label: 'Light',
                              selected: themeMode == ThemeMode.light,
                              onTap: () => ref
                                  .read(themeModeProvider.notifier)
                                  .setMode(ThemeMode.light),
                            ),
                            const SizedBox(width: 8),
                            _ThemeChip(
                              icon: Icons.brightness_auto_outlined,
                              label: 'System',
                              selected: themeMode == ThemeMode.system,
                              onTap: () => ref
                                  .read(themeModeProvider.notifier)
                                  .setMode(ThemeMode.system),
                            ),
                            const SizedBox(width: 8),
                            _ThemeChip(
                              icon: Icons.dark_mode_outlined,
                              label: 'Dark',
                              selected: themeMode == ThemeMode.dark,
                              onTap: () => ref
                                  .read(themeModeProvider.notifier)
                                  .setMode(ThemeMode.dark),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: _languageCode,
                          decoration: const InputDecoration(
                            labelText: 'Language',
                            prefixIcon: Icon(Icons.language_outlined),
                          ),
                          items: _languageOptions
                              .map((e) => DropdownMenuItem(
                                    value: e.$1,
                                    child: Text(e.$2),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() => _languageCode = v);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // ── Personal profile ─────────────────────────────────────
                _SectionTitle(icon: Icons.person_outline, label: 'Personal Profile'),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: _BodyTypeSelector(
                      selected: selectedBodyType,
                      onTap: _openBodyTypeDialog,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // ── Style preferences ─────────────────────────────────────
                _SectionTitle(icon: Icons.style_outlined, label: 'Style Preferences'),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        DropdownButtonFormField<String>(
                          value: _styleGoal,
                          decoration: const InputDecoration(
                            labelText: 'Style identity',
                            prefixIcon: Icon(Icons.auto_awesome_outlined),
                          ),
                          items: _styleGoalValues
                              .map((v) => DropdownMenuItem(
                                    value: v,
                                    child: Text(_pretty(v)),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() => _styleGoal = v);
                          },
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          value: _preferredOccasion,
                          decoration: const InputDecoration(
                            labelText: 'Main occasion',
                            prefixIcon: Icon(Icons.calendar_today_outlined),
                          ),
                          items: _occasionValues
                              .map((v) => DropdownMenuItem(
                                    value: v,
                                    child: Text(_pretty(v)),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() => _preferredOccasion = v);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // ── Location ──────────────────────────────────────────────
                _SectionTitle(icon: Icons.location_on_outlined, label: 'Location'),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppTextField(
                          controller: _cityController,
                          label: 'Fallback city (GPS unavailable)',
                          prefixIcon: Icons.location_city_outlined,
                          hint: 'Tunis, Paris, London...',
                          validator: (value) {
                            if ((value ?? '').trim().length < 2) {
                              return 'Enter a valid city';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.gps_fixed, size: 14, color: Colors.grey),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                'GPS location is used automatically. This city is only used when location access is denied.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // ── Save button ───────────────────────────────────────────
                PrimaryButton(
                  label: 'Save preferences',
                  icon: Icons.save_outlined,
                  isLoading: prefsState.isLoading,
                  onPressed: _save,
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  Future<void> _openBodyTypeDialog() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (_) => _BodyTypeDialog(currentKey: _bodyType),
    );
    if (!mounted || selected == null) return;
    setState(() => _bodyType = selected);
  }

  void _applyValues(UserPreferences preferences) {
    _cityController.text   = preferences.city;
    _styleGoal = _styleGoalValues.contains(preferences.styleGoal)
        ? preferences.styleGoal
        : _styleGoalValues.first;
    _preferredOccasion = _occasionValues.contains(preferences.preferredOccasion)
        ? preferences.preferredOccasion
        : _occasionValues.first;
    _bodyType = _bodyTypeOptions.any((o) => o.key == preferences.bodyType)
        ? preferences.bodyType
        : 'rectangle';
    _languageCode = _languageOptions.any((e) => e.$1 == preferences.languageCode)
        ? preferences.languageCode
        : 'en';
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final existing = ref.read(userPreferencesControllerProvider).valueOrNull;
    final prefs = UserPreferences(
      city: _cityController.text.trim(),
      styleGoal: _styleGoal,
      preferredOccasion: _preferredOccasion,
      bodyType: _bodyType,
      languageCode: _languageCode,
      geminiApiKey: existing?.geminiApiKey ?? '',
    );

    await ref.read(userPreferencesControllerProvider.notifier).save(prefs);
    ref.invalidate(advisorControllerProvider);

    if (!mounted) return;
    showAppSnackBar(context, 'Preferences saved!');
  }

  String _pretty(String value) => value
      .split(' ')
      .map((p) => p.isEmpty ? p : '${p[0].toUpperCase()}${p.substring(1)}')
      .join(' ');
}

// ── Section title widget ──────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 6),
        Text(label,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                )),
      ],
    );
  }
}

// ── Theme chip widget ─────────────────────────────────────────────────────────

class _ThemeChip extends StatelessWidget {
  const _ThemeChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? primary : Colors.grey.shade300,
              width: selected ? 2 : 1,
            ),
            color: selected ? primary.withOpacity(0.1) : Colors.transparent,
          ),
          child: Column(
            children: [
              Icon(icon, size: 22, color: selected ? primary : Colors.grey),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight:
                      selected ? FontWeight.bold : FontWeight.normal,
                  color: selected ? primary : Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Body type selector (unchanged) ────────────────────────────────────────────

class _BodyTypeSelector extends StatelessWidget {
  const _BodyTypeSelector({required this.selected, required this.onTap});
  final _BodyTypeOption selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Body type (tap to choose)',
          suffixIcon: Icon(Icons.keyboard_arrow_down),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 64,
              height: 92,
              child: _BodyTypeIllustration(option: selected),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(selected.title,
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(selected.subtitle,
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BodyTypeDialog extends StatelessWidget {
  const _BodyTypeDialog({required this.currentKey});
  final String currentKey;

  @override
  Widget build(BuildContext context) {
    final size   = MediaQuery.of(context).size;
    final width  = size.width * 0.92;
    final height = size.height * 0.72;

    return Dialog(
      child: SizedBox(
        width:  width  > 760 ? 760 : width,
        height: height > 560 ? 560 : height,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Select your body type',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(
                'Choose the silhouette closest to your shape.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              Expanded(
                child: LayoutBuilder(builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 620 ? 3 : 2;
                  return GridView.builder(
                    itemCount: _bodyTypeOptions.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 0.9,
                    ),
                    itemBuilder: (context, index) {
                      final option   = _bodyTypeOptions[index];
                      final selected = option.key == currentKey;
                      return InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => Navigator.of(context).pop(option.key),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: selected
                                  ? Theme.of(context).colorScheme.primary
                                  : const Color(0xFFD9E4E6),
                              width: selected ? 2 : 1,
                            ),
                            color: selected
                                ? const Color(0x140E5E62)
                                : Colors.transparent,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Center(
                                  child: SizedBox(
                                    width: 84,
                                    height: 116,
                                    child: _BodyTypeIllustration(option: option),
                                  ),
                                ),
                              ),
                              Text(option.title,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              Text(option.subtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style:
                                      Theme.of(context).textTheme.labelSmall),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                }),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BodyTypeIllustration extends StatelessWidget {
  const _BodyTypeIllustration({required this.option});
  final _BodyTypeOption option;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      const baseWidth  = 84.0;
      const baseHeight = 86.0;

      Widget segment(double factor, double height, Color color) {
        return SizedBox(
          height: height,
          child: Center(
            child: Container(
              width: baseWidth * factor,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: color,
              ),
            ),
          ),
        );
      }

      return Center(
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: baseWidth,
            height: baseHeight,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: baseWidth * 0.23,
                  height: baseWidth * 0.23,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF1A505B),
                  ),
                ),
                const SizedBox(height: 6),
                segment(option.shoulders, 20, const Color(0xFF2A7D75)),
                segment(option.waist,     18, const Color(0xFF1E6970)),
                segment(option.hips,      22, const Color(0xFF165762)),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class _BodyTypeOption {
  const _BodyTypeOption({
    required this.key, required this.title, required this.subtitle,
    required this.shoulders, required this.waist, required this.hips,
  });
  final String key, title, subtitle;
  final double shoulders, waist, hips;
}

const List<_BodyTypeOption> _bodyTypeOptions = [
  _BodyTypeOption(key: 'hourglass',          title: 'Hourglass',          subtitle: 'Balanced shoulders and hips, defined waist.', shoulders: 0.72, waist: 0.44, hips: 0.72),
  _BodyTypeOption(key: 'pear',               title: 'Pear',               subtitle: 'Narrower shoulders, wider hips.',             shoulders: 0.58, waist: 0.44, hips: 0.80),
  _BodyTypeOption(key: 'apple',              title: 'Apple',              subtitle: 'Broader upper body with softer waistline.',   shoulders: 0.74, waist: 0.66, hips: 0.62),
  _BodyTypeOption(key: 'rectangle',          title: 'Rectangle',          subtitle: 'Similar shoulder, waist and hip width.',      shoulders: 0.68, waist: 0.62, hips: 0.68),
  _BodyTypeOption(key: 'athletic',           title: 'Athletic',           subtitle: 'Strong shoulders and straight silhouette.',   shoulders: 0.76, waist: 0.60, hips: 0.66),
  _BodyTypeOption(key: 'oval',               title: 'Oval',               subtitle: 'Rounder center with gentle shoulder/hips.',   shoulders: 0.64, waist: 0.72, hips: 0.64),
  _BodyTypeOption(key: 'trapezoid',          title: 'Trapezoid',          subtitle: 'Slightly broader top, tapered lower body.',   shoulders: 0.78, waist: 0.60, hips: 0.62),
  _BodyTypeOption(key: 'inverted_triangle',  title: 'Inverted Triangle',  subtitle: 'Broad shoulders with narrower hips.',         shoulders: 0.84, waist: 0.54, hips: 0.54),
  _BodyTypeOption(key: 'petite',             title: 'Petite',             subtitle: 'Smaller frame proportions overall.',          shoulders: 0.62, waist: 0.50, hips: 0.62),
];