import 'package:apple_maps_flutter/apple_maps_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../shared/format.dart';
import '../../theme/app_theme.dart';
import 'walk_detail_screen.dart';
import 'walk_history_screen.dart';
import 'walk_tracking_controller.dart';

class WalkTrackingScreen extends ConsumerStatefulWidget {
  const WalkTrackingScreen({super.key});

  @override
  ConsumerState<WalkTrackingScreen> createState() => _WalkTrackingScreenState();
}

class _WalkTrackingScreenState extends ConsumerState<WalkTrackingScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    if (lifecycleState == AppLifecycleState.inactive ||
        lifecycleState == AppLifecycleState.paused ||
        lifecycleState == AppLifecycleState.detached) {
      ref.read(walkTrackingControllerProvider.notifier).checkpoint();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(walkTrackingControllerProvider);
    final controller = ref.read(walkTrackingControllerProvider.notifier);

    // controller'daki latlong2 noktalarını Apple Maps LatLng'ine çevir
    final mapPoints = state.points
        .map((p) => LatLng(p.latitude, p.longitude))
        .toList();

    final mapSegments = state.routeSegments
        .map((segment) =>
            segment.map((p) => LatLng(p.latitude, p.longitude)).toList())
        .toList();

    final paceFormatted =
        formatPace(state.distanceMeters, state.elapsed.inSeconds);

    final gradeText = state.isPaused || !state.hasRecentGrade
        ? '-'
        : formatPercent(formatDecimal(state.currentGradePercent, 1));

    final center = mapPoints.isNotEmpty
        ? mapPoints.last
        : const LatLng(41.0082, 28.9784);

    return Scaffold(
      appBar: AppBar(
        title: Text(t('Yürüyüş')),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: t('Geçmiş'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const WalkHistoryScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(28)),
              child: Stack(
                children: [
                  AppleMap(
                    initialCameraPosition:
                        CameraPosition(target: center, zoom: 16),
                    myLocationEnabled: true,
                    trackingMode: state.isTracking
                        ? TrackingMode.follow
                        : TrackingMode.none,
                    polylines: {
                      for (var i = 0; i < mapSegments.length; i++)
                        if (mapSegments[i].length >= 2)
                          Polyline(
                            polylineId: PolylineId('route_$i'),
                            points: mapSegments[i],
                            color: Colors.blue,
                            width: 5,
                          ),
                    },
                  ),
                  if (state.isPaused && !state.hasRecoveredSession)
                    Positioned(
                      top: 16,
                      left: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: state.isAutoPaused
                              ? Colors.amber.shade900
                              : Colors.orange.shade800,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              state.isAutoPaused
                                  ? Icons.motion_photos_paused
                                  : Icons.pause,
                              color: Colors.white,
                              size: 16,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              state.isAutoPaused
                                  ? t('Otomatik Duraklatıldı')
                                  : t('Duraklatıldı'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (!state.hasGpsSignal && state.isTracking && !state.isPaused)
                    Positioned(
                      top: 16,
                      left: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.red.shade700,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.gps_off,
                              color: Colors.white,
                              size: 16,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              t('GPS Sinyali Zayıf'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (state.hasRecoveredSession) ...[
                  Card(
                    color: AppColors.dark
                        ? Colors.orange.shade900.withValues(alpha: 0.25)
                        : Colors.orange.shade50,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: Colors.orange.shade200),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.restore, color: Colors.orange),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  t('Yarım kalan yürüyüş bulundu'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${formatDecimal(state.distanceMeters / 1000, 2)} km'
                            ' • ${formatDuration(state.elapsed.inSeconds)} • '
                            '${t('{n} GPS noktası', {'n': state.points.length})}',
                            style: TextStyle(
                              color: AppColors.dark
                                  ? Colors.orange.shade200
                                  : Colors.orange.shade900,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: TextButton(
                                  onPressed: controller.discardRecoveredWalk,
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.red.shade700,
                                  ),
                                  child: Text(t('Sil')),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () async {
                                    final session = await controller.stop();
                                    if (context.mounted && session != null) {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              WalkDetailScreen(session: session),
                                        ),
                                      );
                                    }
                                  },
                                  child: Text(t('Bitir')),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: FilledButton(
                                  onPressed: controller.resume,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.brand,
                                  ),
                                  child: Text(t('Devam Et')),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (state.error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      state.error!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: _WalkStat(
                        value: formatDecimal(state.distanceMeters / 1000, 2),
                        unit: 'km',
                        label: t('Mesafe'),
                      ),
                    ),
                    Expanded(
                      child: _WalkStat(
                        value: formatStopwatch(state.elapsed),
                        label: t('Süre'),
                      ),
                    ),
                    Expanded(
                      child: _WalkStat(
                        value: paceFormatted,
                        label: t('Tempo'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '${t('Tırmanış')} ${state.elevationGainMeters.toStringAsFixed(0)} m'
                  '  ·  ${t('Eğim')} $gradeText',
                  style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                ),
                const SizedBox(height: 18),
                if (!state.hasRecoveredSession)
                  if (state.isTracking || state.isPaused)
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 56,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                if (state.isPaused) {
                                  controller.resume();
                                } else {
                                  controller.pause();
                                }
                              },
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(28),
                                ),
                                side: BorderSide(
                                  color: state.isPaused
                                      ? AppColors.brand
                                      : Colors.orange.shade700,
                                  width: 2,
                                ),
                              ),
                              icon: Icon(
                                state.isPaused
                                    ? Icons.play_arrow
                                    : Icons.pause,
                                color: state.isPaused
                                    ? AppColors.brand
                                    : Colors.orange.shade700,
                              ),
                              label: Text(
                                state.isPaused ? t('Devam Et') : t('Duraklat'),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: state.isPaused
                                      ? AppColors.brand
                                      : Colors.orange.shade700,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 56,
                            child: FilledButton.icon(
                              onPressed: () async {
                                final session = await controller.stop();
                                if (context.mounted && session != null) {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          WalkDetailScreen(session: session),
                                    ),
                                  );
                                }
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.red.shade600,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(28),
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              icon: const Icon(Icons.stop),
                              label: Text(t('Bitir')),
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.brand,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: controller.start,
                        icon: const Icon(Icons.play_arrow),
                        label: Text(t('Yürüyüşü Başlat')),
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WalkStat extends StatelessWidget {
  final String value;
  final String? unit;
  final String label;

  const _WalkStat({required this.value, required this.label, this.unit});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text.rich(
            TextSpan(
              text: value,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
              children: [
                if (unit != null)
                  TextSpan(
                    text: ' $unit',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(fontSize: 13, color: AppColors.textMuted),
        ),
      ],
    );
  }
}
