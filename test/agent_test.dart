import 'package:flutter_test/flutter_test.dart';
import 'package:manix/core/palette.dart';
import 'package:manix/data/brief_reader.dart';
import 'package:manix/data/connections.dart';
import 'package:manix/data/exporter.dart';
import 'package:manix/data/on_device_agent.dart';
import 'package:manix/data/sheet_math.dart';
import 'package:manix/data/templates.dart';
import 'package:manix/domain/agent.dart';
import 'package:manix/domain/capability.dart';
import 'package:manix/domain/work.dart';

const agent = OnDeviceAgent();
Future<Work> make(String prompt, {Capability? kind, String material = '', Depth depth = Depth.standard}) async =>
    (await agent.compose(Brief(prompt, material: material, kind: kind ?? agent.guess(prompt), depth: depth))).work;
Future<Outcome> tell(Work w, String t) => agent.revise(w, t);

void main() {
  test('every starter is understood as its own capability', () {
    for (final e in starters.entries) {
      for (final s in e.value) {
        expect(agent.guess(s), e.key, reason: s);
      }
    }
  });

  test('topics are read out of prompts', () {
    expect(topicOf('Create a pitch deck about solar kiosks for investors'), 'solar kiosks');
    expect(topicOf('Create 5 slides on how tides work for my class'), 'how tides work');
    expect(topicOf('Make a pitch deck about a repair café for my town', article: true), 'a repair café for my town');
    expect(topicOf('Make a budget for a camping trip: tent 320, food 140, fuel 90'), 'camping trip');
    expect(topicOf('Design a poster for Open Air Cinema: Friday 9 pm, bring a blanket'), 'Open Air Cinema');
    expect(topicOf(''), 'this idea');
  });

  test('a deck follows the number of parts and the depth', () async {
    expect((await make('Create 5 slides on tides') as TextWork).sections, hasLength(5));
    expect((await make('Create a deck on tides', depth: Depth.quick) as TextWork).sections, hasLength(4));
    expect((await make('Create a deck on tides', depth: Depth.deep) as TextWork).sections, hasLength(9));
  });

  test('listed points become sections', () async {
    final w = await make('Write a guide to bees covering hives, honey and swarms') as TextWork;
    expect(w.sections.take(3).map((s) => s.heading), ['Hives', 'Honey', 'Swarms']);
  });

  test('an attached outline is used word for word', () async {
    final w = await make('Create a deck', material: '# Title\nLead\n## One\n- a\n- b\n## Two\n- c') as TextWork;
    expect([w.title, w.lead, w.sections.length, w.sections.first.points], ['Title', 'Lead', 2, ['a', 'b']]);
  });

  test('spreadsheets: data, totals, sorting and formulas', () async {
    final w = await make('Make a table of sales', material: 'City;Units;Price\nTunis;3;1 250,50\nSfax;10;20') as SheetWork;
    final m = SheetMath(w);
    expect(w.rows.last, ['Total', '=SUM(B2:B3)', '']);
    expect(m.show(2, 1), '13');
    expect(m.number(0, 2), 1250.5);
    final sorted = sortSheet(w, 1, down: true);
    expect(sorted.rows.map((r) => r.first), ['Sfax', 'Tunis', 'Total']);

    final b = await make('Make a budget for a trip: tent 320, food 140') as SheetWork;
    expect(SheetMath(b).show(b.rows.length - 1, 3), '460');
    final up = sortSheet(b, 2);
    expect(up.rows.first, ['Food', '1', '140', '=B2*C2']);
    final more = (await tell(b, 'add row Fuel, 2, 45')).work as SheetWork;
    expect(SheetMath(more).show(more.rows.length - 1, 3), '550');
  });

  test('formula errors are shown, never thrown', () {
    SheetWork one(String f) => SheetWork('t', const ['A', 'B'], [[f, '4'], ['2', '']]);
    String show(String f) => SheetMath(one(f)).show(0, 0);
    expect(show('=(B2+A3)*2'), '12');
    expect(show('=-B2/8'), '-0.50');
    expect(show('=AVERAGE(B2:B3)'), '4');
    for (final bad in ['=A2', '=B2/0', '=Z9', '=SUM(', '=1+', '=B2 B3', '=']) {
      expect(show(bad), '#ERROR', reason: bad);
    }
  });

  test('quoted CSV survives a round trip', () {
    final t = readTable('Name,Note\n"Ben, A","says ""hi"""\n');
    expect(t[1], ['Ben, A', 'says "hi"']);
    expect(readTable(plainText(SheetWork('t', t.first, t.sublist(1)))), t);
  });

  test('revisions do what they say', () async {
    var w = await make('Create 4 slides on tides') as TextWork;
    w = (await tell(w, 'Add a slide about safety')).work as TextWork;
    expect(w.sections.last.heading, 'Safety');
    w = (await tell(w, 'move slide 6 to 2')).work as TextWork;
    expect(w.sections.first.heading, 'Safety');
    w = (await tell(w, 'delete slide 2')).work as TextWork;
    expect(w.sections, hasLength(4));
    expect((await tell(w, 'delete slide 1')).work, same(w));
    expect((await tell(w, 'change the title to Sea levels')).work.title, 'Sea levels');
    final n = w.sections.first.points.length;
    expect(((await tell(w, 'make it shorter')).work as TextWork).sections.first.points, hasLength(n - 1));
    expect(((await tell(w, 'use the paper style')).work as TextWork).style, 1);
    expect(((await tell(w, 'Mention my aunt')).work as TextWork).sections.last.points, ['Mention my aunt']);
  });

  test('games and posters follow the prompt', () async {
    final g = await make('Make a game about a diver collecting 12 pearls') as GameWork;
    expect((g.world, g.goal, g.title), (GameWorld.sea, 12, 'Diver'));
    expect(((await tell(g, 'harder please')).work as GameWork).hazards, g.hazards + 1);
    final p = await make('Design a poster for Winter Market') as PosterWork;
    final next = (await tell(p, 'change the headline to Spring Fair')).work as PosterWork;
    expect(plainText(next), 'Spring\nFair');
  });

  test('poster words stay on the paper for any headline', () {
    for (final h in ['Go', 'Open Air Cinema', 'Extraordinarily Long Words Everywhere Tonight', 'A very long headline about many small things in town']) {
      for (var l = 0; l < 3; l++) {
        for (final i in OnDeviceAgent.posterFor(h, const ['One line', 'Two', 'Three', 'Four'], layout: l).items) {
          if (i.shape != PosterShape.text) continue;
          final lines = i.text.split('\n');
          expect(i.y + i.size * lines.length, lessThan(PosterWork.ratio), reason: '$h $l');
        }
      }
    }
  });

  test('every template composes, saves, exports and links', () async {
    for (final t in templates) {
      final w = await make(t.prompt, kind: t.kind, material: t.material);
      expect(w.kind, t.kind);
      expect(Work.fromJson(w.toJson()).toJson(), w.toJson());
      final e = exportWork(w, Palette.mulberry);
      expect(e.text, isNotEmpty);
      expect(e.name, matches(r'^[a-z0-9-]+\.(html|md|csv|svg|json)$'));
      for (final c in Connection.values) {
        expect(c.compose(w.title, plainText(w)).toString().length, lessThan(9000));
      }
    }
  });

  test('exports escape markup', () async {
    final w = await make('Create a website', material: '# <script>x</script>\n## A & B\n- "q"');
    final html = exportWork(w, Palette.mulberry).text;
    expect(html, isNot(contains('<script>')));
    expect(html, contains('A &amp; B'));
  });

  test('odd prompts never crash any capability', () async {
    for (final p in ['?', 'a', '😀', '....', 'make', 'the the the', 'add: x', 'Make a poster:', '# ', 'x' * 500, 'اكتب خطة']) {
      for (final k in Capability.values) {
        final w = await make(p, kind: k);
        expect(w.title, isNotEmpty);
        for (final r in ['', '?', 'delete', 'move slide 99 to 0', 'sort by', 'x' * 300]) {
          await tell(w, r);
        }
      }
    }
  });
}
