import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../data/sheet_math.dart';
import '../data/templates.dart';
import '../domain/capability.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import '../widgets/composer.dart';
import '../widgets/logo.dart';
import '../widgets/task_tile.dart';
import 'schedule_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  Capability? _kind;
  String _material = '';

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _send(String prompt) async {
    final ws = context.read<Workspace>();
    final router = GoRouter.of(context);
    final material = _material, kind = _kind;
    setState(() {
      _material = '';
      _kind = null;
    });
    final t = await ws.start(prompt, kind: kind, material: material);
    router.push('/task/${t.id}');
  }

  Future<void> _attach() async {
    final t = await askText(context,
        title: 'Attach text or a table',
        initial: _material,
        hint: 'Paste notes, an outline with # headings, or rows copied from a spreadsheet',
        lines: 6,
        action: 'Attach');
    if (t != null && mounted) setState(() => _material = t.trim());
  }

  Future<void> _schedule() async {
    final done = await openSheet<bool>(context, ScheduleSheet(prompt: _text.text, kind: _kind));
    if (done != true || !mounted) return;
    _text.clear();
    say(context, 'Scheduled. Find it under Tasks.', action: 'Show', onAction: () => context.go('/tasks'));
  }

  Future<void> _pickDepth() async {
    final ws = context.read<Workspace>();
    final d = await openSheet<Depth>(
      context,
      Builder(
        builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('How far should I take it?', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          for (final d in Depth.values)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(d.label, style: Theme.of(context).textTheme.titleMedium),
              subtitle: Text('${d.about}. ${d.parts} parts.'),
              trailing: d == ws.depth ? Icon(Icons.check_rounded, color: context.mx.mainText) : null,
              onTap: () => Navigator.pop(context, d),
            ),
        ]),
      ),
    );
    if (d != null) ws.setDepth(d);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    final ws = context.watch<Workspace>();
    final recent = ws.tasks.take(3).toList();
    final lines = _material.isEmpty ? 0 : _material.split('\n').length;
    final ideas = _kind == null ? [for (final k in Capability.values.take(4)) starters[k]!.first] : starters[_kind]!;
    return ListView(padding: const EdgeInsets.only(bottom: 32), children: [
      Measure(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 12, 0),
            child: Row(children: [
              if (!context.wide) ...const [ThreadMark(size: 32), SizedBox(width: 8)],
              Expanded(
                  child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  style: TextButton.styleFrom(foregroundColor: c.ink, padding: const EdgeInsets.symmetric(horizontal: 8)),
                  onPressed: _pickDepth,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Flexible(child: Text(ws.depth.label, overflow: TextOverflow.ellipsis)),
                    const SizedBox(width: 2),
                    const Icon(Icons.expand_more_rounded, size: 20),
                  ]),
                ),
              )),
              IconButton(tooltip: 'Colours', onPressed: () => context.push('/colours'), icon: const Icon(Icons.format_paint_outlined)),
              IconButton(tooltip: 'Settings', onPressed: () => context.push('/settings'), icon: const Icon(Icons.settings_outlined)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 54, 20, 22),
            child: Text(ws.name.isEmpty ? 'What should I take off your hands?' : '${ws.name}, what should I take off your hands?',
                style: Theme.of(context).textTheme.headlineLarge),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Composer(
              controller: _text,
              focus: _focus,
              onSend: _send,
              hint: _kind == null ? 'Give MANIX a task' : 'Describe ${_kind!.article}',
              attachment: lines == 0
                  ? null
                  : Align(
                      alignment: Alignment.centerLeft,
                      child: InputChip(
                        avatar: Icon(Icons.notes_rounded, size: 18, color: c.ink),
                        label: Text(_materialLabel(lines)),
                        backgroundColor: c.sunken,
                        side: BorderSide.none,
                        onPressed: _attach,
                        deleteButtonTooltipMessage: 'Remove attachment',
                        onDeleted: () => setState(() => _material = ''),
                      ),
                    ),
              tools: [
                RoundButton(Icons.add_rounded, label: 'Attach text or a table', onTap: _attach),
                RoundButton(Icons.cable_rounded, label: 'Connections', onTap: () => context.push('/connections')),
                RoundButton(Icons.desktop_windows_outlined, label: 'Computer', onTap: () => context.push('/computer')),
                RoundButton(Icons.schedule_rounded, label: 'Schedule', onTap: _schedule),
              ],
            ),
          ),
          const SizedBox(height: 18),
          PickRow(children: [
            for (final k in Capability.values)
              Semantics(
                button: true,
                selected: _kind == k,
                child: GestureDetector(
                  onTap: () => setState(() => _kind = _kind == k ? null : k),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _kind == k ? c.onTag(k) : Colors.transparent, width: 2)),
                    child: CapTag(k, size: 17),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 14),
          for (final idea in ideas)
            InkWell(
              onTap: () {
                _text.text = idea;
                _text.selection = TextSelection.collapsed(offset: idea.length);
                _focus.requestFocus();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
                child: Row(children: [
                  Expanded(child: Text(idea, style: MxType.text(15, color: c.ink))),
                  const SizedBox(width: 12),
                  Icon(Icons.north_west_rounded, size: 18, color: c.inkSoft),
                ]),
              ),
            ),
          if (recent.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 28, 8, 8),
              child: Row(children: [
                Expanded(child: Text('Lately', style: Theme.of(context).textTheme.titleLarge)),
                TextButton(onPressed: () => context.go('/tasks'), child: const Text('All tasks')),
              ]),
            ),
            for (final t in recent) Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 8), child: TaskTile(t)),
          ],
        ]),
      ),
    ]);
  }

  String _materialLabel(int lines) {
    final t = readTable(_material);
    if (t.length > 1 && t.first.length > 1) return 'Table, ${t.length - 1} rows';
    return lines == 1 ? 'Text, 1 line' : 'Text, $lines lines';
  }
}
