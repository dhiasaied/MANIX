import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manix/core/palette.dart';
import 'package:manix/core/theme.dart';
import 'package:manix/data/templates.dart';
import 'package:manix/domain/capability.dart';
import 'package:manix/domain/schedule.dart';
import 'package:manix/domain/task.dart';
import 'package:manix/domain/work.dart';
import 'package:manix/features/colours_screen.dart';
import 'package:manix/widgets/composer.dart';
import 'package:manix/widgets/game_view.dart';
import 'package:manix/widgets/poster_view.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support.dart';

void main() {
  setUpAll(loadFonts);
  RunState state(WidgetTester t, String id) => space(t).task(id)!.state(t.binding.clock.now());
  Finder field() => find.descendant(of: find.byType(Composer), matching: find.byType(TextField));

  appTest('first visit, then a task from prompt to finished deck', (t) async {
    await openApp(t, '/', saved: null, calm: false);
    await step(t, 25);
    await t.enterText(find.byType(TextField), 'Lina');
    await tapOn(t, find.text('Start'));
    expect(find.text('Lina, what should I take off your hands?'), findsOneWidget);
    await t.enterText(field(), 'Create 4 slides on tides');
    await t.pump();
    await tapOn(t, find.byTooltip('Send'));
    expect(find.text('Read the brief'), findsWidgets);
    final id = space(t).tasks.single.id;
    expect(state(t, id), RunState.working);
    await finish(t);
    expect(state(t, id), RunState.done);
    await tapOn(t, find.text('Open'));
    expect(find.textContaining('1 of 5'), findsOneWidget);
    await tapOn(t, find.byTooltip('Add slide'));
    expect(find.textContaining('2 of 6'), findsOneWidget);
    await tapOn(t, find.byTooltip('Undo'));
    expect((space(t).task(id)!.work! as TextWork).sections, hasLength(4));
    await tapOn(t, find.byTooltip('Redo'));
    expect((space(t).task(id)!.work! as TextWork).sections, hasLength(5));
  });

  appTest('notes while working, stop, restart, revise and restore', (t) async {
    final ws = await openApp(t, '/');
    final task = await ws.start('Create a deck on tides');
    await openTask(t, task.id);
    await step(t);
    await t.enterText(field(), 'Use 3 slides');
    await t.pump();
    await tapOn(t, find.byTooltip('Send'));
    expect(ws.task(task.id)!.lastRun.plan.map((p) => p.title), contains('Take in your note'));
    await tapOn(t, find.byTooltip('Stop'));
    expect(state(t, task.id), RunState.stopped);
    await finish(t);
    expect(ws.task(task.id)!.work, isNull);
    await tapOn(t, find.text('Start again'));
    await finish(t);
    expect((ws.task(task.id)!.work! as TextWork).sections, hasLength(3));
    await t.enterText(field(), 'Add a slide about safety');
    await t.pump();
    await tapOn(t, find.byTooltip('Send'));
    await finish(t);
    expect((ws.task(task.id)!.work! as TextWork).sections, hasLength(4));
    await tapOn(t, find.text('Restore'));
    expect((ws.task(task.id)!.work! as TextWork).sections, hasLength(3));
  });

  appTest('work goes on while the app is closed', (t) async {
    final ws = await openApp(t, '/');
    final task = await ws.start('Write a plan for a fair');
    await t.pump(const Duration(milliseconds: 300));
    final saved = (await SharedPreferences.getInstance()).getString('manix.workspace')!;
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(minutes: 5));
    final again = await openApp(t, '/files', saved: saved);
    expect(again.task(task.id)!.work, isNotNull);
    expect(find.text('Street fair'), findsNothing);
    expect(find.text('Fair'), findsWidgets);
  });

  for (final calm in [true, false]) {
    appTest('a finished task is announced for a moment, calm: $calm', (t) async {
      final ws = await openApp(t, '/templates', calm: calm);
      await ws.start('Write a plan for a fair');
      while (ws.running.isNotEmpty) {
        await t.pump(const Duration(milliseconds: 200));
      }
      await step(t);
      expect(find.text('Fair is ready'), findsOneWidget);
      await step(t, 60);
      expect(find.text('Fair is ready'), findsNothing);
    });
  }

  appTest('a schedule starts by itself', (t) async {
    final ws = await openApp(t, '/tasks');
    final now = ws.clock();
    final at = now.add(const Duration(minutes: 2));
    ws.addSchedule('Write the update', Capability.docs, Repeat.daily, at.hour * 60 + at.minute, 1);
    await t.pump(const Duration(minutes: 1));
    expect(ws.tasks, isEmpty);
    await t.pump(const Duration(minutes: 2));
    expect(ws.tasks, hasLength(1));
    await tapOn(t, find.text('Scheduled'));
    expect(find.text('Write the update'), findsOneWidget);
    await tapOn(t, find.byTooltip('Delete schedule'));
    expect(ws.schedules, isEmpty);
  });

  appTest('colours change everywhere and are remembered', (t) async {
    await openApp(t, '/colours');
    MxColors now() => t.element(find.byType(Scaffold).last).mx;
    await tapOn(t, find.text('Fjord'));
    expect(hexOf(now().main), '14506B');
    await tapOn(t, find.text('Spark'));
    await t.enterText(find.byType(TextField), 'FF8800');
    await step(t);
    expect(hexOf(now().spark), 'FF8800');
    final wheel = find.byType(ColourWheel);
    await t.ensureVisible(wheel);
    await step(t);
    await t.tapAt(t.getTopLeft(wheel) + const Offset(200, 60));
    await step(t);
    expect(hexOf(now().spark), isNot('FF8800'));
    await tapOn(t, find.text('Dark'));
    expect(Theme.of(t.element(find.byType(Scaffold).last)).brightness, Brightness.dark);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('manix.palette'), startsWith('My colours|14506B-'));
    expect(prefs.getString('manix.mode'), 'dark');
    go(t, '/');
    await step(t);
    expect(hexOf(now().spark), isNot(hexOf(Palette.mulberry.spark)));
  });

  Future<String> piece(WidgetTester t, int template) async {
    final p = templates[template];
    final task = await space(t).start(p.prompt, kind: p.kind, material: p.material);
    await finish(t);
    go(t, '/work/${task.id}');
    await step(t);
    return task.id;
  }

  appTest('spreadsheet cells, formulas and sorting', (t) async {
    final ws = await openApp(t, '/');
    final id = await piece(t, 2);
    SheetWork sheet() => ws.task(id)!.work! as SheetWork;
    await tapOn(t, find.text('145'));
    await t.enterText(find.byType(TextField), '100');
    await tapOn(t, find.byTooltip('Set cell'));
    expect(sheet().rows[1][2], '100');
    expect(find.text('300'), findsWidgets);
    await tapOn(t, find.text('Item'));
    await tapOn(t, find.text('Sort lowest first'));
    expect(sheet().rows.first.first, 'Bike hire');
    expect(sheet().rows.last.first, 'Total');
  });

  appTest('poster layers can be dragged, recoloured and undone in one step', (t) async {
    final ws = await openApp(t, '/');
    final id = await piece(t, 3);
    PosterWork poster() => ws.task(id)!.work! as PosterWork;
    final before = poster();
    final title = find.descendant(of: find.byType(PosterView), matching: find.byType(Text)).first;
    await t.drag(title, const Offset(40, 60));
    await step(t);
    expect(poster().items[2].y, greaterThan(before.items[2].y + .05));
    await tapOn(t, find.byTooltip('Undo'));
    expect(poster().toJson(), before.toJson());
    await t.tapAt(const Offset(195, 62));
    await step(t);
    await tapOn(t, find.text('Disc'));
    expect(poster().items, hasLength(before.items.length + 1));
    await tapOn(t, find.byTooltip('Delete layer'));
    expect(poster().items, hasLength(before.items.length));
  });

  appTest('the game plays and the stick steers', (t) async {
    await openApp(t, '/');
    await piece(t, 4);
    await tapOn(t, find.text('Play').last);
    final engine = t.state<GameViewState>(find.byType(GameView)).engine;
    final x = engine.player.dx;
    final stick = find.bySemanticsLabel('Joystick');
    final g = await t.startGesture(t.getCenter(stick) + const Offset(50, 0));
    await step(t);
    expect(engine.player.dx, greaterThan(x));
    await g.up();
  });

  appTest('website and document views, parts and code', (t) async {
    final ws = await openApp(t, '/');
    final id = await piece(t, 1);
    await tapOn(t, find.text('Desktop'));
    await tapOn(t, find.text('HTML'));
    expect(find.textContaining('<!DOCTYPE html>'), findsOneWidget);
    await t.drag(find.text('HTML'), const Offset(-200, 0));
    await tapOn(t, find.text('Parts'));
    await tapOn(t, find.byTooltip('Delete Visit'));
    expect((ws.task(id)!.work! as TextWork).sections, hasLength(3));
    await tapOn(t, find.text('Learn at the wheel'));
    await t.enterText(find.byType(TextField).first, 'Classes');
    await tapOn(t, find.text('Save'));
    expect((ws.task(id)!.work! as TextWork).sections[1].heading, 'Classes');
  });

  appTest('sharing copies the file and lists chosen connections', (t) async {
    String? copied;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
      if (c.method == 'Clipboard.setData') copied = (c.arguments as Map)['text'] as String;
      return null;
    });
    final ws = await openApp(t, '/connections');
    await tapOn(t, find.text('WhatsApp'));
    expect(ws.links, hasLength(2));
    await piece(t, 2);
    await tapOn(t, find.byTooltip('Share'));
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(find.text('Reddit'), findsNothing);
    await tapOn(t, find.text('Copy file'));
    expect(copied, startsWith('Item,Quantity,Unit price,Amount\nTrain tickets,4,38,=B2*C2'));
  });

  appTest('the computer is driven by the trackpad', (t) async {
    await openApp(t, '/computer');
    final pad = find.byKey(const Key('trackpad'));
    // From the centre of the desk to the Calculator icon.
    for (var i = 0; i < 6; i++) {
      await t.timedDrag(pad, const Offset(-54, 0), const Duration(milliseconds: 200));
      await step(t, 1);
    }
    await step(t);
    await t.tap(pad);
    await step(t);
    expect(find.byIcon(Icons.close_rounded), findsOneWidget, reason: 'a window opened');
    final g = await t.startGesture(t.getCenter(find.text('Right')));
    await step(t, 1);
    await g.up();
    await step(t);
    expect(find.text('New wallpaper'), findsOneWidget);
  });

  appTest('removing a task can be undone, erasing starts over', (t) async {
    final ws = await openApp(t, '/tasks');
    await ws.start('Write a plan for a fair');
    await finish(t);
    await t.longPress(find.text('Fair'));
    await step(t);
    await tapOn(t, find.text('Remove'));
    expect(ws.tasks, isEmpty);
    await tapOn(t, find.text('Undo'));
    expect(ws.tasks, hasLength(1));
    go(t, '/settings');
    await step(t);
    await t.scrollUntilVisible(find.text('Erase everything'), 200, scrollable: find.byType(Scrollable).last);
    await tapOn(t, find.text('Erase everything'));
    await tapOn(t, find.text('Erase'));
    expect(find.text('Start'), findsOneWidget);
  });

  appTest('a damaged save opens a fresh app and keeps the old data', (t) async {
    await openApp(t, '/', saved: '{"tasks": 3}');
    expect(find.text('Start'), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getString('manix.workspace.unreadable'), '{"tasks": 3}');
  });
}
