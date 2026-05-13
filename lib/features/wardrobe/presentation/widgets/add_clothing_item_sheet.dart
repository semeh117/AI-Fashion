import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../settings/providers/preferences_controller.dart';
import '../../../../models/clothing_item.dart';
import '../../providers/wardrobe_analysis_provider.dart';
import '../../providers/wardrobe_controller.dart';

// ── Predefined options ───────────────────────────────────────────────────────
const _kPatterns = [
  'Solid', 'Striped', 'Plaid', 'Floral', 'Geometric',
  'Abstract', 'Animal Print', 'Camo', 'Polka Dot', 'Graphic',
];
const _kFabrics = [
  'Cotton', 'Polyester', 'Wool', 'Silk', 'Linen',
  'Denim', 'Leather', 'Synthetic', 'Velvet', 'Cashmere',
];
const _kColors = [
  'Black', 'White', 'Grey', 'Beige', 'Brown', 'Red',
  'Pink', 'Orange', 'Yellow', 'Green', 'Blue', 'Purple', 'Navy',
];
const _kSeasons  = ['Spring', 'Summer', 'Fall', 'Winter', 'All'];
const _kOccasions = [
  'Daily', 'Work', 'Casual', 'Formal', 'Sport', 'Party', 'Beach', 'Travel',
];
const _kStyleTags = [
  'Casual', 'Formal', 'Sporty', 'Elegant', 'Bohemian',
  'Streetwear', 'Minimalist', 'Vintage', 'Preppy', 'Romantic',
];

class AddClothingItemSheet extends ConsumerStatefulWidget {
  const AddClothingItemSheet({super.key});

  @override
  ConsumerState<AddClothingItemSheet> createState() =>
      _AddClothingItemSheetState();
}

class _AddClothingItemSheetState extends ConsumerState<AddClothingItemSheet> {
  final _formKey    = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  // ── Single-select state ──────────────────────────────────────────────────
  ClothingCategory _category = ClothingCategory.top;
  String? _pattern;
  String? _fabric;

  // ── Multi-select state ───────────────────────────────────────────────────
  List<String> _colors    = [];
  List<String> _seasons   = [];
  List<String> _occasions = [];
  List<String> _styleTags = [];

  final _picker = ImagePicker();
  String? _imagePath;
  bool _saving         = false;
  bool _analyzingImage = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  /// Matches AI-returned strings against a predefined list (case-insensitive).
  List<String> _matchToList(List<String> aiValues, List<String> allowed) {
    final lower = allowed.map((e) => e.toLowerCase()).toList();
    return aiValues
        .map((v) {
          final idx = lower.indexOf(v.toLowerCase().trim());
          return idx >= 0 ? allowed[idx] : null;
        })
        .whereType<String>()
        .toList();
  }

  String? _matchSingle(String aiValue, List<String> allowed) {
    final lower = allowed.map((e) => e.toLowerCase()).toList();
    final idx   = lower.indexOf(aiValue.toLowerCase().trim());
    return idx >= 0 ? allowed[idx] : null;
  }

  // ── UI builders ──────────────────────────────────────────────────────────

