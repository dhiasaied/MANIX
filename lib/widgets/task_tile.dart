import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../domain/task.dart';
import '../state/workspace.dart';
import 'common.dart';
import 'logo.dart';

class TaskTile extends StatelessWidget {
  const TaskTile(this.task, {super.key});
  final AgentTask task;

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    final now = context.read<Workspace>().clock();
    final state = task.state(now);
    final run = task.lastRun;
    final at = run.position(now).floor();
    final line = switch (state) {
      RunState.working => run.plan[at.clamp(0, run.plan.length - 1)].title,
      RunState.done => ago(task.touchedAt, now),
      RunState.stopped => 'Stopped at step ${at + 1} of ${run.plan.length}',
    };
    return Pane(
      onTap: () => context.push('/task/${task.id}'),
      onLongPress: () => showTaskMenu(context, task),
      padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
      child: Row(children: [
        CapIcon(task.kind),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(task.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 3),
            Text(line, maxLines: 1, overflow: TextOverflow.ellipsis, style: MxType.text(13.5, color: c.inkSoft)),
          ]),
        ),
        const SizedBox(width: 8),
        if (state == RunState.working)
          const BusyMark(size: 24)
        else if (state == RunState.done && !task.seen)
          Semantics(label: 'New', child: Container(width: 10, height: 10, decoration: BoxDecoration(color: c.main, shape: BoxShape.circle)))
        else if (task.pinned)
          Icon(Icons.push_pin_rounded, size: 18, color: c.inkSoft),
        IconButton(
            tooltip: 'More for ${task.title}',
            onPressed: () => showTaskMenu(context, task),
            icon: Icon(Icons.more_vert_rounded, color: c.inkSoft)),
      ]),
    );
  }
}

Future<void> showTaskMenu(BuildContext context, AgentTask task, {VoidCallback? onRemoved}) async {
  final ws = context.read<Workspace>();
  final pick = await openSheet<String>(
    context,
    Builder(
      builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(task.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        for (final (id, icon, label) in [
          ('pin', Icons.push_pin_outlined, task.pinned ? 'Unpin' : 'Pin to the top'),
          ('rename', Icons.edit_outlined, 'Rename'),
          ('remove', Icons.delete_outline_rounded, 'Remove'),
        ])
          ListTile(contentPadding: EdgeInsets.zero, leading: Icon(icon), title: Text(label), onTap: () => Navigator.pop(context, id)),
      ]),
    ),
  );
  if (!context.mounted) return;
  switch (pick) {
    case 'pin':
      ws.togglePin(task.id);
    case 'rename':
      final t = await askText(context, title: 'Rename task', initial: task.title);
      if (t != null) ws.rename(task.id, t);
    case 'remove':
      final messenger = ScaffoldMessenger.of(context);
      final undo = ws.remove(task.id);
      onRemoved?.call();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: const Text('Task removed'), action: SnackBarAction(label: 'Undo', onPressed: undo)));
  }
}
