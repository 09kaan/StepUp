import 'package:intl/intl.dart';

import '../l10n/l10n.dart';

/// 10000 → "10.000" (Türkçe) / "10,000" (İngilizce).
String formatSteps(int n) {
  final sep = L10n.english ? ',' : '.';
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(sep);
    b.write(s[i]);
  }
  return b.toString();
}

/// Ondalık sayı; Türkçede virgülle (3,25), İngilizcede noktayla (3.25).
String formatDecimal(num value, int digits) {
  final s = value.toStringAsFixed(digits);
  return L10n.english ? s : s.replaceAll('.', ',');
}

/// Yüzde: Türkçede "%78", İngilizcede "78%". [value] biçimlenmiş sayıdır.
String formatPercent(Object value) => L10n.english ? '$value%' : '%$value';

String formatClock(int minuteOfDay) {
  final h = (minuteOfDay ~/ 60).toString().padLeft(2, '0');
  final m = (minuteOfDay % 60).toString().padLeft(2, '0');
  return '$h:$m';
}

/// Gün ve ay adı: "14 Ara 2026" / "14 Dec 2026".
String formatDate(DateTime d) => DateFormat('d MMM y', L10n.dateLocale).format(d);

/// "14 Ara • 08:46" / "14 Dec • 08:46" (24 saat).
String formatDateTimeShort(DateTime d) =>
    DateFormat('d MMM • HH:mm', L10n.dateLocale).format(d);

/// Kısa gün adı: "Pzt" / "Mon".
String formatWeekdayShort(DateTime d) => DateFormat.E(L10n.dateLocale).format(d);

/// Süre: "1 sa 05 dk" / "1 h 05 min", bir saatten kısaysa "42 dk" / "42 min".
String formatDuration(int seconds) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  if (h > 0) {
    return t('{h} sa {m} dk', {'h': h, 'm': m.toString().padLeft(2, '0')});
  }
  return t('{m} dk', {'m': m});
}

/// Kronometre: 00:42:07.
String formatStopwatch(Duration d) {
  final h = d.inHours.toString().padLeft(2, '0');
  final m = (d.inMinutes % 60).toString().padLeft(2, '0');
  final s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return '$h:$m:$s';
}

/// Tempo: 10'25"/km; veri yoksa "-".
String formatPace(double meters, int seconds) {
  if (meters <= 0 || seconds <= 0) return '-';
  final secPerKm = (seconds / (meters / 1000)).round();
  final m = secPerKm ~/ 60;
  final s = secPerKm % 60;
  return "$m'${s.toString().padLeft(2, '0')}\"/km";
}
