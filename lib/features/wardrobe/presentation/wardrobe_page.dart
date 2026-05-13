import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/center_loader.dart';
import '../../../core/widgets/empty_state.dart';
import '../providers/wardrobe_controller.dart';
import 'widgets/add_clothing_item_sheet.dart';
import 'widgets/clothing_item_card.dart';

class WardrobePage extends ConsumerWidget {
  const WardrobePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wardrobeState = ref.watch(wardrobeControllerProvider);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _WardrobeHero(
            onAdd: () => _showAddSheet(context),
            onRefresh: () => ref.read(wardrobeControllerProvider.notifier).reload(),
            itemCount: wardrobeState.valueOrNull?.length ?? 0,
          ),
          const SizedBox(height: 16),
          Expanded(
            child: wardrobeState.when(
              loading: () => const CenterLoader(message: 'Loading wardrobe...'),
              error: (error, _) => Center(
                child: EmptyStateCard(
                  icon: Icons.error_outline,
                  title: 'Could not load wardrobe',
                  subtitle: error.toString(),
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: 440),
                      child: EmptyStateCard(
                        icon: Icons.checkroom_outlined,
                        title: 'No clothing items yet',
                        subtitle: 'Add tops, bottoms, dresses and shoes to unlock premium outfit suggestions.',
                      ),
                    ),
                  );
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final crossAxisCount = constraints.maxWidth >= 1300
                        ? 4
                        : constraints.maxWidth >= 960
                        ? 3
                        : constraints.maxWidth >= 620
                        ? 2
                        : 1;

                    final childRatio = constraints.maxWidth < 620 ? 1.05 : 0.78;

                    return GridView.builder(
                      itemCount: items.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                        childAspectRatio: childRatio,
                      ),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return ClothingItemCard(
                          item: item,
                          onDelete: () => ref.read(wardrobeControllerProvider.notifier).deleteItem(item.id),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showAddSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AddClothingItemSheet(),
    );
  }
}

class _WardrobeHero extends StatelessWidget {
  const _WardrobeHero({required this.onAdd, required this.onRefresh, required this.itemCount});

  final VoidCallback onAdd;
  final VoidCallback onRefresh;
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F5C60), Color(0xFF2A7D75)],
        ),
        boxShadow: const [BoxShadow(color: Color(0x220C2B2E), blurRadius: 24, offset: Offset(0, 10))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Wardrobe Studio',
                  style: Theme.of(
                    context,
                  ).textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                ),
              ),
              _HeroBadge(value: '$itemCount', label: 'items'),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Create your closet with clear photos and tags to get sharper AI recommendations.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: const Color(0xFFE2F4F3)),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_a_photo_outlined),
                label: const Text('Add item'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF0E5E62),
                  minimumSize: const Size(130, 46),
                ),
              ),
              OutlinedButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh'),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xB3FFFFFF)),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroBadge extends StatelessWidget {
  const _HeroBadge({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), color: Colors.white.withValues(alpha: 0.16)),
      child: Row(
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 6),
          Text(label, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: const Color(0xFFE3F3F2))),
        ],
      ),
    );
  }
}
