import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../models/food.dart';
import '../../state/providers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/food/food_card.dart';

enum _SortOrder { recommended, priceAsc, priceDesc, distance }

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  _SortOrder _sort = _SortOrder.recommended;
  bool _vegOnly = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _runSearch(String query) {
    final q = query.trim();
    if (q.isEmpty) {
      ref.read(searchControllerProvider.notifier).clear();
      return;
    }
    ref
        .read(searchControllerProvider.notifier)
        .search(q, vegOnly: _vegOnly);
  }

  Future<void> _openFilters() async {
    final result = await showModalBottomSheet<_SortOrder>(
      context: context,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Filters',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Veg only'),
                  value: _vegOnly,
                  onChanged: (value) {
                    setSheetState(() => _vegOnly = value);
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  'Sort by',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                for (final option in _SortOrder.values)
                  RadioListTile<_SortOrder>(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(_sortLabel(option)),
                    value: option,
                    groupValue: _sort,
                    onChanged: (value) =>
                        setSheetState(() => _sort = value ?? _sort),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (result != null) {
      setState(() => _sort = result);
    }
    setState(() {});
    if (_controller.text.trim().isNotEmpty) {
      _runSearch(_controller.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final search = ref.watch(searchControllerProvider);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            hintText: 'Search dishes or sellers',
            border: InputBorder.none,
            prefixIcon: Icon(Icons.search),
          ),
          onSubmitted: _runSearch,
        ),
        actions: [
          IconButton(
            tooltip: 'Filters',
            onPressed: _openFilters,
            icon: const Icon(Icons.tune),
          ),
        ],
      ),
      body: AsyncView(
        value: search,
        onRetry: () => _runSearch(_controller.text),
        builder: (state) {
          if (state.query.isEmpty) {
            return const EmptyState(
              icon: Icons.search,
              title: 'Search for dishes',
              subtitle:
                  'Try "Chicken Biryani", "Paneer", or a seller name.',
            );
          }
          final results = _applySort(state.results);
          if (results.isEmpty) {
            return EmptyState(
              icon: Icons.search_off,
              title: 'No results for "${state.query}"',
              subtitle: 'Try different keywords or clear filters.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: results.length,
            itemBuilder: (context, index) {
              final food = results[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _SearchFoodCard(food: food),
              );
            },
          );
        },
      ),
    );
  }

  List<Food> _applySort(List<Food> foods) {
    switch (_sort) {
      case _SortOrder.priceAsc:
        return [...foods]..sort((a, b) => a.price.compareTo(b.price));
      case _SortOrder.priceDesc:
        return [...foods]..sort((a, b) => b.price.compareTo(a.price));
      case _SortOrder.distance:
        return [...foods]..sort((a, b) {
            final da = a.distanceKm ?? double.infinity;
            final db = b.distanceKm ?? double.infinity;
            return da.compareTo(db);
          });
      case _SortOrder.recommended:
        return foods;
    }
  }

  String _sortLabel(_SortOrder option) {
    switch (option) {
      case _SortOrder.recommended:
        return 'Recommended';
      case _SortOrder.priceAsc:
        return 'Price: low to high';
      case _SortOrder.priceDesc:
        return 'Price: high to low';
      case _SortOrder.distance:
        return 'Distance: nearest first';
    }
  }
}

class _SearchFoodCard extends ConsumerWidget {
  const _SearchFoodCard({required this.food});

  final Food food;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FoodCard(
      food: food,
      onTap: () => context.go(AppRoutes.foodDetail(food.id)),
      onAdd: () async {
        final error =
            await ref.read(cartControllerProvider.notifier).addFood(food.id, 1);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error ?? '${food.name} added to cart'),
            duration: const Duration(seconds: 1),
          ),
        );
      },
    );
  }
}
