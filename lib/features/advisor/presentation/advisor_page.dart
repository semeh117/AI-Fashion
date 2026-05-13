import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/empty_state.dart';
import '../../settings/providers/preferences_controller.dart';
import '../../wardrobe/providers/wardrobe_controller.dart';
import '../providers/advisor_controller.dart';
import '../providers/outfit_favorites_controller.dart';
import 'widgets/outfit_card.dart';
import 'widgets/weather_card.dart';

class AdvisorPage extends ConsumerWidget {
  const AdvisorPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(advisorControllerProvider);
    final wardrobe = ref.watch(wardrobeControllerProvider).valueOrNull ?? [];
    final prefs = ref.watch(userPreferencesControllerProvider).valueOrNull;
    final favorites = ref.watch(outfitFavoritesControllerProvider).valueOrNull ?? [];

    ref.listen(advisorControllerProvider, (previous, next) {
      final error = next.error;
      if (error != null && error != previous?.error) {
        showAppSnackBar(context, error, isError: true);
        ref.read(advisorControllerProvider.notifier).clearError();
      }
    });

    final itemNames = {for (final item in wardrobe) item.id: item.name};
    final hasApiKey = (prefs?.geminiApiKey.trim().isNotEmpty ?? false);
    final favoriteIds = favorites.map((item) => item.id).toSet();
    final outputLanguage = prefs?.languageCode ?? 'en';

    return ListView(
      padding: const EdgeInsets.all(16),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 940),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _AdvisorHero(
                  isLoading: state.isLoading,
                  hasApiKey: hasApiKey,
                  generatedAt: state.generatedAt,
                  summary: state.summary,
                  usedFallback: state.usedFallback,
                  source: state.source,
                  languageCode: outputLanguage,
                  onGenerate: () => ref
                      .read(advisorControllerProvider.notifier)
                      .generateDailyOutfits(),
                ),
                const SizedBox(height: 12),
                if (state.weather != null) ...[
                  WeatherCard(weather: state.weather!),
                  const SizedBox(height: 12),
                ],
                if (state.isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 44),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (state.suggestions.isEmpty)
                  const EmptyStateCard(
                    icon: Icons.auto_awesome_outlined,
                    title: 'No recommendations yet',
                    subtitle:
                        'Add wardrobe items, complete settings, then run the advisor.',
                  )
                else
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 320),
                    child: Column(
                      key: ValueKey(state.suggestions.length),
                      children: [
                        for (final suggestion in state.suggestions) ...[
                          OutfitSuggestionCard(
                            suggestion: suggestion,
                            itemNames: itemNames,
                            languageCode: outputLanguage,
                            isFavorite: favoriteIds.contains(suggestion.id),
                            onToggleFavorite: () async {
                              try {
                                final wasFavorite =
                                    favoriteIds.contains(suggestion.id);
                                await ref
                                    .read(outfitFavoritesControllerProvider.notifier)
                                    .toggle(suggestion);
                                if (!context.mounted) {
                                  return;
                                }
                                showAppSnackBar(
                                  context,
                                  wasFavorite
                                      ? 'Removed from favorites.'
                                      : 'Added to favorites.',
                                );
                              } catch (error) {
                                if (!context.mounted) {
                                  return;
                                }
                                showAppSnackBar(
                                  context,
                                  error.toString(),
                                  isError: true,
                                );
                              }
                            },
                          ),
                          const SizedBox(height: 12),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AdvisorHero extends StatelessWidget {
  const _AdvisorHero({
    required this.isLoading,
    required this.hasApiKey,
    required this.generatedAt,
    required this.summary,
    required this.usedFallback,
    required this.source,
    required this.languageCode,
    required this.onGenerate,
  });

  final bool isLoading;
  final bool hasApiKey;
  final DateTime? generatedAt;
  final String? summary;
  final bool usedFallback;
  final String? source;
  final String languageCode;
  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF102E3A), Color(0xFF15485A), Color(0xFF0F5C60)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x330C2430),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _label('hero_title'),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            hasApiKey
                ? _label('hero_with_api')
                : _label('hero_without_api'),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFFE1F0F4),
                ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: 230,
            child: FilledButton.icon(
              onPressed: isLoading ? null : onGenerate,
              icon: isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome),
              label: Text(_label('generate')),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF0F5C60),
              ),
            ),
          ),
          if (generatedAt != null) ...[
            const SizedBox(height: 10),
            Text(
              '${_label('last_run')}: ${DateFormat('dd/MM HH:mm').format(generatedAt!)}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color(0xFFD5EBEE),
                  ),
            ),
          ],
          if (summary != null) ...[
            const SizedBox(height: 6),
            Text(
              summary!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFFE8F4F6),
                  ),
            ),
          ],
          if (usedFallback) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: const Color(0x26FFFFFF),
              ),
              child: Text(
                '${_label('fallback')}: ${source ?? 'local'}',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Colors.white,
                    ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _label(String key) {
    const labels = {
      'en': {
        'hero_title': 'Daily Outfit Engine',
        'hero_with_api':
            'Vision AI + weather intelligence are active for personalized styling.',
        'hero_without_api':
            'Add your Gemini API key in Settings to unlock full AI recommendations.',
        'generate': 'Generate today look',
        'last_run': 'Last run',
        'fallback': 'Fallback mode',
      },
      'fr': {
        'hero_title': 'Moteur d outfit quotidien',
        'hero_with_api':
            'Vision IA et meteo intelligente actives pour des looks personnalises.',
        'hero_without_api':
            'Ajoute ta cle Gemini API dans Settings pour des recommandations IA completes.',
        'generate': 'Generer le look du jour',
        'last_run': 'Derniere generation',
        'fallback': 'Mode fallback',
      },
      'de': {
        'hero_title': 'Taeglicher Outfit Motor',
        'hero_with_api':
            'Vision KI und Wetterdaten sind aktiv fuer personalisierte Looks.',
        'hero_without_api':
            'Fuege deinen Gemini API Key in den Einstellungen fuer volle KI Empfehlungen hinzu.',
        'generate': 'Heutigen Look generieren',
        'last_run': 'Letzter Lauf',
        'fallback': 'Fallback Modus',
      },
      'es': {
        'hero_title': 'Motor de outfit diario',
        'hero_with_api':
            'Vision IA y clima inteligente activos para estilos personalizados.',
        'hero_without_api':
            'Agrega tu clave Gemini API en Settings para recomendaciones IA completas.',
        'generate': 'Generar look de hoy',
        'last_run': 'Ultima ejecucion',
        'fallback': 'Modo fallback',
      },
    };

    final normalized =
        labels.containsKey(languageCode.toLowerCase()) ? languageCode.toLowerCase() : 'en';
    return labels[normalized]?[key] ?? labels['en']![key]!;
  }
}
