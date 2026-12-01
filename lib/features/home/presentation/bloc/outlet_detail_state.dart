import 'package:equatable/equatable.dart';

import '../../../../core/utils/category_availability.dart';
import '../../../menu/domain/entities/category.dart';
import '../../../menu/domain/entities/menu_item.dart';

abstract class OutletDetailState extends Equatable {
  const OutletDetailState();

  @override
  List<Object?> get props => [];
}

class OutletDetailInitial extends OutletDetailState {
  const OutletDetailInitial();
}

class OutletDetailLoading extends OutletDetailState {
  const OutletDetailLoading();
}

class OutletDetailLoaded extends OutletDetailState {
  final List<MenuCategory> categories;
  final Map<String, List<MenuItem>> itemsByCategory;
  final String selectedCategoryId;

  const OutletDetailLoaded({
    required this.categories,
    required this.itemsByCategory,
    required this.selectedCategoryId,
  });

  MenuCategory get selectedCategory => categories.firstWhere(
    (c) => c.id == selectedCategoryId,
    orElse: () => categories.first,
  );

  String get selectedCategoryName =>
      categories.isEmpty ? '' : selectedCategory.name;

  /// Time-of-day window check (Africa/Lagos) — distinct from [MenuCategory]
  /// .isActive, which is the admin on/off switch already filtered out
  /// upstream. The API doesn't hide items outside this window itself, so
  /// [selectedItems] does it here.
  bool get isSelectedCategoryAvailable =>
      categories.isEmpty || CategoryAvailability.isAvailableNow(selectedCategory);

  List<MenuItem> get selectedItems {
    if (!isSelectedCategoryAvailable) return const [];
    return itemsByCategory[selectedCategoryId] ?? [];
  }

  OutletDetailLoaded copyWithSelectedCategory(String categoryId) =>
      OutletDetailLoaded(
        categories: categories,
        itemsByCategory: itemsByCategory,
        selectedCategoryId: categoryId,
      );

  @override
  List<Object?> get props => [categories, selectedCategoryId];
}

class OutletDetailError extends OutletDetailState {
  final String message;

  const OutletDetailError(this.message);

  @override
  List<Object?> get props => [message];
}
