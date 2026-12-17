class RatingState {
  final bool isSubmitting;
  final bool isSubmitted;
  final String? error;

  /// Order + menu item pairs already rated this session, so a retry doesn't
  /// send them twice. Keyed per order: the same meal can be rated again when
  /// it is reordered. Lives in a singleton cubit so it survives screen changes.
  final Set<String> ratedItemKeys;

  const RatingState({
    this.isSubmitting = false,
    this.isSubmitted = false,
    this.error,
    this.ratedItemKeys = const {},
  });

  static String itemKey(String orderId, String menuItemId) =>
      '$orderId:$menuItemId';

  bool isRated(String orderId, String menuItemId) =>
      ratedItemKeys.contains(itemKey(orderId, menuItemId));

  RatingState copyWith({
    bool? isSubmitting,
    bool? isSubmitted,
    String? error,
    bool clearError = false,
    Set<String>? ratedItemKeys,
  }) {
    return RatingState(
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isSubmitted: isSubmitted ?? this.isSubmitted,
      error: clearError ? null : (error ?? this.error),
      ratedItemKeys: ratedItemKeys ?? this.ratedItemKeys,
    );
  }
}
