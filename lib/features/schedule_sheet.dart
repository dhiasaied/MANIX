import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../domain/capability.dart';
import '../domain/schedule.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';

class ScheduleSheet extends StatefulWidget {
  const ScheduleSheet({super.key, this.prompt = '', this.kind});
  final String prompt;
  final Capability? kind;

  @override
  State<ScheduleSheet> createState() => _ScheduleSheetState();
}

class _ScheduleSheetState extends State<ScheduleSheet> {
  late final _prompt = TextEditingController(text: widget.prompt);
  Repeat _repeat = Repeat.weekdays;
  int _minute = 8 * 60;
  int _day = DateTime.monday;

  @override
  void dispose() {
    _prompt.dispose();
    super.dispose();
  }

  Future<void> _time() async {
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: _minute ~/ 60, minute: _minute % 60));
    if (t != null) setState(() => _minute = t.hour * 60 + t.minute);
  }

  void _save() {
    final ws = context.read<Workspace>();
    ws.addSchedule(_prompt.text, widget.kind ?? ws.agent.guess(_prompt.text), _repeat, _minute, _day);
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Repeat a task', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 14),
        TextField(
            controller: _prompt,
            minLines: 2,
            maxLines: 5,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(hintText: 'Write the weekly update for my team')),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final r in Repeat.values) Pick(label: r.label, on: r == _repeat, onTap: () => setState(() => _repeat = r)),
        ]),
        if (_repeat == Repeat.weekly) ...[
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var d = 1; d <= 7; d++)
              Pick(label: dayNames[d - 1].substring(0, 3), on: d == _day, onTap: () => setState(() => _day = d)),
          ]),
        ],
        const SizedBox(height: 14),
        OutlinedButton.icon(onPressed: _time, icon: const Icon(Icons.schedule_rounded), label: Text('At ${hhmm(_minute)}')),
        const SizedBox(height: 12),
        Text('It starts while MANIX is open. If the app was closed at that time, it starts the next time you open it.',
            style: MxType.text(13.5, color: context.mx.inkSoft)),
        const SizedBox(height: 14),
        FilledButton(onPressed: _prompt.text.trim().isEmpty ? null : _save, child: const Text('Schedule')),
      ]);
}
