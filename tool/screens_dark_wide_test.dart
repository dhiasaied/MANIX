// Draws the dark and wide layouts to build/screens for visual review.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../test/support.dart';
import 'shots.dart';

void main() {
  setUpAll(loadFonts);

  appTest('dark and wide', (t) async {
    var ws = await openApp(t, '/', mode: 'dark');
    final ids = await make(t, ws, [0, 2, 9]);
    await shoot(t, 'dark_home');
    go(t, '/task/${ids[0]}');
    await step(t);
    await shoot(t, 'dark_thread');
    go(t, '/colours');
    await step(t);
    await shoot(t, 'dark_colours');
    go(t, '/files');
    await step(t);
    await shoot(t, 'dark_files');
    ws = await openApp(t, '/', size: const Size(1180, 820));
    await make(t, ws, [0, 1, 3]);
    await shoot(t, 'wide_home');
    go(t, '/files');
    await step(t);
    await shoot(t, 'wide_files');
    go(t, '/colours');
    await step(t);
    await shoot(t, 'wide_colours');
  });
}
