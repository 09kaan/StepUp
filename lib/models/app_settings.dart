import 'package:isar/isar.dart';

part 'app_settings.g.dart';

@collection
class AppSetting {
  Id id = 0; // tek satır ayar kaydı

  int dailyStepGoal = 6000;

  // 1.1'de eklenen alanlar eski kayıtlarda yok; boşsa varsayılan kullanılır.

  /// 'tr', 'en' ya da boş (telefonun dili).
  String? language;

  /// Akşam hatırlatması açık mı (boşsa açık).
  bool? reminderEnabled;

  /// Hatırlatma saati, gece yarısından dakika olarak (boşsa 19:00).
  int? reminderMinuteOfDay;

  /// Tanıtım ekranları görüldü mü.
  bool? onboardingDone;

  /// 'light', 'dark' ya da boş (telefonun ayarı).
  String? themeMode;

  AppSetting();
}
