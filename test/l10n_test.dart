import 'dart:io';

import 'package:fitwalk/l10n/en.dart';
import 'package:fitwalk/l10n/l10n.dart';
import 'package:fitwalk/shared/format.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Koddaki `t('...')` çağrılarının metinleri; yan yana yazılmış parçalar
/// ('a ' 'b') birleştirilir.
Set<String> _keysInCode() {
  final call = RegExp(
      r'''\bt\(\s*((?:(?:'(?:[^'\\]|\\.)*'|"(?:[^"\\]|\\.)*")\s*)+)[,)]''');
  final literal = RegExp(r'''^'((?:[^'\\]|\\.)*)'|^"((?:[^"\\]|\\.)*)"''');
  final keys = <String>{};
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'))
      .where((f) => !f.path.contains('l10n'));
  for (final f in files) {
    for (final m in call.allMatches(f.readAsStringSync())) {
      var rest = m.group(1)!.trim();
      final b = StringBuffer();
      while (rest.isNotEmpty) {
        final p = literal.firstMatch(rest)!;
        b.write((p.group(1) ?? p.group(2))!
            .replaceAll(r"\'", "'")
            .replaceAll(r'\"', '"')
            .replaceAll(r'\n', '\n'));
        rest = rest.substring(p.end).trim();
      }
      keys.add(b.toString());
    }
  }
  return keys;
}

void main() {
  test('koddaki her metnin İngilizcesi var', () {
    final keys = _keysInCode();
    expect(keys.length, greaterThan(150));
    final missing = keys.where((k) => !enStrings.containsKey(k)).toList();
    expect(missing, isEmpty, reason: 'en.dart içinde eksik: $missing');
  });

  test('yer tutucular iki dilde aynı', () {
    final holder = RegExp(r'\{\w+\}');
    for (final e in enStrings.entries) {
      final tr = holder.allMatches(e.key).map((m) => m[0]).toSet();
      final en = holder.allMatches(e.value).map((m) => m[0]).toSet();
      expect(en, tr, reason: e.key);
    }
  });

  test('dil seçimi telefonun diline ve ayara uyar', () {
    expect(L10n.englishFor(AppLanguage.system, const Locale('tr', 'TR')), false);
    expect(L10n.englishFor(AppLanguage.system, const Locale('de', 'DE')), true);
    expect(L10n.englishFor(AppLanguage.tr, const Locale('en', 'US')), false);
    expect(L10n.englishFor(AppLanguage.en, const Locale('tr', 'TR')), true);
  });

  test('t() yer tutucuyu doldurur, çevirisi olmayanı olduğu gibi bırakır', () {
    L10n.english = true;
    expect(t('Hedef: {n} adım', {'n': '8,000'}), 'Goal: 8,000 steps');
    expect(t('Sahil turu'), 'Sahil turu');
    L10n.english = false;
    expect(t('Hedef: {n} adım', {'n': '8.000'}), 'Hedef: 8.000 adım');
  });

  test('sayı ve yüzde dile göre biçimlenir', () {
    L10n.english = false;
    expect(formatPercent(78), '%78');
    expect(formatDecimal(3.52, 2), '3,52');
    L10n.english = true;
    expect(formatPercent(78), '78%');
    expect(formatDecimal(3.52, 2), '3.52');
    L10n.english = false;
  });
}
