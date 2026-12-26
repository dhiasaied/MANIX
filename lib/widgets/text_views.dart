import 'package:flutter/material.dart';
import '../core/palette.dart';
import '../core/theme.dart';
import '../data/exporter.dart';
import '../domain/work.dart';

/// Background, text and highlight for the three styles of a text work.
({Color bg, Color fg, Color hi, Color soft}) styleColors(MxColors c, int style) => switch (style) {
      1 => (bg: c.surface, fg: c.ink, hi: c.mainText, soft: c.sunken),
      2 => (bg: c.main, fg: c.onMain, hi: readable(c.spark, c.main), soft: Color.lerp(c.main, c.onMain, .1)!),
      _ => (
          bg: const Color(0xFF1B171D),
          fg: const Color(0xFFF6F3F6),
          hi: readable(c.spark, const Color(0xFF1B171D)),
          soft: const Color(0xFF2B262E)
        ),
    };

/// One point, with its label standing out and gaps marked.
class PointText extends StatelessWidget {
  const PointText(this.point, {super.key, required this.size, required this.color, required this.hi, this.stacked = false});
  final String point;
  final double size;
  final Color color, hi;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final (label, text) = splitPoint(point);
    if (TextWork.isBlank(point)) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: size * .55, vertical: size * .3),
        decoration: BoxDecoration(border: Border.all(color: hi, width: size * .07), borderRadius: BorderRadius.circular(size * .5)),
        child: Text('Add ${text.isEmpty ? point : text}', style: MxType.text(size, color: color, height: 1.35)),
      );
    }
    if (label == null) return Text(text, style: MxType.text(size, color: color, height: 1.4));
    return Text.rich(TextSpan(children: [
      TextSpan(text: stacked ? '$label\n' : '$label  ', style: MxType.title(size * 1.12, color: hi, weight: FontWeight.w600, height: 1.4)),
      TextSpan(text: text),
    ]), style: MxType.text(size, color: color, height: 1.4));
  }
}

/// Draws one slide at 16:9. Page 0 is the cover. The slide is laid out on a
/// fixed 640 x 360 stage and scaled, so it looks the same at any size.
class SlideView extends StatelessWidget {
  const SlideView(this.work, this.page, {super.key});
  final TextWork work;
  final int page;

  static int count(TextWork w) => w.sections.length + 1;

  @override
  Widget build(BuildContext context) {
    final p = styleColors(context.mx, work.style);
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: FittedBox(
        child: SizedBox(
          width: 640,
          height: 360,
          child: MediaQuery.withNoTextScaling(
            child: ColoredBox(color: p.bg, child: page == 0 ? _cover(p) : _section(p, work.sections[page - 1])),
          ),
        ),
      ),
    );
  }

  Widget _cover(({Color bg, Color fg, Color hi, Color soft}) p) => Stack(children: [
        Positioned.fill(child: CustomPaint(painter: _CoverThread(p.hi))),
        Positioned(
          left: 44,
          right: 150,
          bottom: 42,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(work.title,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: MxType.title(work.title.length > 42 ? 40 : 52, color: p.fg, weight: FontWeight.w700, height: 1.02)),
            if (work.lead.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(work.lead, maxLines: 3, overflow: TextOverflow.ellipsis, style: MxType.text(18, color: p.fg)),
            ],
          ]),
        ),
      ]);

  Widget _section(({Color bg, Color fg, Color hi, Color soft}) p, Section s) {
    final labelled = s.points.length > 1 && s.points.length <= 3 && s.points.every((x) => splitPoint(x).$1 != null && !TextWork.isBlank(x));
    final long = s.points.fold(0, (n, x) => n + x.length);
    final size = s.points.length > 5 || long > 330 ? 15.0 : 18.5;
    final heading = Text(s.heading,
        maxLines: 2, overflow: TextOverflow.ellipsis, style: MxType.title(s.points.isEmpty ? 52 : 34, color: p.fg, weight: FontWeight.w700));
    if (s.points.isEmpty) return Padding(padding: const EdgeInsets.all(44), child: Align(alignment: Alignment.centerLeft, child: heading));
    return Padding(
      padding: const EdgeInsets.fromLTRB(44, 36, 44, 30),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        heading,
        const SizedBox(height: 20),
        Expanded(
          child: labelled
              ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final (i, x) in s.points.indexed)
                    Expanded(
                      child: Container(
                        margin: EdgeInsets.only(left: i == 0 ? 0 : 14),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(color: p.soft, borderRadius: BorderRadius.circular(16)),
                        child: Align(alignment: Alignment.topLeft, child: _fit(PointText(x, size: 18, color: p.fg, hi: p.hi, stacked: true), 150)),
                      ),
                    ),
                ])
              : _fit(
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    for (final x in s.points)
                      Padding(padding: const EdgeInsets.only(bottom: 13), child: PointText(x, size: size, color: p.fg, hi: p.hi)),
                  ]),
                  552),
        ),
      ]),
    );
  }

  /// Shrinks long text instead of cutting it.
  Widget _fit(Widget child, double width) => FittedBox(
      fit: BoxFit.scaleDown, alignment: Alignment.topLeft, child: ConstrainedBox(constraints: BoxConstraints(maxWidth: width), child: child));
}

