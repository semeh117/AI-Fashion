import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../models/outfit_suggestion.dart';
import '../../settings/providers/preferences_controller.dart';
import '../../wardrobe/providers/wardrobe_controller.dart';
import '../providers/outfit_favorites_controller.dart';
import '../providers/outfit_history_controller.dart';
import 'widgets/outfit_card.dart';

class OutfitHistoryPage extends ConsumerWidget {
  const OutfitHistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyState = ref.watch(outfitHistoryControllerProvider);
    final favorites = ref.watch(outfitFavoritesControllerProvider).valueOrNull ?? [];
    final favoriteIds = favorites.map((item) => item.id).toSet();
    final wardrobe = ref.watch(wardrobeControllerProvider).valueOrNull ?? [];
    final prefs = ref.watch(userPreferencesControllerProvider).valueOrNull;
    final itemNames = {for (final item in wardrobe) item.id: item.name};
    final outputLanguage = prefs?.languageCode ?? 'en';

    return historyState.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: EmptyStateCard(icon: Icons.error_outline, title: 'History unavailable', subtitle: error.toString()),
        ),
      ),
      data: (history) {
        if (history.isEmpty) {
          return Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 460),
                child: EmptyStateCard(
                  icon: Icons.history,
                  title: 'No generated outfits yet',
                  subtitle: 'Generate outfits in the Advisor tab and your history will appear here.',
                ),
              ),
            ),
          );
        }

        final averageAccuracy =
            history.map((item) => item.confidence).fold<double>(0, (sum, value) => sum + value) / history.length;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 940),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _HistoryHero(totalLooks: history.length, avgAccuracy: averageAccuracy),
                    const SizedBox(height: 12),
                    for (final suggestion in history) ...[
                      OutfitSuggestionCard(
                        suggestion: suggestion,
                        itemNames: itemNames,
                        languageCode: outputLanguage,
                        showGeneratedAt: true,
                        isFavorite: favoriteIds.contains(suggestion.id),
                        onToggleFavorite: () =>
                            _toggleFavorite(context, ref, suggestion, favoriteIds.contains(suggestion.id)),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _toggleFavorite(
    BuildContext context,
    WidgetRef ref,
    OutfitSuggestion suggestion,
    bool isFavorite,
  ) async {
    try {
      await ref.read(outfitFavoritesControllerProvider.notifier).toggle(suggestion);
      if (!context.mounted) {
        return;
      }
      showAppSnackBar(context, isFavorite ? 'Removed from favorites.' : 'Added to favorites.');
    } catch (error) {
      if (!context.mounted) {
        return;
      }
      showAppSnackBar(context, error.toString(), isError: true);
    }
  }
}

class _HistoryHero extends StatelessWidget {
  const _HistoryHero({required this.totalLooks, required this.avgAccuracy});

  final int totalLooks;
  final double avgAccuracy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(colors: [Color(0xFF173A48), Color(0xFF0F5C60)]),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Outfit history',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
          _MetricPill(label: 'Looks', value: '$totalLooks'),
          const SizedBox(width: 8),
          _MetricPill(label: 'Accuracy', value: '${(avgAccuracy * 100).round()}%'),
        ],
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.14), borderRadius: BorderRadius.circular(14)),
      child: Column(
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
          ),
          Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: const Color(0xFFE1F0F4))),
        ],
      ),
    );
  }
}
