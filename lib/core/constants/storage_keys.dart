abstract final class StorageKeys {
  // ─── Cached user ──────────────────────────────────────────────────────────
  static const String userId = 'user_id';
  static const String userRole = 'user_role';

  // ─── Hive boxes ───────────────────────────────────────────────────────────
  static const String cartBox = 'cart_box';

  // ─── Favorites ────────────────────────────────────────────────────────────
  static const String favoriteMenuItems = 'favorite_menu_items';

  // ─── Rating prompts already shown or handled, by order id ─────────────────
  static const String ratingPromptStatuses = 'rating_prompt_statuses';

  // ─── Notification-driven refresh fallback ─────────────────────────────────
  static const String pendingOrderNotificationRefresh =
      'pending_order_notification_refresh';
}
