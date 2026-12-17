import 'modifier_snapshot_entity.dart';

class LineItemEntity {
  final String id;
  final String menuItemId;
  final String outletId;
  final String subOrderId;
  final String itemNameSnapshot;
  /// Price of one, modifiers included.
  final double unitPrice;

  /// Price of one before modifiers, when the API sent it.
  final double? baseUnitPrice;
  final int quantity;
  final double lineTotal;
  final String? customerNote;
  final List<ModifierSnapshotEntity> modifiers;

  const LineItemEntity({
    required this.id,
    required this.menuItemId,
    required this.outletId,
    required this.subOrderId,
    required this.itemNameSnapshot,
    required this.unitPrice,
    this.baseUnitPrice,
    required this.quantity,
    required this.lineTotal,
    this.customerNote,
    required this.modifiers,
  });

  double get basePrice =>
      baseUnitPrice ??
      modifiers.fold(unitPrice, (price, m) => price - m.priceDelta);
}
