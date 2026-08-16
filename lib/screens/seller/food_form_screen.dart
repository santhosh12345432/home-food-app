import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../models/category.dart';
import '../../models/food.dart';
import '../../models/food_draft.dart';
import '../../state/providers.dart';
import '../../state/seller/seller_controller.dart';
import '../../widgets/common/primary_button.dart';

/// Create or edit a food item for the seller's shop.
class FoodFormScreen extends ConsumerStatefulWidget {
  const FoodFormScreen({super.key, this.foodId, this.food});

  final String? foodId;
  final Food? food;

  @override
  ConsumerState<FoodFormScreen> createState() => _FoodFormScreenState();
}

class _FoodFormScreenState extends ConsumerState<FoodFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _price;
  late final TextEditingController _quantity;
  late final TextEditingController _prepMinutes;
  late final TextEditingController _imageUrl;

  String? _categoryId;
  bool _isVegetarian = false;
  bool _pickupAvailable = true;
  bool _deliveryAvailable = false;
  bool _isAvailable = true;
  bool _saving = false;

  bool get _isEdit => widget.foodId != null && widget.food != null;

  @override
  void initState() {
    super.initState();
    final food = widget.food;
    _name = TextEditingController(text: food?.name ?? '');
    _description = TextEditingController(text: food?.description ?? '');
    _price = TextEditingController(
        text: food != null && food.price > 0 ? food.price.toStringAsFixed(0) : '');
    _quantity = TextEditingController(
        text: food != null ? '${food.availableQuantity}' : '');
    _prepMinutes = TextEditingController(
        text: food != null ? '${food.prepMinutes}' : '30');
    _imageUrl = TextEditingController(text: food?.primaryImage ?? '');
    _categoryId = food?.categoryId;
    _isVegetarian = food?.isVegetarian ?? false;
    _pickupAvailable = food?.pickupAvailable ?? true;
    _deliveryAvailable = food?.deliveryAvailable ?? false;
    _isAvailable = food?.isAvailable ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _quantity.dispose();
    _prepMinutes.dispose();
    _imageUrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final draft = FoodDraft(
        name: _name.text.trim(),
        description:
            _description.text.trim().isEmpty ? null : _description.text.trim(),
        categoryId: _categoryId,
        price: double.parse(_price.text.trim()),
        availableQuantity: int.parse(_quantity.text.trim()),
        prepMinutes: int.parse(_prepMinutes.text.trim()),
        isVegetarian: _isVegetarian,
        pickupAvailable: _pickupAvailable,
        deliveryAvailable: _deliveryAvailable,
        isAvailable: _isAvailable,
        imageUrl: _imageUrl.text.trim().isEmpty ? null : _imageUrl.text.trim(),
      );

      if (_isEdit) {
        await ref
            .read(myFoodsProvider.notifier)
            .edit(widget.food!.id, draft);
      } else {
        await ref.read(myFoodsProvider.notifier).add(draft);
      }

      if (mounted) Navigator.pop(context);
    } on AppException catch (error) {
      _toast(error.message);
    } catch (_) {
      _toast('Could not save the dish. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(foodCategoriesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit dish' : 'Add dish')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Dish name *',
                border: OutlineInputBorder(),
              ),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Enter a name'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              maxLines: 3,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            AsyncDropdownCategory(
              value: _categoryId,
              onChanged: (id) => setState(() => _categoryId = id),
              categoriesAsync: categoriesAsync,
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'^\d{0,5}(\.\d{0,2})?')),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Price (₹) *',
                      prefixText: '₹ ',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final parsed = double.tryParse(value ?? '');
                      if (parsed == null || parsed <= 0) {
                        return 'Enter a valid price';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _quantity,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Available *',
                      helperText: 'How many you can cook',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final parsed = int.tryParse(value ?? '');
                      if (parsed == null || parsed < 0) {
                        return 'Valid number';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _prepMinutes,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Prep time (minutes)',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final parsed = int.tryParse(value ?? '');
                if (parsed == null || parsed <= 0 || parsed > 720) {
                  return '1–720';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _imageUrl,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _save(),
              decoration: const InputDecoration(
                labelText: 'Image URL (optional)',
                hintText: 'https://…',
                border: OutlineInputBorder(),
              ),
            ),
            if (_imageUrl.text.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  _imageUrl.text.trim(),
                  height: 140,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 140,
                    color: AppColors.divider,
                    child: const Icon(Icons.broken_image_outlined,
                        size: 40, color: AppColors.textHint),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            SwitchListTile(
              value: _isVegetarian,
              onChanged: (value) => setState(() => _isVegetarian = value),
              title: const Text('Vegetarian'),
              contentPadding: EdgeInsets.zero,
            ),
            SwitchListTile(
              value: _pickupAvailable,
              onChanged: (value) => setState(() => _pickupAvailable = value),
              title: const Text('Available for pickup'),
              contentPadding: EdgeInsets.zero,
            ),
            SwitchListTile(
              value: _deliveryAvailable,
              onChanged: (value) => setState(() => _deliveryAvailable = value),
              title: const Text('Available for delivery'),
              contentPadding: EdgeInsets.zero,
            ),
            SwitchListTile(
              value: _isAvailable,
              onChanged: (value) => setState(() => _isAvailable = value),
              title: const Text('Listed on menu'),
              subtitle: const Text('Turn off to hide from customers'),
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: _saving ? 'Saving…' : (_isEdit ? 'Save changes' : 'Add dish'),
              onPressed: _saving ? null : _save,
              loading: _saving,
            ),
          ],
        ),
      ),
    );
  }
}

/// Category dropdown that renders once categories load.
class AsyncDropdownCategory extends StatelessWidget {
  const AsyncDropdownCategory({
    super.key,
    required this.value,
    required this.onChanged,
    required this.categoriesAsync,
  });

  final String? value;
  final ValueChanged<String?> onChanged;
  final AsyncValue<List<Category>> categoriesAsync;

  @override
  Widget build(BuildContext context) {
    return categoriesAsync.when(
      loading: () => const SizedBox(
        height: 56,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (_, __) => const SizedBox.shrink(),
      data: (categories) {
        final selected = categories.any((c) => c.id == value);

        return DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Category',
            border: OutlineInputBorder(),
          ),
          items: [
            const DropdownMenuItem<String>(
              value: null,
              child: Text('No category'),
            ),
            for (final category in categories)
              DropdownMenuItem<String>(
                value: category.id,
                child: Text(category.name,
                    overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: onChanged,
          selectedItemBuilder: (context) => [
            const DropdownMenuItem<String>(
              value: null,
              child: Text('No category'),
            ),
            for (final category in categories)
              DropdownMenuItem<String>(
                value: category.id,
                child: Text(category.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          hint: selected ? null : const Text('No category'),
        );
      },
    );
  }
}

/// Categories for the dish form dropdown.
final foodCategoriesProvider = FutureProvider<List<Category>>(
  (ref) => ref.watch(catalogRepositoryProvider).fetchCategories(),
);
