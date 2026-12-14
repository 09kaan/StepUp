import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'app_prefs.dart';
import 'l10n/l10n.dart';
import 'models/app_settings.dart';
import 'models/challenge.dart';
import 'models/challenge_template.dart';
import 'models/daily_activity.dart';
import 'models/walk_session.dart';
import 'services/home_widget_service.dart';
import 'services/notification_service.dart';
import 'services/settings_repository.dart';

/// Isar'a her yerden Riverpod ile erişacağız.
final isarProvider = Provider<Isar>((ref) {
  throw UnimplementedError('isarProvider main() içinde override edilmeli');
});

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr_TR', null);
  await initializeDateFormatting('en_US', null);

  final dir = await getApplicationDocumentsDirectory();
  final isar = await Isar.open(
    [
      DailyActivitySchema,
      WalkSessionSchema,
      ChallengeSchema,
      ChallengeTemplateSchema,
      AppSettingSchema,
    ],
    directory: dir.path,
  );

  final prefs = await AppPrefs.load(SettingsRepository(isar));
  // Bildirim metinleri runApp'ten önce kurulduğu için dil burada da seçilir.
  L10n.apply(prefs.language, WidgetsBinding.instance.platformDispatcher.locale);

  await NotificationService.instance.init();
  // Bildirim izni ilk açılışta değil, Bugün ekranı Sağlık iznini aldıktan sonra istenir.
  await NotificationService.instance.syncReminderWithTodayActivity(isar);

  await HomeWidgetService.init();

  runApp(
    ProviderScope(
      overrides: [
        isarProvider.overrideWithValue(isar),
        initialPrefsProvider.overrideWithValue(prefs),
      ],
      child: const WalkApp(),
    ),
  );
}
