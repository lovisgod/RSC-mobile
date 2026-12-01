import '../../../menu/domain/entities/category.dart';

/// Maps a single object from the outlet response's `menuCategories` array.
class MenuCategoryModel {
  final String id;
  final String outletId;
  final String name;
  final int sortOrder;
  final bool isActive;

  /// Raw "HH:mm" time-of-day fields from the API — null means always
  /// available. The API never filters by these server-side; see
  /// CategoryAvailability for the "is it available right now" check.
  final String? availableFrom;
  final String? availableUntil;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;

  const MenuCategoryModel({
    required this.id,
    required this.outletId,
    required this.name,
    required this.sortOrder,
    required this.isActive,
    this.availableFrom,
    this.availableUntil,
    this.createdAt,
    this.updatedAt,
    this.deletedAt,
  });

  factory MenuCategoryModel.fromJson(Map<String, dynamic> json) {
    return MenuCategoryModel(
      id: json['id'] as String? ?? '',
      outletId: json['outletId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      isActive: json['isActive'] as bool? ?? true,
      availableFrom: json['availableFrom'] as String?,
      availableUntil: json['availableUntil'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? ''),
      deletedAt: DateTime.tryParse(json['deletedAt'] as String? ?? ''),
    );
  }

  MenuCategory toEntity() => MenuCategory(
    id: id,
    outletId: outletId,
    name: name,
    sortOrder: sortOrder,
    isActive: isActive,
    availableFrom: availableFrom,
    availableUntil: availableUntil,
  );
}
