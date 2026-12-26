import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:manix/core/palette.dart';
import 'package:manix/domain/capability.dart';
import 'package:manix/domain/game_engine.dart';
import 'package:manix/domain/schedule.dart';
import 'package:manix/domain/work.dart';

void main() {
  test('text stays readable with any palette', () {
    final r = math.Random(4);
    Color any() => Color(0xFF000000 | r.nextInt(0x1000000));
    const edge = [Color(0xFFFFFFFF), Color(0xFF000000), Color(0xFFFFFF00), Color(0xFF808080)];
    final sets = [
      ...Palette.presets,
      for (final a in edge) for (final b in edge) Palette(name: '', main: a, spark: b, ground: a),
      for (var i = 0; i < 250; i++) Palette(name: '', main: any(), spark: any(), ground: any()),
    ];
    for (final p in sets) {
      for (final dark in [false, true]) {
        final c = MxColors.from(p, dark: dark);
        void ok(Color a, Color b, String what) => expect(contrast(a, b), greaterThanOrEqualTo(4.45), reason: '$what ${p.encode()} dark:$dark');
        for (final bg in [c.ground, c.surface, c.sunken]) {
          ok(c.ink, bg, 'ink');
          ok(c.inkSoft, bg, 'inkSoft');
        }
        ok(c.mainText, c.ground, 'mainText');
        ok(c.mainText, c.surface, 'mainText on surface');
        ok(c.onMain, c.main, 'onMain');
        ok(c.onSpark, c.spark, 'onSpark');
        for (final k in Capability.values) {
          ok(c.onTag(k), c.tag(k), 'tag ${k.name}');
        }
      }
    }
  });

  test('colour codes round trip and reject nonsense', () {
    for (final p in Palette.presets) {
      expect(Palette.decode(p.encode())!.sameColors(p), isTrue);
    }
    expect(Palette.decode('#6a1b4d, #cbe36a, #f3f1f4')!.sameColors(Palette.mulberry), isTrue);
    expect(Palette.decode('red-green-blue'), isNull);
    expect(Palette.decode('6A1B4D'), isNull);
  });

  test('schedules fall due once, also after a gap', () {
    final monday = DateTime(2026, 12, 28, 7);
    var s = Schedule(id: 'a', prompt: 'x', kind: Capability.docs, repeat: Repeat.weekdays, minute: 8 * 60, since: monday);
    expect(s.isDue(monday), isFalse);
    expect(s.isDue(DateTime(2026, 12, 28, 8)), isTrue);
    s = s.copyWith(lastRun: DateTime(2026, 12, 28, 8));
    expect(s.isDue(DateTime(2026, 12, 28, 20)), isFalse);
    expect(s.isDue(DateTime(2026, 12, 31, 9)), isTrue);
    s = s.copyWith(lastRun: DateTime(2027, 1, 1, 8, 1));
    expect(s.isDue(DateTime(2027, 1, 3, 12)), isFalse, reason: 'Sunday');
    expect(s.next(DateTime(2027, 1, 2)), DateTime(2027, 1, 4, 8));
    expect(s.copyWith(on: false).isDue(DateTime(2027, 1, 9)), isFalse);
  });

  test('a player who heads for the prize can win every world', () {
    for (final world in GameWorld.values) {
      var wins = 0;
      for (var seed = 0; seed < 12; seed++) {
        final g = GameEngine(GameWork('t', world: world), seed: seed)..begin();
        while (g.state == GameState.playing && g.time < 180) {
          final near = [...g.prizes]..sort((a, b) => (a - g.player).distance.compareTo((b - g.player).distance));
          var go = near.first - g.player;
          go = go / math.max(1, go.distance);
          for (final h in g.hazards) {
            final away = g.player - h.at;
            if (away.distance < 17) go += away / away.distance * (17 / away.distance);
          }
          g.step(1 / 60, go.distance > 1 ? go / go.distance : go);
        }
        if (g.state == GameState.won) wins++;
      }
      expect(wins, greaterThan(6), reason: world.name);
    }
  });

  test('three hits end the game', () {
    final g = GameEngine(const GameWork('t', hazards: 9, speed: 2), seed: 1)..begin();
    for (var i = 0; i < 60 * 240 && g.state == GameState.playing; i++) {
      g.step(1 / 60, Offset.zero);
    }
    expect((g.state, g.lives), (GameState.lost, 0));
  });
}
