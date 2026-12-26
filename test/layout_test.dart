import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manix/data/templates.dart';
import 'support.dart';

/// Any overflow throws, so opening each screen is the check.
void main() {
  setUpAll(loadFonts);
  for (final (name, size, text) in const [
    ('small phone', Size(320, 568), 1.0),
    ('small phone, large text', Size(320, 640), 1.6),
    ('phone, largest text', Size(390, 844), 2.4),
    ('phone on its side', Size(740, 360), 1.0),
    ('tablet', Size(1024, 1366), 1.2),
  ]) {
    appTest(name, (t) async {
      await openApp(t, '/', size: size, text: text, saved: null);
      await tapOn(t, find.text('Start'));
      final ws = space(t);
      final ids = <String>[];
      for (final i in [0, 1, 2, 3, 4, 5, 6]) {
        final p = templates[i];
        ids.add((await ws.start(p.prompt, kind: p.kind, material: p.material)).id);
      }
      go(t, '/task/${ids.last}');
      await step(t, 20);
      await finish(t);
      for (final r in [
        '/', '/tasks', '/templates', '/files', '/connections', '/colours', '/settings', '/computer', //
        '/task/${ids.first}', for (final id in ids) '/work/$id', '/task/none',
      ]) {
        go(t, r);
        await step(t, 4);
        expect(t.takeException(), isNull, reason: 'at $r');
        if (find.byType(Scrollable).evaluate().isEmpty) continue;
        for (final s in t.stateList<ScrollableState>(find.byType(Scrollable)).toList()) {
          if (s.position.hasContentDimensions && s.position.axis == Axis.vertical) s.position.jumpTo(s.position.maxScrollExtent);
        }
        await step(t, 2);
        expect(t.takeException(), isNull, reason: 'at $r, end');
      }
    });
  }
}
