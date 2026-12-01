class MenuCategory {
  final String id;
  final String outletId;
  final String name;
  final int sortOrder;
  final bool isActive;

  /// "HH:mm" (24h) time-of-day window the category's items are orderable,
  /// in Africa/Lagos time. Null means always available. See
  /// [CategoryAvailability] for the "is it available right now" check —
  /// the API returns these raw and never filters by them server-side.
  final String? availableFrom;
  final String? availableUntil;

  const MenuCategory({
    required this.id,
    required this.outletId,
    required this.name,
    required this.sortOrder,
    this.isActive = true,
    this.availableFrom,
    this.availableUntil,
  });
}
