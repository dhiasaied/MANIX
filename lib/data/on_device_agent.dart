import 'dart:math' as math;
import '../domain/agent.dart';
import '../domain/capability.dart';
import '../domain/work.dart';
import 'brief_reader.dart';
import 'frameworks.dart';
import 'sheet_math.dart';

/// Works entirely on the phone. It structures what the person gives it: it
/// has no access to the web and never invents facts, so gaps are marked.
class OnDeviceAgent implements Agent {
  const OnDeviceAgent();

  @override
  Capability guess(String prompt) => guessCapability(prompt);

  // ---------------------------------------------------------------- planning

  @override
  List<PlanStep> plan(Brief b) {
    final topic = topicOf(b.prompt);
    final parts = b.kind.index == Capability.sheet.index ? 0 : (partsAsked(b.prompt) ?? b.depth.parts);
    final read = b.material.trim().isEmpty
        ? 'Topic: $topic'
        : 'Topic: $topic. ${b.material.trim().split('\n').length} lines attached.';
    final steps = <PlanStep>[
      PlanStep('Read the brief', read, Desk.reading, 1100),
      ...switch (b.kind) {
        Capability.slides => [
            PlanStep('Outline the story', 'One idea per slide', Desk.writing, 1900),
            PlanStep('Write the slides', 'Short points, facts left for you to add', Desk.writing, 2600),
            const PlanStep('Lay out the deck', 'Choosing a layout for each slide', Desk.layout, 1800),
          ],
        Capability.website => [
            const PlanStep('Plan the page', 'Order of sections and navigation', Desk.writing, 1700),
            const PlanStep('Write the copy', 'Opening line, sections and questions', Desk.writing, 2500),
            const PlanStep('Build the page', 'HTML and CSS that fit phone and desktop', Desk.layout, 2200),
          ],
        Capability.docs => [
            const PlanStep('Outline the document', 'Headings first', Desk.writing, 1600),
            const PlanStep('Write the draft', 'Section by section', Desk.writing, 2900),
          ],
        Capability.sheet => [
            const PlanStep('Read the data', 'Finding columns, numbers and gaps', Desk.reading, 1500),
            const PlanStep('Build the table', 'Rows, formulas and totals', Desk.layout, 2300),
          ],
        Capability.design => [
            const PlanStep('Shorten the message', 'What must be read from across the street', Desk.writing, 1500),
            const PlanStep('Compose the poster', 'Shapes, type and colour on the canvas', Desk.layout, 2600),
          ],
        Capability.game => [
            const PlanStep('Set the rules', 'What to collect, what to avoid', Desk.writing, 1600),
            const PlanStep('Build the arena', 'World, hazards and speed', Desk.layout, 2400),
            const PlanStep('Place the start', 'Three lives, and hazards kept at a distance', Desk.layout, 1600),
          ],
        Capability.research => [
            PlanStep('Split the question', '$parts questions, worked on side by side', Desk.reading, 1500),
            PlanStep('Work in parallel', '$parts helpers, one question each', Desk.team, 3600),
            const PlanStep('Bring it together', 'One brief, in reading order', Desk.writing, 1900),
          ],
      },
      for (var i = 1; i < b.depth.passes; i++)
        i == 1
            ? const PlanStep('Check the result', 'Counting parts, gaps and repeats', Desk.checking, 1300)
            : const PlanStep('List what is left', 'What only you can add', Desk.checking, 1500),
    ];
    return steps;
  }

  @override
  List<PlanStep> planRevision(Work work, String instruction) => [
        PlanStep('Read your note', clip(instruction, 60), Desk.reading, 700),
        PlanStep('Change the ${work.kind.label.toLowerCase()}', 'Only what you asked for', Desk.layout, 1500),
      ];

  // --------------------------------------------------------------- composing

  @override
  Future<Outcome> compose(Brief b) async => switch (b.kind) {
        Capability.sheet => _sheet(b),
        Capability.design => _poster(b),
        Capability.game => _game(b),
        _ => _text(b),
      };

