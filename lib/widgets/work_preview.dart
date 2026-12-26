import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../domain/capability.dart';
import '../domain/game_engine.dart';
import '../domain/work.dart';
import 'game_view.dart';
import 'poster_view.dart';
import 'sheet_views.dart';
import 'text_views.dart';

/// Where to crop from: text starts at the top left, pictures are centred.
Alignment previewAnchor(Work w) => w is PosterWork || w is GameWork ? Alignment.center : Alignment.topLeft;

/// A small, true picture of a piece of work: the same widgets as the
/// editors, scaled down and cropped to 16:10.
class WorkPreview extends StatelessWidget {
  const WorkPreview(this.work, {super.key});
  final Work work;

  @override
  Widget build(BuildContext context) {
    final w = work;
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: 1.6,
        child: ClipRect(
          child: IgnorePointer(
            child: switch (w) {
              TextWork(kind: Capability.slides) => ColoredBox(
                  color: styleColors(context.mx, w.style).bg, child: Center(child: SlideView(w, 0))),
              TextWork(kind: Capability.website) => _top(SiteView(w, desktop: true), 1100),
              TextWork() => _top(SizedBox(width: 460, child: DocView(w)), 460),
              SheetWork() => ColoredBox(color: context.mx.surface, child: _top(SheetGrid(w, maxRows: 7), 124 * 3.2)),
              PosterWork() => ColoredBox(
                  color: context.mx.sunken,
                  child: Center(child: Padding(padding: const EdgeInsets.all(10), child: PosterView(w)))),
              GameWork() => FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                      width: 200,
                      height: 248,
                      child: CustomPaint(painter: GamePainter(GameEngine(w, seed: 5), const AlwaysStoppedAnimation(0))))),
            },
          ),
        ),
      ),
    );
  }

  /// Shows the top of something tall at the width it was made for.
  Widget _top(Widget child, double width) => LayoutBuilder(
        builder: (_, box) => ClipRect(
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: 0,
            maxWidth: double.infinity,
            minHeight: 0,
            maxHeight: double.infinity,
            child: Transform.scale(scale: box.maxWidth / width, alignment: Alignment.topLeft, child: child),
          ),
        ),
      );
}
