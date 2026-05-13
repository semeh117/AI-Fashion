enum ClothingCategory {
  top,
  bottom,
  dress,
  outer,
  shoes,
  accessory,
}

extension ClothingCategoryX on ClothingCategory {
  String get label {
    switch (this) {
      case ClothingCategory.top:
        return 'Top';
      case ClothingCategory.bottom:
        return 'Bottom';
      case ClothingCategory.dress:
        return 'Dress';
      case ClothingCategory.outer:
        return 'Outerwear';
      case ClothingCategory.shoes:
        return 'Shoes';
      case ClothingCategory.accessory:
        return 'Accessory';
    }
  }
}

ClothingCategory clothingCategoryFromString(String value) {
  return ClothingCategory.values.firstWhere(
    (element) => element.name == value,
    orElse: () => ClothingCategory.top,
  );
}

class ClothingItem {
  const ClothingItem({
    required this.id,
    required this.userId,
    required this.name,
    required this.imagePath,
    required this.category,
    required this.colorNames,
    required this.pattern,
    required this.fabric,
    required this.seasons,
    required this.occasions,
    required this.styleTags,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String name;
  final String imagePath;
  final ClothingCategory category;
  final List<String> colorNames;
  final String pattern;
  final String fabric;
  final List<String> seasons;
  final List<String> occasions;
  final List<String> styleTags;
  final DateTime createdAt;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'name': name,
      'imagePath': imagePath,
      'category': category.name,
      'colorNames': colorNames,
      'pattern': pattern,
      'fabric': fabric,
      'seasons': seasons,
      'occasions': occasions,
      'styleTags': styleTags,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory ClothingItem.fromJson(Map<String, dynamic> json) {
    return ClothingItem(
      id: json['id'] as String,
      userId: json['userId'] as String,
      name: json['name'] as String,
      imagePath: json['imagePath'] as String,
      category: clothingCategoryFromString(json['category'] as String),
      colorNames: (json['colorNames'] as List<dynamic>)
          .map((item) => item.toString())
          .toList(),
      pattern: json['pattern'] as String? ?? 'solid',
      fabric: json['fabric'] as String? ?? 'unknown',
      seasons: (json['seasons'] as List<dynamic>)
          .map((item) => item.toString())
          .toList(),
      occasions: (json['occasions'] as List<dynamic>)
          .map((item) => item.toString())
          .toList(),
      styleTags: (json['styleTags'] as List<dynamic>)
          .map((item) => item.toString())
          .toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

