import 'package:flutter/foundation.dart';
import 'capability.dart';

typedef Json = Map<String, dynamic>;

@immutable
class Section {
  const Section(this.heading, [this.points = const []]);
  factory Section.fromJson(Json j) => Section(j['h'] as String, (j['p'] as List).cast<String>());

  final String heading;
  final List<String> points;

  Section copyWith({String? heading, List<String>? points}) => Section(heading ?? this.heading, points ?? this.points);
  Json toJson() => {'h': heading, 'p': points};
}

/// A finished piece of work. Each kind knows its own data; how it is drawn
/// and exported lives elsewhere.
@immutable
sealed class Work {
  const Work(this.title);
  final String title;

  Capability get kind;
  Work retitle(String title);
  Json toJson();

  static Work fromJson(Json j) => switch (Capability.values.byName(j['kind'] as String)) {
        Capability.sheet => SheetWork.fromJson(j),
        Capability.design => PosterWork.fromJson(j),
        Capability.game => GameWork.fromJson(j),
        final k => TextWork.fromJson(k, j),
      };
}

/// Slides, websites, documents and research briefs share one outline.
class TextWork extends Work {
  const TextWork(this.kind, super.title, {this.lead = '', this.sections = const [], this.style = 0});

  factory TextWork.fromJson(Capability kind, Json j) => TextWork(
        kind,
        j['title'] as String,
        lead: j['lead'] as String,
        style: j['style'] as int,
        sections: [for (final s in j['sections'] as List) Section.fromJson(s as Json)],
      );

  static const styles = ['Ink', 'Paper', 'Colour'];

  @override
  final Capability kind;
  final String lead;
  final List<Section> sections;
  final int style;

  /// Places marked "Add:" where only the person knows the fact.
  int get blanks => sections.expand((s) => s.points).where(isBlank).length;
  static bool isBlank(String point) => point.startsWith('Add:');

  TextWork copyWith({String? title, String? lead, List<Section>? sections, int? style}) => TextWork(
        kind,
        title ?? this.title,
        lead: lead ?? this.lead,
        sections: sections ?? this.sections,
        style: style ?? this.style,
      );

  @override
  TextWork retitle(String title) => copyWith(title: title);

  @override
  Json toJson() => {
        'kind': kind.name,
        'title': title,
        'lead': lead,
        'style': style,
        'sections': [for (final s in sections) s.toJson()],
      };
}

/// A grid of raw cell text. A cell starting with "=" is a formula.
class SheetWork extends Work {
  const SheetWork(super.title, this.columns, this.rows);

  factory SheetWork.fromJson(Json j) => SheetWork(
        j['title'] as String,
        (j['columns'] as List).cast<String>(),
        [for (final r in j['rows'] as List) (r as List).cast<String>()],
      );

  final List<String> columns;
  final List<List<String>> rows;

  @override
  Capability get kind => Capability.sheet;

  SheetWork copyWith({String? title, List<String>? columns, List<List<String>>? rows}) =>
      SheetWork(title ?? this.title, columns ?? this.columns, rows ?? this.rows);

  SheetWork setCell(int row, int col, String value) => copyWith(rows: [
        for (var r = 0; r < rows.length; r++)
          [for (var c = 0; c < columns.length; c++) r == row && c == col ? value : rows[r][c]],
      ]);

  @override
  SheetWork retitle(String title) => copyWith(title: title);

  @override
  Json toJson() => {'kind': kind.name, 'title': title, 'columns': columns, 'rows': rows};
}

enum PosterShape { text, disc, block, arch, rays }

/// A role, not a fixed colour, so posters follow the app palette.
enum PosterInk { ink, main, spark, paper }

/// One layer. Positions and sizes are fractions of the poster's width; the
/// poster is 1 wide and [PosterWork.ratio] tall.
@immutable
class PosterItem {
  const PosterItem(this.shape,
      {this.text = '', required this.x, required this.y, required this.size, this.turn = 0, this.ink = PosterInk.ink});

  factory PosterItem.fromJson(Json j) => PosterItem(
        PosterShape.values.byName(j['shape'] as String),
        text: j['text'] as String,
        x: (j['x'] as num).toDouble(),
        y: (j['y'] as num).toDouble(),
        size: (j['size'] as num).toDouble(),
        turn: (j['turn'] as num).toDouble(),
        ink: PosterInk.values.byName(j['ink'] as String),
      );

  final PosterShape shape;
  final String text;
  final double x, y, size, turn;
  final PosterInk ink;

  PosterItem copyWith({String? text, double? x, double? y, double? size, double? turn, PosterInk? ink}) => PosterItem(
        shape,
        text: text ?? this.text,
        x: x ?? this.x,
        y: y ?? this.y,
        size: size ?? this.size,
        turn: turn ?? this.turn,
        ink: ink ?? this.ink,
      );

  Json toJson() =>
      {'shape': shape.name, 'text': text, 'x': x, 'y': y, 'size': size, 'turn': turn, 'ink': ink.name};
}

class PosterWork extends Work {
  const PosterWork(super.title, this.items, {this.paper = PosterInk.paper});

  factory PosterWork.fromJson(Json j) => PosterWork(
        j['title'] as String,
        [for (final i in j['items'] as List) PosterItem.fromJson(i as Json)],
        paper: PosterInk.values.byName(j['paper'] as String),
      );

  static const ratio = 1.35;
  final List<PosterItem> items;
  final PosterInk paper;

  @override
  Capability get kind => Capability.design;

  PosterWork copyWith({String? title, List<PosterItem>? items, PosterInk? paper}) =>
      PosterWork(title ?? this.title, items ?? this.items, paper: paper ?? this.paper);

  PosterWork put(int index, PosterItem item) =>
      copyWith(items: [for (var i = 0; i < items.length; i++) i == index ? item : items[i]]);

  @override
  PosterWork retitle(String title) => copyWith(title: title);

  @override
  Json toJson() =>
      {'kind': kind.name, 'title': title, 'paper': paper.name, 'items': [for (final i in items) i.toJson()]};
}

enum GameWorld {
  space('Space', 'stars', 'rocks'),
  sea('Sea', 'pearls', 'urchins'),
  forest('Forest', 'berries', 'thorns'),
  city('City', 'parcels', 'cones');

  const GameWorld(this.label, this.prize, this.hazard);
  final String label, prize, hazard;
}

class GameWork extends Work {
  const GameWork(super.title, {this.world = GameWorld.space, this.goal = 12, this.hazards = 4, this.speed = 1, this.best = 0});

  factory GameWork.fromJson(Json j) => GameWork(
        j['title'] as String,
        world: GameWorld.values.byName(j['world'] as String),
        goal: j['goal'] as int,
        hazards: j['hazards'] as int,
        speed: (j['speed'] as num).toDouble(),
        best: j['best'] as int,
      );

  final GameWorld world;
  final int goal;
  final int hazards;
  final double speed;

  /// Best finishing time in tenths of a second; 0 when never finished.
  final int best;

  @override
  Capability get kind => Capability.game;

  GameWork copyWith({String? title, GameWorld? world, int? goal, int? hazards, double? speed, int? best}) => GameWork(
        title ?? this.title,
        world: world ?? this.world,
        goal: goal ?? this.goal,
        hazards: hazards ?? this.hazards,
        speed: speed ?? this.speed,
        best: best ?? this.best,
      );

  @override
  GameWork retitle(String title) => copyWith(title: title);

  @override
  Json toJson() => {
        'kind': kind.name,
        'title': title,
        'world': world.name,
        'goal': goal,
        'hazards': hazards,
        'speed': speed,
        'best': best,
      };
}