  Outcome _text(Brief b) {
    final outline = readOutline(b.material) ?? readOutline(b.prompt);
    final topic = topicOf(b.prompt), phrase = topicOf(b.prompt, article: true);
    final frame = Framework.pick(b.kind, b.prompt);
    final asked = partsAsked(b.prompt);
    late TextWork work;
    if (outline != null) {
      work = TextWork(b.kind, outline.title ?? capital(topic), lead: outline.lead, sections: outline.sections);
    } else {
      final given = [...pointsIn(b.prompt), ...pointsIn(b.material)];
      final count = asked ?? b.depth.parts;
      final own = [for (final p in given) Section(capital(p), Framework.support(p, phrase))];
      final rest = own.length >= 3 ? <Section>[] : frame.build(phrase, (count - own.length).clamp(0, 9));
      final notes = given.isEmpty && b.material.trim().isNotEmpty
          ? [Section('From your notes', _sentences(b.material).take(6).toList())]
          : <Section>[];
      work = TextWork(b.kind, capital(topic), lead: frame.leadFor(phrase), sections: [...notes, ...own, ...rest]);
    }
    // Reading matter starts on paper; decks and sites start on ink.
    if (work.kind == Capability.docs || work.kind == Capability.research) work = work.copyWith(style: 1);
    final parts = work.kind == Capability.slides ? '${work.sections.length + 1} slides' : '${work.sections.length} sections';
    final gaps = work.blanks;
    return Outcome(
      work,
      gaps == 0
          ? 'Your draft is ready: $parts. Open it to edit any part, or tell me what to change.'
          : 'Your draft is ready: $parts. I left ${gaps == 1 ? 'one place' : '$gaps places'} marked “Add” where only you know the facts.',
    );
  }

  static Iterable<String> _sentences(String text) =>
      text.split(RegExp(r'\n+|(?<=[.!?])\s+')).map((s) => s.trim()).where((s) => s.length > 2);

  Outcome _sheet(Brief b) {
    final title = capital(topicOf(b.prompt));
    final table = readTable(b.material);
    if (table.length > 1 && table.first.length > 1) {
      final work = withTotals(SheetWork(title, table.first, table.sublist(1)));
      final numeric = [for (var c = 0; c < work.columns.length; c++) if (SheetMath(work).isNumeric(c)) work.columns[c]];
      return Outcome(
          work,
          'I read ${table.length - 1} rows and ${table.first.length} columns'
          '${numeric.isEmpty ? '.' : ' and added totals for ${numeric.join(', ')}.'} Tap a column title to sort or chart it.');
    }
    final items = [...pointsIn(b.prompt), ...pointsIn(b.material)];
    final rows = <List<String>>[];
    for (final (i, item) in (items.isEmpty ? const ['First item', 'Second item', 'Third item', 'Fourth item'] : items).indexed) {
      final m = RegExp(r'^(.*?)[\s:=]+([\d.,]+)\s*(?:TND|DT|€|\$|£)?$').firstMatch(item);
      rows.add([capital(m?.group(1) ?? item), '1', m?.group(2) ?? '0', '=B${i + 2}*C${i + 2}']);
    }
    return Outcome(
        withTotals(SheetWork(title, const ['Item', 'Quantity', 'Unit price', 'Amount'], rows)),
        items.isEmpty
            ? 'I set up the table with formulas. Fill in the items and prices; the totals follow.'
            : 'I listed ${items.length} items with a formula for each amount and a total.');
  }

  Outcome _poster(Brief b) {
    final topic = capital(topicOf(b.prompt));
    final small = [...pointsIn(b.prompt), ...pointsIn(b.material)];
    if (small.isEmpty) small.addAll(_sentences(b.material).take(3));
    return Outcome(posterFor(topic, small.map(capital).toList()),
        'Your poster is on the canvas. Drag any layer, or tell me a new headline.');
  }

