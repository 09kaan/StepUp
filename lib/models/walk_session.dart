import 'package:isar/isar.dart';

import '../l10n/l10n.dart';
import '../shared/format.dart';

part 'walk_session.g.dart';

@collection
class WalkSession {
  Id id = Isar.autoIncrement;

  String? title;

  @Index()
  late DateTime startTime;

  DateTime? endTime;

  double distanceMeters = 0;

  double elevationGainMeters = 0;

  double avgGradePercent = 0;

  double climbingDistanceMeters = 0;

  double maxAltitude = 0;

  /// Yürüyüş hâlâ devam ediyor mu?
  @Index()
  bool isActive = false;

  /// Kullanıcı yürüyüşü manuel olarak duraklattı mı?
  bool isPaused = false;

  /// Duraklatmalar hariç hareket/kayıt süresi.
  int movingDurationSeconds = 0;

  /// Son güvenli veritabanı kaydının zamanı.
  DateTime? lastCheckpointAt;

  List<RoutePoint> points = [];

  @ignore
  int get durationSeconds {
    if (movingDurationSeconds > 0) {
      return movingDurationSeconds;
    }
    if (endTime == null) {
      return 0;
    }
    return endTime!.difference(startTime).inSeconds;
  }

  @ignore
  String get displayTitle {
    if (title != null && title!.trim().isNotEmpty) return title!;
    final h = startTime.hour;
    if (h >= 5 && h < 11) return t('Sabah Yürüyüşü');
    if (h >= 11 && h < 16) return t('Öğle Yürüyüşü');
    if (h >= 16 && h < 21) return t('Akşam Yürüyüşü');
    return t('Gece Yürüyüşü');
  }

  @ignore
  String get paceFormatted {
    if (distanceMeters <= 0 || durationSeconds <= 0) return '-';
    final paceSecPerKm = (durationSeconds / (distanceMeters / 1000)).round();
    final m = paceSecPerKm ~/ 60;
    final s = paceSecPerKm % 60;
    return "$m'${s.toString().padLeft(2, '0')}\"/km";
  }

  @ignore
  double get averageSpeedKmh {
    if (distanceMeters <= 0 || durationSeconds <= 0) {
      return 0;
    }

    return (distanceMeters / durationSeconds) * 3.6;
  }

  @ignore
  String get averageSpeedFormatted {
    if (averageSpeedKmh <= 0) return '-';
    return t('{v} km/sa', {'v': formatDecimal(averageSpeedKmh, 1)});
  }

  @ignore
  double get caloriesEstimated {
    final km = distanceMeters / 1000;
    return (km * 55) + (elevationGainMeters * 0.1);
  }
}

@embedded
class RoutePoint {
  double lat = 0;
  double lng = 0;
  double altitude = 0;
  double altitudeAccuracy = 0;
  DateTime? time;
  int movingSeconds = 0;
  bool startsNewSegment = false;

  RoutePoint();

  RoutePoint.of(
    this.lat,
    this.lng,
    this.time, [
    this.altitude = 0,
    this.altitudeAccuracy = 0,
    this.movingSeconds = 0,
    this.startsNewSegment = false,
  ]);
}
