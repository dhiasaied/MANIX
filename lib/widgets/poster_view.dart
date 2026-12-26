import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/palette.dart';
import '../core/theme.dart';
import '../domain/work.dart';

Color posterInk(MxColors c, PosterInk i) => switch (i) {
      PosterInk.ink => const Color(0xFF1B171D),
      PosterInk.main => c.main,
      PosterInk.spark => c.spark,
      PosterInk.paper => const Color(0xFFF7F4F6),
    };

/// Draws the poster. Every layer is a widget so it can be hit and dragged.
class PosterView extends StatelessWidget {
  const PosterView(this.work, {super.key, this.selected, this.wrap});
  final PosterWork work;
  final int? selected;

  /// Lets the editor put gestures around each layer.
  final Widget Function(int index, double scale, Widget child)? wrap;

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 1 / PosterWork.ratio,
        child: LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth;
          return ClipRect(
            child: ColoredBox(
              color: posterInk(context.mx, work.paper),
              child: MediaQuery.withNoTextScaling(
                child: Stack(children: [for (final (i, item) in work.items.indexed) _layer(context, i, item, w)]),
              ),
            ),
          );
        }),
      );

  Widget _layer(BuildContext context, int i, PosterItem item, double w) {
    final color = posterInk(context.mx, item.ink);
    final text = item.shape == PosterShape.text;
    Widget child = text
        ? Text(item.text, softWrap: false, style: MxType.title(item.size * w, color: color, weight: FontWeight.w700, height: 1).copyWith(letterSpacing: -item.size * w * .02))
        : CustomPaint(size: Size.square(item.size * w), painter: _Shape(item.shape, color));
    if (selected == i) {
      child = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(border: Border.all(color: Colors.white, width: 3)),
        child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(border: Border.all(color: Colors.black, width: 1.5)),
            child: child),
      );
    }
    if (wrap != null) child = wrap!(i, w, child);
    child = Transform.rotate(angle: item.turn, alignment: text ? Alignment.topLeft : Alignment.center, child: child);
    final off = text ? 0.0 : item.size / 2;
    return Positioned(left: (item.x - off) * w, top: (item.y - off) * w, child: child);
  }
}

class _Shape extends CustomPainter {
  const _Shape(this.shape, this.color);
  final PosterShape shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    final s = size.width, h = s / 2;
    switch (shape) {
      case PosterShape.disc:
        canvas.drawCircle(Offset(h, h), h, p);
      case PosterShape.block:
        canvas.drawRect(Offset.zero & size, p);
      case PosterShape.arch:
        canvas.drawPath(
            Path()
              ..moveTo(0, s)
              ..lineTo(0, h)
              ..arcToPoint(Offset(s, h), radius: Radius.circular(h))
              ..lineTo(s, s)
              ..close(),
            p);
      case PosterShape.rays:
        canvas.translate(h, h);
        for (var r = 0; r < 12; r++) {
          canvas.drawPath(
              Path()
                ..moveTo(-s * .03, -h * .45)
                ..lineTo(-s * .055, -h)
                ..lineTo(s * .055, -h)
                ..lineTo(s * .03, -h * .45)
                ..close(),
              p);
          canvas.rotate(math.pi / 6);
        }
      case PosterShape.text:
        break;
    }
  }

  @override
  bool shouldRepaint(_Shape o) => o.color != color || o.shape != shape;
}