  static List<String> _wrap(String text, int width) {
    final lines = <String>[''];
    for (final w in text.split(' ')) {
      if (lines.last.isEmpty) {
        lines.last = w;
      } else if (lines.last.length + w.length + 1 <= width) {
        lines.last += ' $w';
      } else {
        lines.add(w);
      }
    }
    return lines;
  }

  /// Largest type that fits [width] of the poster, for a grotesk whose
  /// letters average 0.56 of the size.
  static double _fit(List<String> lines, double width, double max) =>
      math.min(max, width / (lines.map((l) => l.length).reduce(math.max) * .56));

  static PosterWork posterFor(String headline, List<String> small, {int? layout}) {
    final lines = _wrap(headline, headline.length > 34 ? 14 : 9).take(5).toList();
    var size = _fit(lines, .84, lines.length > 3 ? .14 : .2);
    final foot = small.take(4).map((s) => clip(s, 40)).toList();
    PosterItem title(double y, PosterInk ink) => PosterItem(PosterShape.text, text: lines.join('\n'), x: .08, y: y, size: size, ink: ink);
    List<PosterItem> notes(PosterInk ink, double bottom) => [
          if (foot.isNotEmpty)
            PosterItem(PosterShape.text,
                text: foot.join('\n'), x: .08, y: bottom - foot.length * .048, size: math.min(.045, _fit(foot, .84, 1)), ink: ink),
        ];
    // Long headlines only fit the layout whose colour field can move down.
    final pick = lines.length > 3 ? 2 : (layout ?? headline.length) % 3;
    if (pick == 1) size = math.min(size, .36 / lines.length);
    final height = size * lines.length;
    final field = math.max(.62, .16 + height);
    return switch (pick) {
      0 => PosterWork(headline, [
          const PosterItem(PosterShape.disc, x: .72, y: 1.2, size: .66, ink: PosterInk.main),
          const PosterItem(PosterShape.rays, x: .72, y: 1.2, size: .94, ink: PosterInk.spark),
          title(.08, PosterInk.ink),
          ...notes(PosterInk.ink, .12 + height + foot.length * .048),
        ]),
      1 => PosterWork(headline, paper: PosterInk.main, [
          const PosterItem(PosterShape.arch, x: .3, y: .4, size: .46, ink: PosterInk.spark),
          const PosterItem(PosterShape.arch, x: .76, y: .4, size: .46, turn: math.pi, ink: PosterInk.paper),
          const PosterItem(PosterShape.disc, x: .76, y: .29, size: .17, ink: PosterInk.main),
          title(.72, PosterInk.paper),
          ...notes(PosterInk.spark, .76 + height + foot.length * .048),
        ]),
      _ => PosterWork(headline, paper: PosterInk.spark, [
          PosterItem(PosterShape.block, x: .5, y: field + .505, size: 1.01, ink: PosterInk.main),
          PosterItem(PosterShape.disc, x: .78, y: field, size: .36, ink: PosterInk.paper),
          title(.08, PosterInk.ink),
          ...notes(PosterInk.paper, 1.27),
        ]),
    };
  }

  static const _worldWords = {
    GameWorld.sea: ['sea', 'ocean', 'fish', 'diver', 'pearl', 'pearls', 'water', 'beach', 'underwater', 'boat'],
    GameWorld.forest: ['forest', 'tree', 'berry', 'berries', 'fox', 'animal', 'garden', 'jungle', 'nature', 'farm'],
    GameWorld.city: ['city', 'delivery', 'parcel', 'parcels', 'car', 'street', 'taxi', 'courier', 'town'],
    GameWorld.space: ['space', 'star', 'stars', 'rocket', 'planet', 'galaxy', 'moon', 'astronaut'],
  };

  static GameWorld? _worldIn(String text) {
    final words = text.toLowerCase().split(RegExp(r'[^a-z]+')).toSet();
    for (final e in _worldWords.entries) {
      if (e.value.any(words.contains)) return e.key;
    }
    return null;
  }

