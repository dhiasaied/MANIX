import 'package:flutter/material.dart';
import '../../app.dart';
import '../../core/theme.dart';
import '../../data/exporter.dart';
import '../../domain/capability.dart';
import '../../domain/work.dart';
import '../../widgets/common.dart';
import '../../widgets/text_views.dart';
import 'section_sheet.dart';

enum _Mode { phone, desktop, code, parts }

/// Editor for websites, documents and research briefs.
class PageEditor extends StatefulWidget {
  const PageEditor(this.work, this.onChange, {super.key});
  final TextWork work;
  final void Function(Work) onChange;

  @override
  State<PageEditor> createState() => _PageEditorState();
}

class _PageEditorState extends State<PageEditor> {
  _Mode _mode = _Mode.phone;
  TextWork get w => widget.work;

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    final site = w.kind == Capability.website;
    void edit(int i) => editPart(context, w, i, widget.onChange);
    Widget pick(_Mode m, String label, IconData icon) => Pick(label: label, icon: icon, on: _mode == m, onTap: () => setState(() => _mode = m));
    return Column(children: [
      PickRow(inset: 14, children: [
        pick(_Mode.phone, site ? 'Phone' : 'Read', site ? Icons.smartphone_rounded : Icons.chrome_reader_mode_outlined),
        if (site) pick(_Mode.desktop, 'Desktop', Icons.desktop_windows_outlined),
        pick(_Mode.code, site ? 'HTML' : 'Markdown', Icons.code_rounded),
        pick(_Mode.parts, 'Parts', Icons.reorder_rounded),
      ]),
      const SizedBox(height: 12),
      Expanded(
        child: switch (_mode) {
          _Mode.code => Container(
              width: double.infinity,
              color: c.surface,
              child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                  child: SelectableText(exportWork(w, context.palette).text, style: MxType.mono(12, color: c.ink)))),
          _Mode.parts => _Parts(w, widget.onChange, edit),
          _ => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 90),
              child: Measure(
                width: _mode == _Mode.desktop ? 1100 : (site ? 390 : 680),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: site
                      ? FittedBox(fit: BoxFit.fitWidth, child: SiteView(w, desktop: _mode == _Mode.desktop, onSection: edit))
                      : DocView(w, onSection: edit),
                ),
              ),
            ),
        },
      ),
    ]);
  }
}

class _Parts extends StatelessWidget {
  const _Parts(this.w, this.onChange, this.edit);
  final TextWork w;
  final void Function(Work) onChange;
  final ValueChanged<int> edit;

  @override
  Widget build(BuildContext context) => ReorderableListView.builder(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 90),
        buildDefaultDragHandles: false,
        header: Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            StylePicks(w, onChange),
            const SizedBox(height: 14),
            Text('Hold the handle to change the order.', style: MxType.text(13.5, color: context.mx.inkSoft)),
          ]),
        ),
        footer: OutlinedButton.icon(
            onPressed: () => onChange(w.copyWith(sections: [...w.sections, const Section('New section', ['Add: your first point'])])),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add a section')),
        itemCount: w.sections.length,
        onReorder: (from, to) {
          final s = [...w.sections];
          s.insert(to > from ? to - 1 : to, s.removeAt(from));
          onChange(w.copyWith(sections: s));
        },
        itemBuilder: (context, i) => Padding(
          key: ObjectKey(w.sections[i]),
          padding: const EdgeInsets.only(bottom: 8),
          child: Pane(
            onTap: () => edit(i),
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
            child: Row(children: [
              ReorderableDragStartListener(
                  index: i, child: const SizedBox.square(dimension: 44, child: Icon(Icons.drag_handle_rounded, semanticLabel: 'Move'))),
              Expanded(child: Text(w.sections[i].heading, style: Theme.of(context).textTheme.titleMedium)),
              IconButton(
                  tooltip: 'Delete ${w.sections[i].heading}',
                  onPressed: w.sections.length == 1 ? null : () => onChange(w.copyWith(sections: [...w.sections]..removeAt(i))),
                  icon: const Icon(Icons.delete_outline_rounded)),
            ]),
          ),
        ),
      );
}
