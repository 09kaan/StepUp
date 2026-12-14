import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Ekran görüntülerini Codemagic'te `screenshots/` klasörüne yazar; testin
/// yakaladığı çizim hatalarını günlüğe basar.
Future<void> main() => integrationDriver(
      onScreenshot: (name, bytes, [args]) async {
        final file = File('screenshots/$name.png');
        await file.create(recursive: true);
        await file.writeAsBytes(bytes);
        return true;
      },
      responseDataCallback: (data) async {
        final errors = (data?['errors'] as List?) ?? const [];
        stdout.writeln('SHOT-ERRORS: ${errors.length}');
        for (var i = 0; i < errors.length; i++) {
          stdout.writeln('--- SHOT-ERROR ${i + 1} ---');
          stdout.writeln(errors[i]);
        }
      },
    );