  Outcome _game(Brief b) {
    final p = b.prompt.toLowerCase();
    final hard = p.contains('hard') || p.contains('difficult'), easy = p.contains('easy') || p.contains('kid');
    final asked = RegExp(r'\b(\d{1,2})\s+(?:stars?|pearls?|berries|parcels?|items?)').firstMatch(p);
    final world = _worldIn(p) ?? GameWorld.space;
    final work = GameWork(
      capital(topicOf(b.prompt).split(RegExp(r'\s+(?:collecting|who|where|with|that|picking|gathering|in the)\b')).first),
      world: world,
      goal: (int.tryParse(asked?.group(1) ?? '') ?? 10).clamp(3, 40),
      hazards: hard ? 6 : (easy ? 2 : 4),
      speed: hard ? 1.3 : (easy ? .8 : 1),
    );
    return Outcome(work,
        'Ready to play: collect ${work.goal} ${world.prize} and stay away from the ${world.hazard}. You can change the world, goal and speed.');
  }

  // ---------------------------------------------------------------- revising

  @override
  Future<Outcome> revise(Work work, String instruction) async {
    final text = instruction.trim();
    final title = RegExp(r'^(?:rename(?: it)?(?: to)?|(?:change|set|make) (?:the )?(?:title|name|headline)(?: to)?|title:|headline:)\s+(.+)$',
            caseSensitive: false)
        .firstMatch(text);
    if (title != null) {
      final t = title.group(1)!.replaceAll(RegExp(r'''^["'“]|["'”]$'''), '');
      if (work is PosterWork) return Outcome(_newHeadline(work, capital(t)), 'The headline now reads “${capital(t)}”.');
      return Outcome(work.retitle(capital(t)), 'Renamed to “${capital(t)}”.');
    }
    return switch (work) {
      TextWork() => _reviseText(work, text),
      SheetWork() => _reviseSheet(work, text),
      PosterWork() => _revisePoster(work, text),
      GameWork() => _reviseGame(work, text),
    };
  }

  static PosterWork _newHeadline(PosterWork w, String t) {
    var big = -1;
    for (final (i, item) in w.items.indexed) {
      if (item.shape == PosterShape.text && (big < 0 || item.size > w.items[big].size)) big = i;
    }
    if (big < 0) return posterFor(t, const []);
    final lines = _wrap(t, t.length > 34 ? 14 : 9);
    return w.retitle(t).put(big, w.items[big].copyWith(text: lines.join('\n'), size: _fit(lines, .84, .2)));
  }

