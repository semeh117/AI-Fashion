import 'clothing_item.dart';

class ClothingImageAnalysis {
  const ClothingImageAnalysis({
    required this.name,
    required this.category,
    required this.colorNames,
    required this.pattern,
    required this.fabric,
    required this.seasons,
    required this.occasions,
    required this.styleTags,
    required this.usedAi,
    required this.source,
  });

  final String name;
  final ClothingCategory category;
  final List<String> colorNames;
  final String pattern;
  final String fabric;
  final List<String> seasons;
  final List<String> occasions;
  final List<String> styleTags;
  final bool usedAi;
  final String source;

  ClothingImageAnalysis copyWith({
    String? name,
    ClothingCategory? category,
    List<String>? colorNames,
    String? pattern,
    String? fabric,
    List<String>? seasons,
    List<String>? occasions,
    List<String>? styleTags,
    bool? usedAi,
    String? source,
  }) {
    return ClothingImageAnalysis(
      name: name ?? this.name,
      category: category ?? this.category,
      colorNames: colorNames ?? this.colorNames,
      pattern: pattern ?? this.pattern,
      fabric: fabric ?? this.fabric,
      seasons: seasons ?? this.seasons,
      occasions: occasions ?? this.occasions,
      styleTags: styleTags ?? this.styleTags,
      usedAi: usedAi ?? this.usedAi,
      source: source ?? this.source,
    );
  }
}
