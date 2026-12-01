import 'package:intl/intl.dart';

import '../../features/menu/domain/entities/category.dart';

/// Mirrors the web frontend's category-availability check. The API returns
/// raw `availableFrom`/`availableUntil` time-of-day fields and never filters
/// by them server-side — that decision was moved to each client (see
/// commit cc44c0c, "allow users to see menu when it is not yet time"). In
/// practice production returns "HH:mm:ss" (Postgres `time` columns include
/// seconds) rather than "HH:mm", so parsing tolerates both.
/// Timezone is hardcoded to Africa/Lagos here to match the backend's own
/// hardcoded assumption; there's no per-outlet timezone or days-of-week
/// field to derive it from.
abstract final class CategoryAvailability {
  static const _lagosOffset = Duration(hours: 1); // UTC+1, no DST
  static final _timeFormat = DateFormat('h:mm a');

  static bool isAvailableNow(MenuCategory category) {
    final startMinutes = _minutesSinceMidnight(category.availableFrom);
    final endMinutes = _minutesSinceMidnight(category.availableUntil);
    if (startMinutes == null || endMinutes == null) return true;

    final nowMinutes = _nowInLagosMinutes();
    if (startMinutes <= endMinutes) {
      // Normal same-day window, e.g. 09:00–21:00.
      return nowMinutes >= startMinutes && nowMinutes <= endMinutes;
    }
    // Overnight window, e.g. 22:00–02:00.
    return nowMinutes >= startMinutes || nowMinutes <= endMinutes;
  }

  /// "Available from 9:00 AM to 9:00 PM." — empty when either bound is
  /// missing (shouldn't be shown then; [isAvailableNow] is always true).
  static String availabilityWindowMessage(MenuCategory category) {
    final from = category.availableFrom;
    final until = category.availableUntil;
    if (from == null || until == null) return '';
    return 'Available from ${_format12h(from)} to ${_format12h(until)}.';
  }

  static int _nowInLagosMinutes() {
    final lagosNow = DateTime.now().toUtc().add(_lagosOffset);
    return lagosNow.hour * 60 + lagosNow.minute;
  }

  // Accepts "HH:mm" or "HH:mm:ss" — only the hour/minute are used.
  static int? _minutesSinceMidnight(String? time) {
    if (time == null) return null;
    final parts = time.split(':');
    if (parts.length < 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return hour * 60 + minute;
  }

  static String _format12h(String time) {
    final parts = time.split(':');
    if (parts.length < 2) return time;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return time;
    return _timeFormat.format(DateTime(2000, 1, 1, hour, minute));
  }
}
