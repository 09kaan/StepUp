import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_prefs.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/walk/walk_history_screen.dart';
import 'features/walk/walk_tracking_screen.dart';
import 'l10n/l10n.dart';
import 'theme/app_theme.dart';

class WalkApp extends ConsumerWidget {
  const WalkApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(appPrefsProvider);
    final device = WidgetsBinding.instance.platformDispatcher.locale;
    L10n.apply(prefs.language, device);

    return MaterialApp(
      title: L10n.english ? 'Strideday' : 'Yürüyelim',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: prefs.themeMode,
      locale: L10n.locale,
      supportedLocales: const [Locale('tr'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => _Restyle(
        brightness: Theme.of(context).brightness,
        english: L10n.english,
        child: child!,
      ),
      home: prefs.onboardingDone ? const RootScreen() : const OnboardingScreen(),
    );
  }
}

/// Tema ya da dil değişince renkleri günceller ve bütün ağacı yeniden çizer;
/// sabit (const) widget'lar da yeni renk ve metni alır, açık sayfalar kapanmaz.
class _Restyle extends StatefulWidget {
  final Brightness brightness;
  final bool english;
  final Widget child;

  const _Restyle({
    required this.brightness,
    required this.english,
    required this.child,
  });

  @override
  State<_Restyle> createState() => _RestyleState();
}

class _RestyleState extends State<_Restyle> {
  @override
  void didUpdateWidget(_Restyle old) {
    super.didUpdateWidget(old);
    if (old.brightness != widget.brightness || old.english != widget.english) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        void rebuild(Element e) {
          e.markNeedsBuild();
          e.visitChildren(rebuild);
        }

        (context as Element).visitChildren(rebuild);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    AppColors.apply(widget.brightness);
    return widget.child;
  }
}

class RootScreen extends ConsumerWidget {
  const RootScreen({super.key});

  static const _screens = [
    DashboardScreen(),
    WalkTrackingScreen(),
    WalkHistoryScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(rootTabProvider);
    return Scaffold(
      body: _screens[index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) =>
            ref.read(rootTabProvider.notifier).state = i,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.today_outlined),
            selectedIcon: const Icon(Icons.today),
            label: t('Bugün'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.directions_walk_outlined),
            selectedIcon: const Icon(Icons.directions_walk),
            label: t('Yürüyüş'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.history_outlined),
            selectedIcon: const Icon(Icons.history),
            label: t('Geçmiş'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: t('Profil'),
          ),
        ],
      ),
    );
  }
}
