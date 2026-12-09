import 'selected_modifier_entity.dart';

class CartItemEntity {
  final String id;
  final String menuItemId;
  final String outletId;
  final String outletName;
  final String outletEmoji;
  final String itemNameSnapshot;
  final String itemImageUrl;
  final double unitPrice;
  final double basePrice;
  final int quantity;
  final List<SelectedModifierEntity> selectedModifiers;

  /// Item-specific preparation instruction ("extra spicy, no onions"), sent
  /// to the backend as the line item's `customerNote`. Null when empty.
  final String? customerNote;

  const CartItemEntity({
    required this.id,
    required this.menuItemId,
    required this.outletId,
    required this.outletName,
    required this.outletEmoji,
    required this.itemNameSnapshot,
    required this.itemImageUrl,
    required this.unitPrice,
    required this.basePrice,
    required this.quantity,
    required this.selectedModifiers,
    this.customerNote,
  });

  /// Trims [note] and maps blank input to null, so "no note" has a single
  /// representation for cart merging and the API payload.
  static String? normalizeNote(String? note) {
    final trimmed = note?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  /// Pass [customerNote] to replace the note; pass [clearCustomerNote] to
  /// remove it. Omitting both keeps the current note.
  CartItemEntity copyWith({
    int? quantity,
    double? unitPrice,
    List<SelectedModifierEntity>? selectedModifiers,
    String? customerNote,
    bool clearCustomerNote = false,
  }) => CartItemEntity(
    id: id,
    menuItemId: menuItemId,
    outletId: outletId,
    outletName: outletName,
    outletEmoji: outletEmoji,
    itemNameSnapshot: itemNameSnapshot,
    itemImageUrl: itemImageUrl,
    unitPrice: unitPrice ?? this.unitPrice,
    basePrice: basePrice,
    quantity: quantity ?? this.quantity,
    selectedModifiers: selectedModifiers ?? this.selectedModifiers,
    customerNote: clearCustomerNote
        ? null
        : (customerNote ?? this.customerNote),
  );
}
