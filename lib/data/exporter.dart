import 'dart:convert';
import 'dart:math' as math;
import '../core/palette.dart';
import '../domain/capability.dart';
import '../domain/work.dart';

/// A file ready to leave the app.
typedef Export = ({String name, String mime, String text});

String _esc(String s) => const HtmlEscape().convert(s);

String _slug(String s) {
  final t = s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
  return t.isEmpty ? 'manix' : t.substring(0, math.min(48, t.length));
}

/// "Label: text" points are drawn with the label standing out.
(String?, String) splitPoint(String p) {
  final m = RegExp(r'^([^:]{2,34}):\s+(.+)$').firstMatch(p);
  return m == null ? (null, p) : (m.group(1), m.group(2)!);
}

Export exportWork(Work work, Palette palette) {
  final slug = _slug(work.title);
  return switch (work) {
    TextWork(kind: Capability.slides) => (name: '$slug.html', mime: 'text/html', text: _deck(work, palette)),
    TextWork(kind: Capability.website) => (name: '$slug.html', mime: 'text/html', text: _site(work, palette)),
    TextWork() => (name: '$slug.md', mime: 'text/markdown', text: plainText(work)),
    SheetWork() => (name: '$slug.csv', mime: 'text/csv', text: plainText(work)),
    PosterWork() => (name: '$slug.svg', mime: 'image/svg+xml', text: _poster(work, palette)),
    GameWork() => (name: '$slug.json', mime: 'application/json', text: plainText(work)),
  };
}

/// A plain version for messages, the clipboard and the live view.
String plainText(Work work) => switch (work) {
      TextWork() => [
          '# ${work.title}',
          if (work.lead.isNotEmpty) '\n${work.lead}',
          for (final s in work.sections) ...['\n## ${s.heading}\n', for (final p in s.points) '- $p'],
          '',
        ].join('\n'),
      SheetWork() => [work.columns, ...work.rows].map((r) => r.map(_cell).join(',')).join('\n'),
      PosterWork() => [
          for (final i in work.items)
            if (i.shape == PosterShape.text) i.text,
        ].join('\n'),
      GameWork() => const JsonEncoder.withIndent('  ').convert(work.toJson()),
    };

String _cell(String c) => c.contains(RegExp(r'[",\n]')) ? '"${c.replaceAll('"', '""')}"' : c;

String _point(String p) {
  final (label, text) = splitPoint(p);
  return label == null ? _esc(p) : '<b>${_esc(label)}</b> ${_esc(text)}';
}

({String bg, String fg, String soft}) _paint(int style, Palette p) {
  final c = MxColors.from(p, dark: false);
  String h(x) => '#${hexOf(x)}';
  return switch (style) {
    1 => (bg: h(c.surface), fg: h(c.ink), soft: h(c.mainText)),
    2 => (bg: h(c.main), fg: h(c.onMain), soft: h(c.spark)),
    _ => (bg: h(c.ink), fg: h(c.ground), soft: h(c.spark)),
  };
}

String _deck(TextWork w, Palette p) {
  final c = _paint(w.style, p);
  return '''
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${_esc(w.title)}</title>
<style>
html { scroll-snap-type: y mandatory; }
body { margin: 0; font: 22px/1.5 system-ui, sans-serif; background: ${c.bg}; color: ${c.fg}; }
section { min-height: 100vh; box-sizing: border-box; padding: 8vh 8vw; display: grid; align-content: center; scroll-snap-align: start; }
h1, h2 { font-size: clamp(2rem, 6vw, 4.4rem); line-height: 1.08; margin: 0 0 .6em; text-wrap: balance; }
h2 { font-size: clamp(1.7rem, 4vw, 3rem); }
ul { list-style: none; margin: 0; padding: 0; display: grid; gap: .8em; max-width: 32em; }
b { color: ${c.soft}; display: block; }
</style>
</head>
<body>
<section><h1>${_esc(w.title)}</h1><p>${_esc(w.lead)}</p></section>
${[for (final s in w.sections) '<section><h2>${_esc(s.heading)}</h2><ul>${s.points.map((x) => '<li>${_point(x)}</li>').join()}</ul></section>'].join('\n')}
</body>
</html>
''';
}

