import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/core_providers.dart';
import '../data/clothing_image_analysis_service.dart';

final clothingImageAnalysisServiceProvider =
    Provider<ClothingImageAnalysisService>((ref) {
  return ClothingImageAnalysisService(
    ref.watch(dioProvider),
    ref.watch(networkInfoProvider),
  );
});