  Outcome _reviseText(TextWork w, String text) {
    final t = text.toLowerCase();
    final part = w.kind == Capability.slides ? 'slide' : 'section';
    // On a deck, slide 1 is the cover, so sections start at slide 2.
    final first = w.kind == Capability.slides ? 2 : 1;
    final s = [...w.sections];
    final add = RegExp(r'\badd (?:a |an |another |one more )?(?:new )?(?:slide|section|page|part|question|chapter)s?\b(?:\s+(?:about|on|for|called|titled|:))?\s*(.*)$',
            caseSensitive: false)
        .firstMatch(text);
    if (add != null) {
      final h = capital(add.group(1)!.trim().replaceAll(RegExp(r'[.!]+$'), ''));
      s.add(Section(h.isEmpty ? 'New $part' : h, Framework.support(h.isEmpty ? 'this part' : h, w.title)));
      return Outcome(w.copyWith(sections: s), 'I added “${s.last.heading}” at the end.');
    }
    final move = RegExp(r'\bmove (?:slide|section|part) (\d+) (?:to|before|after)(?: position| slide| section)? (\d+)').firstMatch(t);
    if (move != null) {
      final from = int.parse(move.group(1)!) - first, to = int.parse(move.group(2)!) - first;
      if (from < 0 || to < 0 || from >= s.length || to >= s.length) return Outcome(w, 'There is no such $part, so I changed nothing.');
      s.insert(to, s.removeAt(from));
      return Outcome(w.copyWith(sections: s), 'Moved “${s[to].heading}” to place ${to + first}.');
    }
    final drop = RegExp(r'\b(?:remove|delete|drop) (?:the )?(?:(?:slide|section|part|page) (\d+)|last (?:slide|section|part|page))').firstMatch(t);
    if (drop != null) {
      final i = drop.group(1) == null ? s.length - 1 : int.parse(drop.group(1)!) - first;
      if (i < 0 || i >= s.length || s.length == 1) return Outcome(w, 'I could not remove that $part, so I changed nothing.');
      final gone = s.removeAt(i);
      return Outcome(w.copyWith(sections: s), 'Removed “${gone.heading}”.');
    }
    if (RegExp(r'\b(shorter|shorten|concise|simpler|less text|cut)\b').hasMatch(t)) {
      final cut = [for (final x in s) x.copyWith(points: x.points.take(math.max(1, x.points.length - 1)).toList())];
      return Outcome(w.copyWith(sections: cut), 'Shorter now: I took the last point off each $part.');
    }
    if (RegExp(r'\b(longer|more detail|expand|develop)\b').hasMatch(t)) {
      final more = [for (final x in s) x.copyWith(points: [...x.points, 'Add: one more detail on ${x.heading.toLowerCase()}'])];
      return Outcome(w.copyWith(sections: more), 'I opened one more place for detail in each $part. Fill them in where it helps.');
    }
    for (final (i, name) in TextWork.styles.indexed) {
      final words = [name.toLowerCase(), if (i == 0) 'dark', if (i == 1) 'light', if (i == 2) 'colourful', if (i == 2) 'color'];
      if (RegExp('\\b(${words.join('|')})\\b').hasMatch(t)) return Outcome(w.copyWith(style: i), 'Switched to the $name style.');
    }
    final i = s.indexWhere((x) => x.heading == 'Notes');
    if (i < 0) {
      s.add(Section('Notes', [capital(text)]));
    } else {
      s[i] = s[i].copyWith(points: [...s[i].points, capital(text)]);
    }
    return Outcome(
        w.copyWith(sections: s),
        'I kept that under “Notes” so it is not lost. I can also add, move or remove a $part, '
        'rename it, make it shorter or longer, or change its style.');
  }

  Outcome _reviseSheet(SheetWork w, String text) {
    final t = text.toLowerCase();
    final sort = RegExp(r'\bsort(?: it)? by (.+?)(?:\s*,?\s*(descending|ascending|highest first|lowest first|down|up))?$').firstMatch(t);
    if (sort != null) {
      final c = w.columns.indexWhere((x) => x.toLowerCase() == sort.group(1)!.trim());
      if (c < 0) return Outcome(w, 'I see no column with that name. The columns are ${w.columns.join(', ')}.');
      final down = const ['descending', 'highest first', 'down'].contains(sort.group(2));
      return Outcome(sortSheet(w, c, down: down), 'Sorted by ${w.columns[c]}, ${down ? 'highest' : 'lowest'} first.');
    }
    final col = RegExp(r'\badd (?:a )?column (?:called |named |for )?(.+)$', caseSensitive: false).firstMatch(text);
    if (col != null) {
      return Outcome(
          w.copyWith(columns: [...w.columns, capital(col.group(1)!.trim())], rows: [for (final r in w.rows) [...r, '']]),
          'Added the column “${capital(col.group(1)!.trim())}”.');
    }
    final row = RegExp(r'\badd (?:a )?(?:row|line|item)\s*:?\s+(.+)$', caseSensitive: false).firstMatch(text);
    if (row != null) {
      final cells = row.group(1)!.split(RegExp(r'\s*[,;]\s*'));
      return Outcome(addRow(w, cells), 'Added “${cells.first}” and updated the totals.');
    }
    if (t.contains('total') || t.contains('sum')) return Outcome(withTotals(w), 'The last row now totals every numeric column.');
    return Outcome(w, 'I did not change the table. I can sort by a column, add a column, add a row like “add row Tent, 1, 320”, or total it.');
  }