  Widget _buildDropdown({
    required String label,
    required IconData icon,
    required List<String> options,
    required String? value,
    required void Function(String?) onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
      ),
      items: options
          .map((o) => DropdownMenuItem(value: o, child: Text(o)))
          .toList(),
      onChanged: (_saving || _analyzingImage) ? null : onChanged,
    );
  }

  Widget _buildMultiSelect({
    required String label,
    required IconData icon,
    required List<String> options,
    required List<String> selected,
    required void Function(List<String>) onChanged,
    bool isRequired = false,
  }) {
    return FormField<List<String>>(
      initialValue: selected,
      validator: isRequired
          ? (v) => (v == null || v.isEmpty) ? 'Select at least one $label' : null
          : null,
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: (_saving || _analyzingImage)
                ? null
                : () => _showMultiSelectSheet(
                      label: label,
                      options: options,
                      selected: selected,
                      onChanged: (v) {
                        onChanged(v);
                        field.didChange(v);
                      },
                    ),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: label,
                prefixIcon: Icon(icon),
                suffixIcon: const Icon(Icons.arrow_drop_down),
                errorText: field.errorText,
              ),
              child: Text(
                selected.isEmpty ? '' : selected.join(', '),
                style: Theme.of(context).textTheme.bodyMedium,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showMultiSelectSheet({
    required String label,
    required List<String> options,
    required List<String> selected,
    required void Function(List<String>) onChanged,
  }) {
    final temp = List<String>.from(selected);

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(label,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      )),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: options.map((opt) {
                  final chosen = temp.contains(opt);
                  return FilterChip(
                    label: Text(opt),
                    selected: chosen,
                    onSelected: (val) => setSheetState(
                        () => val ? temp.add(opt) : temp.remove(opt)),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    onChanged(List.from(temp));
                    Navigator.pop(ctx);
                  },
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(8),
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          color: Colors.white,
          boxShadow: const [
            BoxShadow(
              color: Color(0x330B1F22),
              blurRadius: 24,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Add a wardrobe item',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  'After selecting a photo, AI can prefill metadata. You can edit all fields before saving.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 14),

                // ── Camera / Gallery ────────────────────────────────────
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: (_saving || _analyzingImage)
                            ? null
                            : () => _pickImage(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: const Text('Camera'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: (_saving || _analyzingImage)
                            ? null
                            : () => _pickImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Gallery'),
                      ),
                    ),
                  ],
                ),

                if (_imagePath != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.file(
                      File(_imagePath!),
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],

                if (_analyzingImage) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Analyzing image and prefilling fields...',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 12),

                // ── Name ────────────────────────────────────────────────
                AppTextField(
                  controller: _nameController,
                  label: 'Name',
                  prefixIcon: Icons.sell_outlined,
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Name is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),

                // ── Category (existing dropdown) ─────────────────────
                DropdownButtonFormField<ClothingCategory>(
                  value: _category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: ClothingCategory.values
                      .map((c) => DropdownMenuItem(
                            value: c,
                            child: Text(c.label),
                          ))
                      .toList(),
                  onChanged: (_saving || _analyzingImage)
                      ? null
                      : (value) {
                          if (value == null) return;
                          setState(() => _category = value);
                        },
                ),
                const SizedBox(height: 12),

                // ── Colors (multi-select) ────────────────────────────
                _buildMultiSelect(
                  label: 'Colors',
                  icon: Icons.palette_outlined,
                  options: _kColors,
                  selected: _colors,
                  isRequired: true,
                  onChanged: (v) => setState(() => _colors = v),
                ),
                const SizedBox(height: 12),

                // ── Pattern (single-select) ──────────────────────────
                _buildDropdown(
                  label: 'Pattern',
                  icon: Icons.texture_outlined,
                  options: _kPatterns,
                  value: _pattern,
                  onChanged: (v) => setState(() => _pattern = v),
                ),
                const SizedBox(height: 12),

                // ── Fabric (single-select) ───────────────────────────
                _buildDropdown(
                  label: 'Fabric',
                  icon: Icons.layers_outlined,
                  options: _kFabrics,
                  value: _fabric,
                  onChanged: (v) => setState(() => _fabric = v),
                ),
                const SizedBox(height: 12),

                // ── Seasons (multi-select) ───────────────────────────
                _buildMultiSelect(
                  label: 'Seasons',
                  icon: Icons.ac_unit_outlined,
                  options: _kSeasons,
                  selected: _seasons,
                  onChanged: (v) => setState(() => _seasons = v),
                ),
                const SizedBox(height: 12),

                // ── Occasions (multi-select) ─────────────────────────
                _buildMultiSelect(
                  label: 'Occasions',
                  icon: Icons.event_outlined,
                  options: _kOccasions,
                  selected: _occasions,
                  onChanged: (v) => setState(() => _occasions = v),
                ),
                const SizedBox(height: 12),

                // ── Style Tags (multi-select) ────────────────────────
                _buildMultiSelect(
                  label: 'Style Tags',
                  icon: Icons.auto_awesome_outlined,
                  options: _kStyleTags,
                  selected: _styleTags,
                  onChanged: (v) => setState(() => _styleTags = v),
                ),
                const SizedBox(height: 20),

                PrimaryButton(
                  label: _analyzingImage ? 'Analyzing...' : 'Save item',
                  icon: Icons.add_circle_outline,
                  isLoading: _saving || _analyzingImage,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Logic ────────────────────────────────────────────────────────────────

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 80,
      maxWidth: 1200,
    );

    if (picked == null) return;

    setState(() => _imagePath = picked.path);
    await _analyzeImageAndPrefill();
  }

  Future<void> _analyzeImageAndPrefill() async {
    final path = _imagePath;
    if (path == null) return;

    setState(() => _analyzingImage = true);

    try {
      final preferences =
          await ref.read(userPreferencesControllerProvider.future);
      final hasApiKey = preferences.geminiApiKey.trim().isNotEmpty;
      final analysis = await ref
          .read(clothingImageAnalysisServiceProvider)
          .analyze(imagePath: path, apiKey: preferences.geminiApiKey);

      if (!mounted || _imagePath != path) return;

      setState(() {
        _nameController.text = analysis.name;
        _category   = analysis.category;
        // Match AI values to predefined lists (graceful fallback to empty)
        _colors     = _matchToList(analysis.colorNames, _kColors);
        _pattern    = _matchSingle(analysis.pattern, _kPatterns);
        _fabric     = _matchSingle(analysis.fabric, _kFabrics);
        _seasons    = _matchToList(analysis.seasons, _kSeasons);
        _occasions  = _matchToList(analysis.occasions, _kOccasions);
        _styleTags  = _matchToList(analysis.styleTags, _kStyleTags);
      });

      final infoMessage = analysis.usedAi
          ? 'Gemini analyzed the image and prefilled the fields.'
          : hasApiKey
              ? 'Gemini was unavailable (${analysis.source}). Fallback values were used.'
              : 'No API key: fields were prefilled with local defaults.';
      showAppSnackBar(context, infoMessage);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Could not analyze the image automatically. Fill fields manually.',
        isError: true,
      );
    } finally {
      if (mounted && _imagePath == path) {
        setState(() => _analyzingImage = false);
      }
    }
  }

  Future<void> _save() async {
    if (_analyzingImage) {
      showAppSnackBar(context, 'Please wait for image analysis to finish.');
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_imagePath == null) {
      showAppSnackBar(context, 'Add a clothing photo first.', isError: true);
      return;
    }

    setState(() => _saving = true);

    try {
      await ref.read(wardrobeControllerProvider.notifier).addItem(
            name: _nameController.text.trim(),
            imagePath: _imagePath!,
            category: _category,
            colorNames: _colors.map((c) => c.toLowerCase()).toList(),
            pattern: (_pattern ?? '').toLowerCase(),
            fabric: (_fabric ?? '').toLowerCase(),
            seasons: _seasons.map((s) => s.toLowerCase()).toList(),
            occasions: _occasions.map((o) => o.toLowerCase()).toList(),
            styleTags: _styleTags.map((t) => t.toLowerCase()).toList(),
          );

      if (!mounted) return;

      showAppSnackBar(context, 'Clothing item added.');
      Navigator.of(context).pop();
    } catch (error) {
      showAppSnackBar(context, error.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}