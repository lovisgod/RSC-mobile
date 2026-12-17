import 'package:intl/intl.dart';

final _nairaFormatter = NumberFormat('#,##0', 'en_NG');
final _nairaKoboFormatter = NumberFormat('#,##0.00', 'en_NG');
final _shortDateFormatter = DateFormat('d MMM yyyy');
final _shortDateTimeFormatter = DateFormat('d MMM yyyy, HH:mm');
final _dateFormatter = DateFormat('MMM d, yyyy');
final _dateTimeFormatter = DateFormat('M/d/yyyy hh:mm a');
final _timeFormatter = DateFormat('hh:mm a');

String formatNaira(double amount) => '₦${_nairaFormatter.format(amount)}';

/// Like [formatNaira] but keeps kobo when there are any: ₦10,665, ₦10,782.50.
String formatNairaExact(double amount) {
  final hasKobo = (amount * 100).round() % 100 != 0;
  return hasKobo
      ? '₦${_nairaKoboFormatter.format(amount)}'
      : formatNaira(amount);
}

/// "16 Dec 2026", in the device's time zone.
String formatShortDate(DateTime dt) => _shortDateFormatter.format(dt.toLocal());

/// "16 Dec 2026, 16:35", in the device's time zone.
String formatShortDateTime(DateTime dt) =>
    _shortDateTimeFormatter.format(dt.toLocal());

String formatDate(String isoDate) =>
    _dateFormatter.format(DateTime.parse(isoDate));

String formatDateTime(DateTime dt) => _dateTimeFormatter.format(dt.toLocal());

String formatTime(DateTime dt) => _timeFormatter.format(dt.toLocal());
