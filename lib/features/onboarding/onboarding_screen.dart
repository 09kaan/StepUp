import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app_prefs.dart';
import '../../l10n/l10n.dart';
import '../../services/settings_repository.dart';
import '../../theme/app_theme.dart';
import '../dashboard/dashboard_controller.dart';
import '../settings/settings_widgets.dart';

/// İlk açılışta dört kısa sayfa: tanışma, hedef, hatırlatma, Sağlık izni.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pages = PageController();
  int _page = 0;
  int _goal = 6000;
  bool _reminderOn = true;
  int _reminderMinute = ReminderSettings.defaultMinuteOfDay;
  bool _saving = false;

  static const _pageCount = 4;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  /// 1.0'dan güncelleyenin hedefi ve saati kaybolmasın.
  Future<void> _loadSaved() async {
    final repo = ref.read(settingsRepoProvider);
    final goal = await repo.stepGoal();
    final reminder = await repo.reminder();
    if (!mounted) return;
    setState(() {
      _goal = goal;
      _reminderOn = reminder.enabled;
      _reminderMinute = reminder.minuteOfDay;
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    setState(() => _saving = true);
    final repo = ref.read(settingsRepoProvider);
    await repo.setStepGoal(_goal);
    await repo.setReminder(enabled: _reminderOn, minuteOfDay: _reminderMinute);
    await ref.read(appPrefsProvider.notifier).finishOnboarding();
  }

  void _next() {
    if (_page == _pageCount - 1) {
      _finish();
      return;
    }
    _pages.nextPage(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final last = _page == _pageCount - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: Visibility(
                  visible: !last,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: TextButton(
                    onPressed: () => _pages.animateToPage(
                      _pageCount - 1,
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                    ),
                    child: Text(t('Atla')),
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (p) => setState(() => _page = p),
                children: [
                  _Page(
                    icon: Icons.directions_walk,
                    title: t("Yürüyelim'e hoş geldin"),
                    body: t('Adımlarını say, yürüyüşlerini haritada kaydet, '
                        'her gün biraz daha hareket et.'),
                  ),
                  _Page(
                    icon: Icons.flag,
                    title: t('Günlük hedefini seç'),
                    body: t("İstediğin zaman Bugün ekranında halkaya dokunarak "
                        "değiştirebilirsin."),
                    child: GoalPicker(
                      value: _goal,
                      onChanged: (v) => setState(() => _goal = v),
                    ),
                  ),
                  _Page(
                    icon: Icons.notifications_active,
                    title: t('Hatırlatma'),
                    body: t('O gün hedefini tutturmadıysan ve yürümediysen '
                        'seçtiğin saatte bir kez hatırlatırız.'),
                    child: _ReminderCard(
                      enabled: _reminderOn,
                      minuteOfDay: _reminderMinute,
                      onEnabled: (v) => setState(() => _reminderOn = v),
                      onTime: (m) => setState(() => _reminderMinute = m),
                    ),
                  ),
                  _Page(
                    icon: Icons.favorite,
                    title: t('Adımların Sağlık uygulamasından gelir'),
                    body: t('Birazdan Apple Sağlık izni istenecek. Yürüyelim '
                        'adım, mesafe ve kaloriyi yalnız okur; verilerin '
                        'telefonunda kalır.'),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _pageCount; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _page ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page ? AppColors.brand : AppColors.track,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton(
                  onPressed: _saving ? null : _next,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.brand,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                    textStyle: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  child: Text(last ? t('Başla') : t('İleri')),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Page extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final Widget? child;

  const _Page({
    required this.icon,
    required this.title,
    required this.body,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        children: [
          const SizedBox(height: 32),
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: AppColors.brand.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 48, color: AppColors.brandOnSurface),
          ),
          const SizedBox(height: 28),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: AppColors.textMuted),
          ),
          if (child != null) ...[
            const SizedBox(height: 32),
            child!,
          ],
        ],
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  final bool enabled;
  final int minuteOfDay;
  final ValueChanged<bool> onEnabled;
  final ValueChanged<int> onTime;

  const _ReminderCard({
    required this.enabled,
    required this.minuteOfDay,
    required this.onEnabled,
    required this.onTime,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          SwitchListTile(
            title: Text(t('Günlük hatırlatma')),
            value: enabled,
            onChanged: onEnabled,
          ),
          ListTile(
            enabled: enabled,
            title: Text(t('Saat')),
            trailing: Text(
              formatClock(minuteOfDay),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            onTap: () async {
              final m = await pickReminderTime(context, minuteOfDay);
              if (m != null) onTime(m);
            },
          ),
        ],
      ),
    );
  }
}
