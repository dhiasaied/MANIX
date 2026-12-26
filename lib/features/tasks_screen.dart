import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../domain/schedule.dart';
import '../domain/task.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import '../widgets/task_tile.dart';
import 'schedule_sheet.dart';
import 'shell.dart';

enum _View { all, working, scheduled }

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  _View _view = _View.all;
  bool _searching = false;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>();
    final now = ws.clock();
    final q = _query.toLowerCase();
    final tasks = [
      for (final t in ws.tasks)
        if ((_view != _View.working || t.state(now) == RunState.working) &&
            (q.isEmpty || t.title.toLowerCase().contains(q) || t.kind.label.toLowerCase().contains(q)))
          t,
    ];
    return Measure(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TabHeader('Tasks', trailing: [
          IconButton(
            tooltip: _searching ? 'Close search' : 'Search tasks',
            onPressed: () => setState(() {
              _searching = !_searching;
              _query = '';
            }),
            icon: Icon(_searching ? Icons.close_rounded : Icons.search_rounded),
          ),
        ]),
        if (_searching)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: TextField(
                autofocus: true,
                onChanged: (v) => setState(() => _query = v.trim()),
                decoration: const InputDecoration(hintText: 'Search by title or kind')),
          ),
        PickRow(children: [
          Pick(label: 'All', on: _view == _View.all, onTap: () => setState(() => _view = _View.all)),
          Pick(label: 'Working', on: _view == _View.working, onTap: () => setState(() => _view = _View.working)),
          Pick(label: 'Scheduled', on: _view == _View.scheduled, onTap: () => setState(() => _view = _View.scheduled)),
        ]),
        const SizedBox(height: 14),
        Expanded(
          child: _view == _View.scheduled
              ? _Schedules(ws)
              : tasks.isEmpty
                  ? ListView(children: [
                      EmptyNote(
                        title: q.isNotEmpty ? 'No task matches “$_query”' : (_view == _View.working ? 'Nothing is running' : 'No tasks yet'),
                        text: q.isNotEmpty ? 'Try a shorter word.' : 'Tasks you hand over appear here with their progress.',
                        action: q.isNotEmpty ? null : 'New task',
                        onAction: () => context.go('/'),
                      ),
                    ])
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                      itemCount: tasks.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) => TaskTile(tasks[i], key: ValueKey(tasks[i].id)),
                    ),
        ),
      ]),
    );
  }
}

class _Schedules extends StatelessWidget {
  const _Schedules(this.ws);
  final Workspace ws;

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    void add() => openSheet<bool>(context, const ScheduleSheet());
    if (ws.schedules.isEmpty) {
      return ListView(children: [
        EmptyNote(title: 'Nothing scheduled', text: 'Have a task start by itself every day, on weekdays or once a week.', action: 'Schedule a task', onAction: add),
      ]);
    }
    final now = ws.clock();
    return ListView(padding: const EdgeInsets.fromLTRB(14, 0, 14, 24), children: [
      for (final s in ws.schedules)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Pane(
            padding: const EdgeInsets.fromLTRB(12, 12, 8, 6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                CapIcon(s.kind),
                const SizedBox(width: 14),
                Expanded(child: Text(s.prompt, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium)),
                Switch(value: s.on, onChanged: (v) => ws.switchSchedule(s.id, v)),
              ]),
              Row(children: [
                const SizedBox(width: 58),
                Expanded(child: Text(_when(s, now), style: MxType.text(13.5, color: c.inkSoft))),
                IconButton(tooltip: 'Delete schedule', onPressed: () => ws.removeSchedule(s.id), icon: Icon(Icons.delete_outline_rounded, color: c.inkSoft)),
              ]),
            ]),
          ),
        ),
      const SizedBox(height: 8),
      OutlinedButton.icon(onPressed: add, icon: const Icon(Icons.add_rounded), label: const Text('Schedule a task')),
    ]);
  }

  static String _when(Schedule s, DateTime now) {
    final label = s.repeat == Repeat.weekly ? 'Every ${dayNames[s.weekday - 1]}' : s.repeat.label;
    if (!s.on) return '$label at ${hhmm(s.minute)}, paused';
    final n = s.next(now);
    final day = n.day == now.day && n.difference(now).inHours < 24 ? 'today' : dayNames[n.weekday - 1];
    return '$label at ${hhmm(s.minute)}. Next: $day';
  }
}
