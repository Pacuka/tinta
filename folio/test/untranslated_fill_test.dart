import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// `'some_key'.fill([...])` shows the raw key on screen: fill() only inserts
/// the values, the translation needs `.i18n` first.
void main() {
  test('every filled text key is translated first', () {
    final bad = <String>[];
    final pattern = RegExp(r'''(['"])[a-z]+(?:_[a-z0-9]+)+\1\s*\.fill\(''');
    for (final dir in ['lib', '../folio_mobile_ui/lib']) {
      for (final f in Directory(dir).listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        for (final m in pattern.allMatches(f.readAsStringSync())) {
          bad.add('${f.path}: ${m.group(0)}');
        }
      }
    }
    expect(bad, isEmpty);
  });
}
