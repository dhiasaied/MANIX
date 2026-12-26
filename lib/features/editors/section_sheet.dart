import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../domain/work.dart';
import '../../widgets/common.dart';

/// Edits a heading and its points, one per line. Returns null when dismissed.
Future<Section?> editSection(BuildContext context, Section s, {String headingLabel = 'Heading', bool lead = false}) =>
    openSheet<Section>(context, _SectionSheet(s, headingLabel, lead));

class _SectionSheet extends StatefulWidget {
  const _SectionSheet(this.section, this.headingLabel, this.lead);
  final Section section;
  final String headingLabel;
  final bool lead;

  @override
  State<_SectionSheet> createState() => _SectionSheetState();
}

class _SectionSheetState extends State<_SectionSheet> {
  late final _heading = TextEditingController(text: widget.section.heading);
  late final _points = TextEditingController(text: widget.section.points.join('\n'));

  @override
  void dispose() {
    _heading.dispose();
    _points.dispose();
    super.dispose();
  }

  void _save() => Navigator.pop(
      context,
      Section(_heading.text.trim().isEmpty ? widget.section.heading : _heading.text.trim(),
          [for (final l in _points.text.split('\n')) if (l.trim().isNotEmpty) l.trim()]));

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(controller: _heading, decoration: InputDecoration(labelText: widget.headingLabel), maxLines: null),
        const SizedBox(height: 12),
        TextField(
            controller: _points,
            minLines: widget.lead ? 2 : 5,
            maxLines: 12,
            decoration: InputDecoration(labelText: widget.lead ? 'Opening line' : 'Points, one per line', alignLabelWithHint: true)),
        if (!widget.lead) ...[
          const SizedBox(height: 10),
          Text('Write “Label: text” to make the label stand out. Lines starting with “Add:” are reminders for you.',
              style: MxType.text(13.5, color: context.mx.inkSoft)),
        ],
        const SizedBox(height: 14),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ]);
}

/// Opens the right sheet for a part: -1 is the title and opening line.
Future<void> editPart(BuildContext context, TextWork w, int i, void Function(Work) onChange) async {
  if (i < 0) {
    final s = await editSection(context, Section(w.title, [w.lead]), headingLabel: 'Title', lead: true);
    if (s != null) onChange(w.copyWith(title: s.heading, lead: s.points.join(' ')));
    return;
  }
  final s = await editSection(context, w.sections[i]);
  if (s != null) onChange(w.copyWith(sections: [...w.sections]..[i] = s));
}

class StylePicks extends StatelessWidget {
  const StylePicks(this.work, this.onChange, {super.key});
  final TextWork work;
  final void Function(Work) onChange;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (final (i, s) in TextWork.styles.indexed) Pick(label: s, on: work.style == i, onTap: () => onChange(work.copyWith(style: i))),
      ]);
}