String _site(TextWork w, Palette p) {
  final c = _paint(w.style, p);
  final page = _paint(1, p);
  String id(int i) => 'part-${i + 1}';
  return '''
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${_esc(w.title)}</title>
<meta name="description" content="${_esc(w.lead)}">
<style>
* { box-sizing: border-box; }
body { margin: 0; font: 18px/1.6 system-ui, sans-serif; background: ${page.bg}; color: ${page.fg}; }
header { background: ${c.bg}; color: ${c.fg}; padding: 28px 6vw 12vh; }
nav { display: flex; flex-wrap: wrap; gap: 20px; font-size: 16px; margin-bottom: 12vh; }
nav a { color: inherit; }
h1 { font-size: clamp(2.2rem, 7vw, 4.6rem); line-height: 1.05; margin: 0 0 .4em; max-width: 14em; text-wrap: balance; }
h2 { font-size: clamp(1.6rem, 4vw, 2.4rem); line-height: 1.15; margin: 0 0 1em; }
section { padding: 9vh 6vw; }
section + section { border-top: 1px solid #0002; }
ul { list-style: none; margin: 0; padding: 0; display: grid; gap: 28px; grid-template-columns: repeat(auto-fit, minmax(240px, 1fr)); }
b { display: block; color: ${page.soft}; }
</style>
</head>
<body>
<header>
<nav>${[for (var i = 0; i < w.sections.length; i++) '<a href="#${id(i)}">${_esc(w.sections[i].heading)}</a>'].join()}</nav>
<h1>${_esc(w.title)}</h1>
<p>${_esc(w.lead)}</p>
</header>
<main>
${[for (var i = 0; i < w.sections.length; i++) '<section id="${id(i)}"><h2>${_esc(w.sections[i].heading)}</h2><ul>${w.sections[i].points.map((x) => '<li>${_point(x)}</li>').join()}</ul></section>'].join('\n')}
</main>
</body>
</html>
''';
}

String _poster(PosterWork w, Palette p) {
  final c = MxColors.from(p, dark: false);
  String ink(PosterInk i) => '#${hexOf(switch (i) {
        PosterInk.ink => c.ink,
        PosterInk.main => c.main,
        PosterInk.spark => c.spark,
        PosterInk.paper => c.ground,
      })}';
  const k = 1000.0;
  String n(double v) => (v * k).toStringAsFixed(1);
  final body = StringBuffer();
  for (final i in w.items) {
    final f = 'fill="${ink(i.ink)}"', at = 'transform="translate(${n(i.x)} ${n(i.y)}) rotate(${(i.turn * 180 / math.pi).toStringAsFixed(1)})"';
    final h = i.size / 2;
    body.writeln(switch (i.shape) {
      PosterShape.disc => '<circle $at $f r="${n(h)}"/>',
      PosterShape.block => '<rect $at $f x="${n(-h)}" y="${n(-h)}" width="${n(i.size)}" height="${n(i.size)}"/>',
      PosterShape.arch =>
        '<path $at $f d="M${n(-h)} ${n(h)}V0A${n(h)} ${n(h)} 0 0 1 ${n(h)} 0V${n(h)}Z"/>',
      PosterShape.rays => '<g $at $f>${[
          for (var r = 0; r < 12; r++)
            '<path transform="rotate(${r * 30})" d="M${n(-i.size * .03)} ${n(-h * .45)}L${n(-i.size * .055)} ${n(-h)}H${n(i.size * .055)}L${n(i.size * .03)} ${n(-h * .45)}Z"/>',
        ].join()}</g>',
      PosterShape.text => '<text $at $f font-family="Familjen Grotesk, sans-serif" font-weight="700" font-size="${n(i.size)}">${[
          for (final (l, line) in i.text.split('\n').indexed) '<tspan x="0" dy="${l == 0 ? '.8em' : '1em'}">${_esc(line)}</tspan>',
        ].join()}</text>',
    });
  }
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 ${n(PosterWork.ratio)}">\n'
      '<rect width="100%" height="100%" fill="${ink(w.paper)}"/>\n$body</svg>\n';
}
