import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../domain/capability.dart';
import '../domain/work.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import 'editors/deck_editor.dart';
import 'editors/game_editor.dart';
import 'editors/page_editor.dart';
import 'editors/poster_editor.dart';
import 'editors/sheet_editor.dart';
import 'share_sheet.dart';
import 'shell.dart';

/// Opens a finished piece in the editor for its kind. Every change is saved
/// at once and can be undone.
class WorkScreen extends StatefulWidget {
  const WorkScreen(this.id, {super.key});
  final String id;

  @override
  State<WorkScreen> createState() => _WorkScreenState();
}

class _WorkScreenState extends State<WorkScreen> {
  final _undo = <Work>[];
  final _redo = <Work>[];

  void _change(Work next, {bool record = true}) {
    final ws = context.read<Workspace>();
    final now = ws.task(widget.id)?.work;
    if (now == null) return;
    if (record) {
      setState(() {
        _undo.add(now);
        if (_undo.length > 60) _undo.removeAt(0);
        _redo.clear();
      });
    }
    ws.saveWork(widget.id, next);
  }

  void _step(List<Work> from, List<Work> to) {
    final ws = context.read<Workspace>();
    final now = ws.task(widget.id)?.work;
    if (now == null || from.isEmpty) return;
    setState(() => to.add(now));
    ws.saveWork(widget.id, from.removeLast());
  }

  Future<void> _rename(Work work) async {
    final t = await askText(context, title: 'Title', initial: work.title);
    if (t != null && t.trim().isNotEmpty) _change(work.retitle(t.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final work = context.select<Workspace, Work?>((w) => w.task(widget.id)?.work);
    if (work == null) return const MissingScreen();
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => _rename(work),
          child: Padding(padding: const EdgeInsets.all(8), child: Text(work.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
        ),
        actions: [
          IconButton(tooltip: 'Undo', onPressed: _undo.isEmpty ? null : () => _step(_undo, _redo), icon: const Icon(Icons.undo_rounded)),
          IconButton(tooltip: 'Redo', onPressed: _redo.isEmpty ? null : () => _step(_redo, _undo), icon: const Icon(Icons.redo_rounded)),
          IconButton(tooltip: 'Share', onPressed: () => showShare(context, work), icon: const Icon(Icons.ios_share_rounded)),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: work is GameWork || work is PosterWork || work is SheetWork
          ? null
          : FloatingActionButton.small(
              heroTag: null,
              tooltip: 'Ask MANIX for a change',
              onPressed: () => context.canPop() ? context.pushReplacement('/task/${widget.id}') : context.go('/task/${widget.id}'),
              child: const Icon(Icons.chat_outlined),
            ),
      body: SafeArea(
        child: switch (work) {
          TextWork(kind: Capability.slides) => DeckEditor(work, _change),
          TextWork() => PageEditor(work, _change),
          SheetWork() => SheetEditor(work, _change),
          PosterWork() => PosterEditor(work, _change),
          GameWork() => GameEditor(work, _change),
        },
      ),
    );
  }
}
