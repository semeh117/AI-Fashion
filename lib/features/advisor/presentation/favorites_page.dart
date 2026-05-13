import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../models/outfit_suggestion.dart';
import '../../settings/providers/preferences_controller.dart';
import '../../wardrobe/providers/wardrobe_controller.dart';
import '../providers/outfit_favorites_controller.dart';
import 'widgets/outfit_card.dart';

class FavoritesPage extends ConsumerWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoritesState = ref.watch(outfitFavoritesControllerProvider);
    final wardrobe = ref.watch(wardrobeControllerProvider).valueOrNull ?? [];
    final prefs = ref.watch(userPreferencesControllerProvider).valueOrNull;
    final itemNames = {for (final item in wardrobe) item.id: item.name};
    final outputLanguage = prefs?.languageCode ?? 'en';

    return favoritesState.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: EmptyStateCard(icon: Icons.error_outline, title: 'Favorites unavailable', subtitle: error.toString()),
        ),
      ),
      data: (favorites) {
        if (favorites.isEmpty) {
          return Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 460),
                child: EmptyStateCard(
                  icon: Icons.favorite_border,
                  title: 'No favorites yet',
                  subtitle: 'Tap the heart icon on any generated outfit to save it here.',
                ),
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 940),
                child: Column(
                  children: [
                    for (final suggestion in favorites) ...[
                      OutfitSuggestionCard(
                        suggestion: suggestion,
                        itemNames: itemNames,
                        languageCode: outputLanguage,
                        isFavorite: true,
                        showGeneratedAt: true,
                        onToggleFavorite: () => _toggleFavorite(context, ref, suggestion, true),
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
