import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../models/outfit_suggestion.dart';

class OutfitSuggestionCard extends StatelessWidget {
  const OutfitSuggestionCard({
    super.key,
    required this.suggestion,
    required this.itemNames,
    required this.languageCode,
    this.isFavorite = false,
    this.onToggleFavorite,
    this.showGeneratedAt = false,
  });

  final OutfitSuggestion suggestion;
  final Map<String, String> itemNames;
  final String languageCode;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;
  final bool showGeneratedAt;

  @override
  Widget build(BuildContext context) {
    final confidenceLabel = '${(suggestion.confidence * 100).round()}%';

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: Colors.white.withOpacity(0.95),
        border: Border.all(color: const Color(0xFFD6E4E6)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    suggestion.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (onToggleFavorite != null)
                  IconButton(
                    onPressed: onToggleFavorite,
                    tooltip: isFavorite ? 'Remove favorite' : 'Add favorite',
                    icon: Icon(
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: isFavorite
                          ? const Color(0xFFD14D5A)
                          : const Color(0xFF5A6F74),
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: const Color(0xFF0F5C60),
                  ),
                  child: Text(
                    confidenceLabel,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ],
            ),
            if (showGeneratedAt) ...[
              const SizedBox(height: 6),
              Text(
                '${_label('generated')}: ${DateFormat('dd/MM/yyyy HH:mm').format(suggestion.createdAt)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 10),
            _InfoLine(label: _label('why'), value: suggestion.reason),
            const SizedBox(height: 8),
            _InfoLine(label: _label('color'), value: suggestion.colorHarmony),
            const SizedBox(height: 8),
            _InfoLine(label: _label('tips'), value: suggestion.styleTips),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: suggestion.itemIds
                  .map((id) => Chip(label: Text(itemNames[id] ?? id)))
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }

  String _label(String key) {
    const labels = {
      'en': {
        'generated': 'Generated',
        'why': 'Why',
        'color': 'Color',
        'tips': 'Tips',
      },
      'fr': {
        'generated': 'Genere',
        'why': 'Pourquoi',
        'color': 'Couleur',
        'tips': 'Conseils',
      },
      'de': {
        'generated': 'Erstellt',
        'why': 'Warum',
        'color': 'Farbe',
        'tips': 'Tipps',
      },
      'es': {
        'generated': 'Generado',
        'why': 'Por que',
        'color': 'Color',
        'tips': 'Consejos',
      },
    };

    final normalized =
        labels.containsKey(languageCode.toLowerCase()) ? languageCode.toLowerCase() : 'en';
    return labels[normalized]?[key] ?? labels['en']![key]!;
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        text: '$label: ',
        style: Theme.of(context)
            .textTheme
            .bodyMedium
            ?.copyWith(fontWeight: FontWeight.w700),
        children: [
          TextSpan(
            text: value,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
