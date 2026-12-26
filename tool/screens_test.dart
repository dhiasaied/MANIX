// Draws the screens to build/screens for visual review.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../test/support.dart';
import 'shots.dart';

void main() {
  setUpAll(loadFonts);

  appTest('welcome', (t) async {
    await openApp(t, '/', saved: null);
    await shoot(t, 'welcome');
  });

  appTest('home and thread', (t) async {
    final ws = await openApp(t, '/');
    await shoot(t, 'home');
    final task = await ws.start('Make a pitch deck about a repair café for my town');
    await t.pump(const Duration(milliseconds: 500));
    await openTask(t, task.id);
    await t.pump(const Duration(milliseconds: 3600));
    await step(t);
    await shoot(t, 'thread_live');
    await tapOn(t, find.byIcon(Icons.open_in_full_rounded));
    await step(t, 9);
    await shoot(t, 'live');
    await t.tapAt(const Offset(200, 20));
    await finish(t);
    await shoot(t, 'thread_done');
  });

  appTest('editors', (t) async {
    final ws = await openApp(t, '/');
    final ids = await make(t, ws, [0, 1, 2, 3, 4, 5]);
    await shoot(t, 'home_used');
    for (final (i, name) in const ['deck', 'site', 'sheet', 'poster', 'game', 'doc'].indexed) {
      go(t, '/work/${ids[i]}');
      await step(t);
      await shoot(t, name);
    }
    for (final (route, name) in const [
      ('/tasks', 'tasks'),
      ('/templates', 'templates'),
      ('/files', 'files'),
      ('/connections', 'connections'),
      ('/colours', 'colours'),
      ('/settings', 'settings'),
      ('/computer', 'computer'),
    ]) {
      go(t, route);
      await step(t);
      await shoot(t, name);
    }
  });
}
