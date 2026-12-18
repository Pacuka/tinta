import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/auto_backup.dart';

/// A [size]×[size] PNG of random pixels: it barely compresses, like a photo.
Future<String> _picture(int size) async {
  final rnd = Random(1);
  final pixels =
      Uint8List.fromList(List.generate(size * size * 4, (_) => rnd.nextInt(256)));
  final done = Completer<ui.Image>();
  ui.decodeImageFromPixels(
      pixels, size, size, ui.PixelFormat.rgba8888, done.complete);
  final image = await done.future;
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  return base64Encode(png!.buffer.asUint8List());
}

void main() {
  testWidgets('small picture is kept as it is', (tester) async {
    await tester.runAsync(() async {
      final p = await _picture(64);
      expect(await AutoBackup.shrinkPicture(p), p);
    });
  });

  testWidgets('big picture is scaled down instead of dropped', (tester) async {
    await tester.runAsync(() async {
      final p = await _picture(600);
      expect(p.length, greaterThan(200000));
      final small = await AutoBackup.shrinkPicture(p);
      expect(small, isNotEmpty);
      expect(small.length, lessThanOrEqualTo(200000));
    });
  });

  testWidgets('broken picture gives an empty one', (tester) async {
    await tester.runAsync(() async {
      expect(await AutoBackup.shrinkPicture('x' * 300000), '');
    });
  });
}
