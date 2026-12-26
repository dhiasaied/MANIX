import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../data/sheet_math.dart';
import '../domain/capability.dart';
import '../domain/work.dart';

/// The grid. Cells and column titles report taps when callbacks are given.
class SheetGrid extends StatelessWidget {
  const SheetGrid(this.work, {super.key, this.selected, this.onCell, this.onColumn, this.maxRows, this.cellWidth = 124});
  final SheetWork work;
  final (int, int)? selected;
  final void Function(int row, int col)? onCell;
  final ValueChanged<int>? onColumn;
  final int? maxRows;
  final double cellWidth;

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    final math_ = SheetMath(work);
    final rows = math.min(maxRows ?? work.rows.length, work.rows.length);
    final right = [for (var i = 0; i < work.columns.length; i++) math_.isNumeric(i)];
    Widget cell(String t, int col, {TextStyle? style, Color? bg, bool on = false, VoidCallback? onTap}) => SizedBox(
          width: col == 0 ? cellWidth * 1.2 : cellWidth,
          height: 44,
          child: Material(
            color: bg ?? c.surface,
            shape: Border(
              right: BorderSide(color: on ? c.mainText : c.line, width: on ? 2 : 1),
              bottom: BorderSide(color: on ? c.mainText : c.line, width: on ? 2 : 1),
              left: on ? BorderSide(color: c.mainText, width: 2) : BorderSide.none,
              top: on ? BorderSide(color: c.mainText, width: 2) : BorderSide.none,
            ),
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Align(
                  alignment: right[col] ? Alignment.centerRight : Alignment.centerLeft,
                  child: Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: style ?? MxType.text(14, color: c.ink)),
                ),
              ),
            ),
          ),
        );
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisSize: MainAxisSize.min, children: [
        for (final (i, t) in work.columns.indexed)
          cell(t, i,
              bg: c.tag(Capability.sheet),
              style: MxType.text(14, color: c.onTag(Capability.sheet), weight: FontWeight.w600),
              onTap: onColumn == null ? null : () => onColumn!(i)),
      ]),
      for (var r = 0; r < rows; r++)
        Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < work.columns.length; i++)
            cell(math_.show(r, i), i,
                on: selected == (r, i),
                bg: work.rows[r].first.toLowerCase().startsWith('total') ? c.sunken : null,
                style: MxType.text(14,
                    color: math_.show(r, i) == '#ERROR' ? c.danger : c.ink,
                    weight: work.rows[r].first.toLowerCase().startsWith('total') ? FontWeight.w600 : FontWeight.w400),
                onTap: onCell == null ? null : () => onCell!(r, i)),
        ]),
    ]);
  }
}

/// Horizontal bars for one numeric column, with the values written out.
class SheetChart extends StatelessWidget {
  const SheetChart(this.work, this.column, {super.key});
  final SheetWork work;
  final int column;

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    final m = SheetMath(work);
    final data = [
      for (var r = 0; r < work.rows.length; r++)
        if (!work.rows[r].first.toLowerCase().startsWith('total'))
          if (m.number(r, column) case final v?) (work.rows[r].first, v),
    ];
    final top = data.fold(0.0, (a, b) => math.max(a, b.$2.abs()));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('${work.columns[column]} by ${work.columns.first.toLowerCase()}', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 14),
      for (final (label, v) in data)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: MxType.text(13.5, color: c.ink))),
              Text(showNumber(v), style: MxType.text(13.5, color: c.ink, weight: FontWeight.w600)),
            ]),
            const SizedBox(height: 5),
            LayoutBuilder(
              builder: (_, box) => AnimatedContainer(
                duration: context.calm ? Duration.zero : const Duration(milliseconds: 500),
                curve: Curves.easeOutCubic,
                height: 12,
                width: top == 0 ? 2 : math.max(2, box.maxWidth * v.abs() / top),
                decoration: BoxDecoration(color: v < 0 ? c.danger : c.main, borderRadius: BorderRadius.circular(4)),
              ),
            ),
          ]),
        ),
    ]);
  }
}