class _CoverThread extends CustomPainter {
  const _CoverThread(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawPath(
        Path()
          ..moveTo(300, -10)
          ..cubicTo(330, 90, 480, 60, 520, 110)
          ..cubicTo(570, 175, 470, 215, 462, 150)
          ..cubicTo(456, 90, 600, 90, 588, 210)
          ..cubicTo(580, 280, 560, 300, 570, 330),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(_CoverThread o) => o.color != color;
}

/// The website as it will look, at phone or desktop width.
class SiteView extends StatelessWidget {
  const SiteView(this.work, {super.key, this.desktop = false, this.onSection});
  final TextWork work;
  final bool desktop;

  /// Called with a section index, or -1 for the opening block.
  final ValueChanged<int>? onSection;

  @override
  Widget build(BuildContext context) {
    final p = styleColors(context.mx, work.style), page = styleColors(context.mx, 1);
    final pad = desktop ? 64.0 : 24.0;
    Widget tap(int i, Widget child) =>
        onSection == null ? child : Semantics(button: true, label: 'Edit', child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => onSection!(i), child: child));
    return MediaQuery.withNoTextScaling(
      child: SizedBox(
        width: desktop ? 1100 : 390,
        child: ColoredBox(
          color: page.bg,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            tap(
              -1,
              Container(
                color: p.bg,
                padding: EdgeInsets.fromLTRB(pad, 22, pad, desktop ? 90 : 56),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Wrap(spacing: 18, runSpacing: 6, children: [
                    for (final s in work.sections.take(desktop ? 6 : 3))
                      Text(s.heading, style: MxType.text(14, color: p.fg)),
                  ]),
                  SizedBox(height: desktop ? 100 : 60),
                  Text(work.title, style: MxType.title(desktop ? 68 : 40, color: p.fg, weight: FontWeight.w700, height: 1.04)),
                  const SizedBox(height: 16),
                  Text(work.lead, style: MxType.text(desktop ? 21 : 17, color: p.fg)),
                ]),
              ),
            ),
            for (final (i, s) in work.sections.indexed)
              tap(
                i,
                Container(
                  padding: EdgeInsets.symmetric(horizontal: pad, vertical: desktop ? 60 : 38),
                  decoration: BoxDecoration(
                      color: page.bg, border: i == 0 ? null : Border(top: BorderSide(color: context.mx.line))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.heading, style: MxType.title(desktop ? 38 : 27, color: page.fg, weight: FontWeight.w700)),
                    const SizedBox(height: 20),
                    if (desktop)
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        for (final x in s.points)
                          Expanded(child: Padding(padding: const EdgeInsets.only(right: 24), child: PointText(x, size: 17, color: page.fg, hi: page.hi, stacked: true))),
                      ])
                    else
                      for (final x in s.points)
                        Padding(padding: const EdgeInsets.only(bottom: 16), child: PointText(x, size: 16, color: page.fg, hi: page.hi, stacked: true)),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// A document set for reading.
class DocView extends StatelessWidget {
  const DocView(this.work, {super.key, this.onSection});
  final TextWork work;
  final ValueChanged<int>? onSection;

  @override
  Widget build(BuildContext context) {
    final p = styleColors(context.mx, work.style);
    Widget tap(int i, Widget child) => onSection == null
        ? child
        : Material(
            color: Colors.transparent,
            child: InkWell(borderRadius: BorderRadius.circular(12), onTap: () => onSection!(i), child: child));
    return Container(
      color: p.bg,
      padding: const EdgeInsets.fromLTRB(18, 30, 18, 34),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        tap(
          -1,
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(work.title, style: MxType.title(32, color: p.fg, weight: FontWeight.w700)),
              if (work.lead.isNotEmpty) ...[const SizedBox(height: 10), Text(work.lead, style: MxType.text(17, color: p.fg))],
            ]),
          ),
        ),
        for (final (i, s) in work.sections.indexed)
          tap(
            i,
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 20, 8, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.heading, style: MxType.title(21, color: p.hi)),
                const SizedBox(height: 10),
                for (final x in s.points) Padding(padding: const EdgeInsets.only(bottom: 9), child: PointText(x, size: 15.5, color: p.fg, hi: p.hi)),
              ]),
            ),
          ),
      ]),
    );
  }
}
