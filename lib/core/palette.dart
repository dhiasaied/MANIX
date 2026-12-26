import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../domain/capability.dart';

/// The three colours a person picks in the colour studio. Every other colour
/// in the app is derived from them by [MxColors.from].
@immutable
class Palette {
  const Palette({required this.name, required this.main, required this.spark, required this.ground});

  final String name;

  /// The thread, filled buttons and selected states.
  final Color main;

  /// The one bright colour: knots, highlights and the send button.
  final Color spark;

  /// Tints the page behind everything.
  final Color ground;

  static const mulberry = Palette(
    name: 'Mulberry',
    main: Color(0xFF6A1B4D),
    spark: Color(0xFFCBE36A),
    ground: Color(0xFFF3F1F4),
  );

  static const presets = <Palette>[
    mulberry,
    Palette(name: 'Fjord', main: Color(0xFF14506B), spark: Color(0xFFFFB259), ground: Color(0xFFEFF3F4)),
    Palette(name: 'Conifer', main: Color(0xFF1F5A40), spark: Color(0xFFF2B8C6), ground: Color(0xFFF0F3F0)),
    Palette(name: 'Graphite', main: Color(0xFF33363B), spark: Color(0xFF7FD8C4), ground: Color(0xFFF2F2F2)),
    Palette(name: 'Cobalt', main: Color(0xFF2443A6), spark: Color(0xFFFFD84A), ground: Color(0xFFF0F2F7)),
    Palette(name: 'Paprika', main: Color(0xFF9C2F1B), spark: Color(0xFF9FD3F0), ground: Color(0xFFF5F2F0)),
  ];

  Palette copyWith({String? name, Color? main, Color? spark, Color? ground}) => Palette(
        name: name ?? this.name,
        main: main ?? this.main,
        spark: spark ?? this.spark,
        ground: ground ?? this.ground,
      );

  /// A short code people can copy and paste, for example 6A1B4D-CBE36A-F3F1F4.
  String encode() => [main, spark, ground].map(hexOf).join('-');

  static Palette? decode(String text, {String name = 'My colours'}) {
    final parts = text.trim().replaceAll('#', '').split(RegExp(r'[-,\s]+'));
    if (parts.length != 3) return null;
    final c = parts.map(parseHex).toList();
    if (c.contains(null)) return null;
    return Palette(name: name, main: c[0]!, spark: c[1]!, ground: c[2]!);
  }

  bool sameColors(Palette o) => encode() == o.encode();

  @override
  bool operator ==(Object other) => other is Palette && other.name == name && sameColors(other);

  @override
  int get hashCode => Object.hash(name, encode());
}

int _argb(Color c) {
  int ch(double v) => (v * 255).round().clamp(0, 255);
  return ch(c.a) << 24 | ch(c.r) << 16 | ch(c.g) << 8 | ch(c.b);
}

String hexOf(Color c) => (_argb(c) & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();

Color? parseHex(String text) {
  final t = text.trim().replaceAll('#', '');
  if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(t)) return null;
  return Color(0xFF000000 | int.parse(t, radix: 16));
}

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + .05) / (math.min(la, lb) + .05);
}

/// Moves only the lightness of [c] until it reads on [on] at [ratio].
Color readable(Color c, Color on, [double ratio = 4.5]) {
  if (contrast(c, on) >= ratio) return c;
  final hsl = HSLColor.fromColor(c);
  final darker = on.computeLuminance() > .18;
  for (var i = 1; i <= 50; i++) {
    final t = hsl.withLightness((hsl.lightness + (darker ? -.02 : .02) * i).clamp(0.0, 1.0)).toColor();
    if (contrast(t, on) >= ratio) return t;
  }
  return darker ? const Color(0xFF000000) : const Color(0xFFFFFFFF);
}

Color tone(Color c, double lightness, [double saturation = 1]) {
  final h = HSLColor.fromColor(c);
  return h
      .withLightness(lightness.clamp(0.0, 1.0))
      .withSaturation((h.saturation * saturation).clamp(0.0, 1.0))
      .toColor();
}

/// Every colour the widgets may use. It interpolates, so a palette change
/// crossfades through the whole app.
@immutable
class MxColors extends ThemeExtension<MxColors> {
  const MxColors._(this._c);

  factory MxColors.from(Palette p, {required bool dark}) {
    final g = HSLColor.fromColor(p.ground);
    final sat = math.min(g.saturation, dark ? .16 : .4);
    Color neutral(double l) => HSLColor.fromAHSL(1, g.hue, sat, l).toColor();
    final gl = math.max(g.lightness, .9);

    final ground = dark ? neutral(.08) : neutral(gl);
    final surface = dark ? neutral(.13) : const Color(0xFFFFFFFF);
    final sunken = dark ? neutral(.19) : neutral(gl - .045);
    final line = dark ? neutral(.27) : neutral(gl - .1);
    final hue = HSLColor.fromColor(p.main);
    Color inkAt(double s, double l) => HSLColor.fromAHSL(1, hue.hue, math.min(hue.saturation, s), l).toColor();
    final ink = dark ? neutral(.95) : inkAt(.28, .1);
    final inkSoft = readable(dark ? neutral(.68) : inkAt(.1, .38), sunken, 4.6);

    const white = Color(0xFFFEFDFE);
    var main = readable(p.main, white, 5.5);
    if (dark && contrast(main, surface) < 1.5) main = tone(main, HSLColor.fromColor(main).lightness + .1);
    if (contrast(main, white) < 4.5) main = readable(main, white);
    final onSpark = p.spark.computeLuminance() > .2 ? const Color(0xFF17131A) : white;
    final spark = readable(p.spark, onSpark, 4.6);

    // Tags keep their distance from one another but turn with the main colour.
    final turn = hue.hue - HSLColor.fromColor(Palette.mulberry.main).hue;
    final chroma = hue.saturation < .15 ? .45 : 1.0;
    final tags = <Color>[];
    for (final k in Capability.values) {
      final h = (k.hue + turn) % 360;
      final bg = HSLColor.fromAHSL(1, h, .52 * chroma, dark ? .23 : .85).toColor();
      tags
        ..add(bg)
        ..add(readable(HSLColor.fromAHSL(1, h, .75 * chroma, dark ? .8 : .22).toColor(), bg, 6));
    }
    return MxColors._([
      ground, surface, sunken, line, ink, inkSoft, //
      main, white, readable(p.main, dark ? sunken : ground, 4.6), spark, onSpark, //
      dark ? const Color(0xFFFFA394) : const Color(0xFFB3261E),
      ...tags,
    ]);
  }

  final List<Color> _c;

  Color get ground => _c[0];
  Color get surface => _c[1];
  Color get sunken => _c[2];
  Color get line => _c[3];
  Color get ink => _c[4];
  Color get inkSoft => _c[5];
  Color get main => _c[6];
  Color get onMain => _c[7];

  /// The main colour, adjusted so that it reads as text on the page.
  Color get mainText => _c[8];
  Color get spark => _c[9];
  Color get onSpark => _c[10];
  Color get danger => _c[11];

  Color tag(Capability k) => _c[12 + k.index * 2];
  Color onTag(Capability k) => _c[13 + k.index * 2];

  @override
  MxColors copyWith() => this;

  @override
  MxColors lerp(covariant MxColors? other, double t) => other == null
      ? this
      : MxColors._([for (var i = 0; i < _c.length; i++) Color.lerp(_c[i], other._c[i], t)!]);
}