  /// Adds a row above the total. Columns that hold a formula in the row
  /// above continue it.
  static SheetWork addRow(SheetWork w, List<String> cells) {
    final rows = [...w.rows];
    final hadTotal = rows.isNotEmpty && rows.last.first.toLowerCase().startsWith('total');
    if (hadTotal) rows.removeLast();
    final n = rows.length + 2;
    rows.add([
      for (var c = 0; c < w.columns.length; c++)
        if (c < cells.length && cells[c].isNotEmpty)
          cells[c]
        else if (rows.isNotEmpty && rows.last[c].startsWith('='))
          rows.last[c].replaceAllMapped(RegExp(r'([A-Za-z]{1,2})(\d+)'), (m) => m.group(2) == '${n - 1}' ? '${m.group(1)}$n' : m.group(0)!)
        else
          '',
    ]);
    final next = w.copyWith(rows: rows);
    return hadTotal ? withTotals(next) : next;
  }

  Outcome _revisePoster(PosterWork w, String text) {
    final t = text.toLowerCase();
    final add = RegExp(r'\b(?:add|write)(?: the)?(?: text| words)?:?\s+(.+)$', caseSensitive: false).firstMatch(text);
    if (RegExp(r'\b(another|different|new) (layout|version|composition)\b').hasMatch(t)) {
      final small = [for (final i in w.items) if (i.shape == PosterShape.text && i.size < .06) ...i.text.split('\n')];
      final now = w.items.first.shape.index + w.paper.index;
      final next = [for (var l = 0; l < 3; l++) posterFor(w.title, small, layout: l)];
      final at = next.indexWhere((p) => p.items.first.shape.index + p.paper.index == now);
      return Outcome(next[(at + 1) % 3], 'Here is another composition with the same words.');
    }
    if (add != null) {
      return Outcome(
          w.copyWith(items: [
            ...w.items,
            PosterItem(PosterShape.text, text: add.group(1)!, x: .08, y: .6, size: .055, ink: w.paper == PosterInk.paper ? PosterInk.ink : PosterInk.paper),
          ]),
          'Added “${add.group(1)!}”. Drag it where you want it.');
    }
    for (final (word, k) in const [('bigger', 1.2), ('larger', 1.2), ('smaller', .82)]) {
      if (!t.contains(word)) continue;
      return Outcome(w.copyWith(items: [for (final i in w.items) i.shape == PosterShape.text && i.size > .06 ? i.copyWith(size: i.size * k) : i]),
          'The headline is $word now.');
    }
    return Outcome(w, 'I did not change the poster. I can set a headline, add text, make the headline bigger or smaller, or try another layout.');
  }

  Outcome _reviseGame(GameWork w, String text) {
    final t = text.toLowerCase();
    final world = _worldIn(t);
    if (world != null) {
      return Outcome(w.copyWith(world: world, best: 0), 'We are in the ${world.label.toLowerCase()} now: collect ${world.prize}, avoid ${world.hazard}.');
    }
    if (RegExp(r'\b(faster|harder|difficult|more)\b').hasMatch(t)) {
      return Outcome(w.copyWith(speed: math.min(2, w.speed + .2), hazards: math.min(9, w.hazards + 1), best: 0), 'Harder: quicker, with one more hazard.');
    }
    if (RegExp(r'\b(slower|easier|easy|fewer|less)\b').hasMatch(t)) {
      return Outcome(w.copyWith(speed: math.max(.6, w.speed - .2), hazards: math.max(1, w.hazards - 1), best: 0), 'Easier: slower, with one hazard less.');
    }
    return Outcome(w, 'I did not change the game. I can make it harder or easier, or move it to space, the sea, the forest or the city.');
  }
}
