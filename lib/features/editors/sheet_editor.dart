import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../data/on_device_agent.dart';
import '../../data/sheet_math.dart';
import '../../domain/work.dart';
import '../../widgets/common.dart';
import '../../widgets/sheet_views.dart';

class SheetEditor extends StatefulWidget {
  const SheetEditor(this.work, this.onChange, {super.key});
  final SheetWork work;
  final void Function(Work) onChange;

  @override
  State<SheetEditor> createState() => _SheetEditorState();
}

class _SheetEditorState extends State<SheetEditor> {
  (int, int) _at = (0, 0);
  int? _chart;
  final _cell = TextEditingController();
  final _focus = FocusNode();

  SheetWork get w => widget.work;
  int get _row => _at.$1.clamp(0, w.rows.length - 1);
  int get _col => _at.$2.clamp(0, w.columns.length - 1);

  @override
  void initState() {
    super.initState();
    _show();
    final m = SheetMath(w);
    for (var i = w.columns.length - 1; i > 0 && _chart == null; i--) {
      if (m.isNumeric(i)) _chart = i;
    }
  }

  @override
  void didUpdateWidget(SheetEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.work != w) _show();
  }

  @override
  void dispose() {
    _cell.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _show() => _cell.text = w.rows.isEmpty ? '' : w.rows[_row][_col];

  void _commit() {
    if (w.rows.isNotEmpty && w.rows[_row][_col] != _cell.text.trim()) widget.onChange(w.setCell(_row, _col, _cell.text.trim()));
  }

  void _select(int r, int c) {
    _commit();
    setState(() => _at = (r, c));
    _show();
  }

  Future<void> _column(int i) async {
    final m = SheetMath(w);
    final pick = await openSheet<String>(
      context,
      Builder(
        builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(w.columns[i], style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 6),
          for (final (id, icon, label, on) in [
            ('up', Icons.arrow_upward_rounded, 'Sort lowest first', true),
            ('down', Icons.arrow_downward_rounded, 'Sort highest first', true),
            ('chart', Icons.bar_chart_rounded, 'Show as chart', m.isNumeric(i)),
            ('name', Icons.edit_outlined, 'Rename column', true),
            ('drop', Icons.delete_outline_rounded, 'Delete column', w.columns.length > 1),
          ])
            ListTile(contentPadding: EdgeInsets.zero, enabled: on, leading: Icon(icon), title: Text(label), onTap: () => Navigator.pop(context, id)),
        ]),
      ),
    );
    if (!mounted || pick == null) return;
    switch (pick) {
      case 'up' || 'down':
        widget.onChange(sortSheet(w, i, down: pick == 'down'));
      case 'chart':
        setState(() => _chart = i);
      case 'name':
        final t = await askText(context, title: 'Column name', initial: w.columns[i]);
        if (t != null && t.trim().isNotEmpty) widget.onChange(w.copyWith(columns: [...w.columns]..[i] = t.trim()));
      case 'drop':
        setState(() => _chart = null);
        widget.onChange(w.copyWith(columns: [...w.columns]..removeAt(i), rows: [for (final r in w.rows) [...r]..removeAt(i)]));
    }
  }

  Future<void> _addColumn() async {
    final t = await askText(context, title: 'New column', hint: 'Name', action: 'Add');
    if (t != null && t.trim().isNotEmpty) {
      widget.onChange(w.copyWith(columns: [...w.columns, t.trim()], rows: [for (final r in w.rows) [...r, '']]));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    final chart = _chart != null && _chart! < w.columns.length ? _chart : null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: Row(children: [
          SizedBox(width: 46, child: Text(w.rows.isEmpty ? '' : '${columnName(_col)}${_row + 2}', style: MxType.title(18, color: c.mainText))),
          Expanded(
            child: TextField(
              controller: _cell,
              focusNode: _focus,
              enabled: w.rows.isNotEmpty,
              onSubmitted: (_) => _commit(),
              decoration: InputDecoration(
                hintText: 'Text, a number or =SUM(B2:B5)',
                suffixIcon: IconButton(
                    tooltip: 'Set cell',
                    onPressed: () {
                      _commit();
                      _focus.unfocus();
                    },
                    icon: const Icon(Icons.check_rounded)),
              ),
            ),
          ),
        ]),
      ),
      Expanded(
        child: ListView(padding: const EdgeInsets.only(bottom: 28), children: [
          Container(
            decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SheetGrid(w, selected: (_row, _col), onCell: _select, onColumn: _column),
            ),
          ),
          const SizedBox(height: 14),
          PickRow(inset: 14, children: [
            OutlinedButton.icon(onPressed: () => widget.onChange(OnDeviceAgent.addRow(w, const [])), icon: const Icon(Icons.add_rounded), label: const Text('Row')),
            OutlinedButton.icon(onPressed: _addColumn, icon: const Icon(Icons.add_rounded), label: const Text('Column')),
            OutlinedButton.icon(onPressed: () => widget.onChange(withTotals(w)), icon: const Icon(Icons.functions_rounded), label: const Text('Totals')),
            OutlinedButton.icon(
                onPressed: w.rows.length < 2 ? null : () => widget.onChange(w.copyWith(rows: [...w.rows]..removeAt(_row))),
                icon: const Icon(Icons.delete_outline_rounded),
                label: Text('Row ${_row + 2}')),
          ]),
          if (chart != null)
            Measure(child: Padding(padding: const EdgeInsets.fromLTRB(16, 28, 16, 0), child: SheetChart(w, chart))),
        ]),
      ),
    ]);
  }
}
