/// Akşam hatırlatmasının hangi anlarda çalacağını hesaplar.
///
/// iOS'ta "her gün aynı saatte tekrarla" bildirimi tarihi yok sayar; o yüzden
/// "bugünü atla" diyebilmek için her gün ayrı, tek seferlik bildirim kurulur.
List<DateTime> reminderTimes({
  required DateTime now,
  required bool completedToday,
  int days = 14,
  int hour = 19,
  int minute = 0,
}) {
  final times = <DateTime>[];
  for (var offset = 0; times.length < days; offset++) {
    // Yerel takvimde gün eklenir; yaz saati geçişinde saat kaymaz.
    final at = DateTime(now.year, now.month, now.day + offset, hour, minute);
    if (offset == 0 && (completedToday || !at.isAfter(now))) continue;
    times.add(at);
  }
  return times;
}
