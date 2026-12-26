import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../domain/work.dart';
import '../../widgets/common.dart';
import '../../widgets/poster_view.dart';

/// Tap a layer to select it, drag to move, pinch to resize and turn.
class PosterEditor extends StatefulWidget {
  const PosterEditor(this.work, this.onChange, {super.key});
  final PosterWork work;
  final void Function(Work, {bool record}) onChange;

  @override
  State<PosterEditor> createState() => _PosterEditorState();
}

class _PosterEditorState extends State<PosterEditor> {
  int? _pick;
  PosterItem? _from;

  PosterWork get w => widget.work;

  void _start(int i) {
    setState(() => _pick = i);
    _from = w.items[i];
    // One undo step for the whole drag.
    widget.onChange(w);
  }

  void _drag(int i, ScaleUpdateDetails d, double scale) {
    final now = w.items[i], from = _from;
    if (from == null) return;
    // Gestures are measured inside the turned layer, so turn them back.
    final v = Offset.fromDirection(d.focalPointDelta.direction + now.turn, d.focalPointDelta.distance) / scale;
    widget.onChange(
        w.put(
            i,
            now.copyWith(
              x: (now.x + v.dx).clamp(-.4, 1.4),
              y: (now.y + v.dy).clamp(-.4, PosterWork.ratio + .4),
              size: d.pointerCount > 1 ? (from.size * d.scale).clamp(.02, 1.6) : null,
              turn: d.pointerCount > 1 ? from.turn + d.rotation : null,
            )),
        record: false);
  }

  void _add(PosterShape s) {
    final text = s == PosterShape.text;
    widget.onChange(w.copyWith(items: [
      ...w.items,
      PosterItem(s, text: text ? 'New text' : '', x: text ? .1 : .5, y: .6, size: text ? .09 : .3, ink: w.paper == PosterInk.main ? PosterInk.spark : PosterInk.main),
    ]));
    setState(() => _pick = w.items.length);
  }

  void _order(int to) {
    final i = _pick!;
    final items = [...w.items];
    items.insert(to, items.removeAt(i));
    setState(() => _pick = to);
    widget.onChange(w.copyWith(items: items));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    final i = _pick != null && _pick! < w.items.length ? _pick : null;
    final item = i == null ? null : w.items[i];
    void set(PosterItem next) => widget.onChange(w.put(i!, next));
    return Column(children: [
      Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _pick = null),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Center(
              child: PosterView(
                w,
                selected: i,
                wrap: (n, scale, child) => GestureDetector(
                  onTap: () => setState(() => _pick = n),
                  onScaleStart: (_) => _start(n),
                  onScaleUpdate: (d) => _drag(n, d, scale),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
      Material(
        color: c.surface,
        shape: Border(top: BorderSide(color: c.line)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 10, 0, 10),
          child: item == null
              ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _Inks(label: 'Paper', value: w.paper, onPick: (k) => widget.onChange(w.copyWith(paper: k))),
                  const SizedBox(height: 8),
                  PickRow(inset: 14, children: [
                    for (final (s, icon, label) in const [
                      (PosterShape.text, Icons.title_rounded, 'Text'),
                      (PosterShape.disc, Icons.circle, 'Disc'),
                      (PosterShape.block, Icons.square_rounded, 'Block'),
                      (PosterShape.arch, Icons.door_front_door_outlined, 'Arch'),
                      (PosterShape.rays, Icons.wb_sunny_outlined, 'Rays'),
                    ])
                      OutlinedButton.icon(onPressed: () => _add(s), icon: Icon(icon, size: 18), label: Text(label)),
                  ]),
                ])
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _Inks(label: 'Colour', value: item.ink, onPick: (k) => set(item.copyWith(ink: k))),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(children: [
                      if (item.shape == PosterShape.text)
                        IconButton(
                            tooltip: 'Edit text',
                            onPressed: () async {
                              final t = await askText(context, title: 'Text', initial: item.text, lines: 3);
                              if (t != null && t.trim().isNotEmpty) set(item.copyWith(text: t.trim()));
                            },
                            icon: const Icon(Icons.edit_outlined)),
                      IconButton(tooltip: 'Smaller', onPressed: () => set(item.copyWith(size: math.max(.02, item.size * .9))), icon: const Icon(Icons.remove_rounded)),
                      IconButton(tooltip: 'Bigger', onPressed: () => set(item.copyWith(size: math.min(1.6, item.size * 1.1))), icon: const Icon(Icons.add_rounded)),
                      IconButton(tooltip: 'Turn left', onPressed: () => set(item.copyWith(turn: item.turn - math.pi / 24)), icon: const Icon(Icons.rotate_left_rounded)),
                      IconButton(tooltip: 'Turn right', onPressed: () => set(item.copyWith(turn: item.turn + math.pi / 24)), icon: const Icon(Icons.rotate_right_rounded)),
                      IconButton(tooltip: 'Send back', onPressed: i! > 0 ? () => _order(i - 1) : null, icon: const Icon(Icons.flip_to_back_rounded)),
                      IconButton(tooltip: 'Bring forward', onPressed: i < w.items.length - 1 ? () => _order(i + 1) : null, icon: const Icon(Icons.flip_to_front_rounded)),
                      IconButton(
                          tooltip: 'Delete layer',
                          onPressed: () {
                            setState(() => _pick = null);
                            widget.onChange(w.copyWith(items: [...w.items]..removeAt(i)));
                          },
                          icon: const Icon(Icons.delete_outline_rounded)),
                    ]),
                  ),
                ]),
        ),
      ),
    ]);
  }
}

class _Inks extends StatelessWidget {
  const _Inks({required this.label, required this.value, required this.onPick});
  final String label;
  final PosterInk value;
  final ValueChanged<PosterInk> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(children: [
        Expanded(child: Text(label, style: Theme.of(context).textTheme.titleMedium)),
        for (final k in PosterInk.values)
          Semantics(
            button: true,
            selected: k == value,
            label: '$label ${k.name}',
            child: InkResponse(
              onTap: () => onPick(k),
              radius: 24,
              child: Container(
                width: 44,
                height: 44,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: k == value ? c.mainText : Colors.transparent, width: 2.5)),
                child: DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, color: posterInk(c, k), border: Border.all(color: c.line))),
              ),
            ),
          ),
      ]),
    );
  }
}
