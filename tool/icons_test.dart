// Redraws the launcher icons for Android, iOS and the web from the mark.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manix/core/palette.dart';
import 'package:manix/widgets/logo.dart';

Future<void> draw(String path, int px, {double share = .62}) async {
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec)..drawColor(Palette.mulberry.main, BlendMode.src);
  final s = px * share;
  canvas.translate((px - s) / 2, (px - s) / 2);
  ThreadPainter(thread: const Color(0xFFFEFDFE), dot: Palette.mulberry.spark).paint(canvas, Size.square(s));
  final img = await rec.endRecording().toImage(px, px);
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(data!.buffer.asUint8List());
}

void main() {
  test('icons', () async {
    for (final (d, px) in const [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)]) {
      await draw('android/app/src/main/res/mipmap-$d/ic_launcher.png', px);
    }
    const ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
    final list = jsonDecode(File('$ios/Contents.json').readAsStringSync())['images'] as List;
    for (final i in list) {
      final size = double.parse((i['size'] as String).split('x').first);
      final scale = int.parse((i['scale'] as String).replaceAll('x', ''));
      await draw('$ios/${i['filename']}', (size * scale).round());
    }
    for (final px in [192, 512]) {
      await draw('web/icons/Icon-$px.png', px);
      await draw('web/icons/Icon-maskable-$px.png', px, share: .5);
    }
    await draw('web/favicon.png', 32, share: .8);
  });
}
