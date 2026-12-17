abstract final class RouteNames {
  static const String home = '/';
  static const String auth = '/auth';
  static const String checkout = '/checkout';
  static const String outletDetail = '/outlet/:outletId';
  static const String outletList = '/outlets';
  static const String dailySpecialsList = '/daily-specials';
  static const String promoDetail = '/promos/:promoId';
  static const String itemDetail = '/outlet/:outletId/item/:itemId';
  static const String orderHistory = '/profile/orders';

  /// Nested under the shell route: `go` opens it with the shell underneath,
  /// so Back always has somewhere to return to. Optional `extra`: order id.
  static const String track = '/track';
  static const String orderDetails = '/profile/orders/details';

  static const String forgotPassword = '/forgot-password';
  static const String resetOtp = '/reset-otp';
  static const String newPassword = '/new-password';
  static const String changePassword = '/change-password';
  static const String editProfile = '/edit-profile';
  static const String manageAddresses = '/manage-addresses';
  static const String profileVerifyOtp = '/profile-verify-otp';
  static const String notifications = '/notifications';
  static const String notificationPreferences = '/notification-preferences';

  static String outletDetailPath(String outletId) => '/outlet/$outletId';
  static String itemDetailPath(String outletId, String itemId) =>
      '/outlet/$outletId/item/$itemId';
  static String promoDetailPath(String promoId) => '/promos/$promoId';
}
