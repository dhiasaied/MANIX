import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../domain/task.dart';
import '../domain/work.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import '../widgets/composer.dart';
import '../widgets/logo.dart';
import '../widgets/task_tile.dart';
import '../widgets/work_preview.dart';
import 'live_view.dart';
import 'shell.dart';

/// One task as a thread: what was asked, each step as a knot, the piece at
/// the end, and further rounds below it.
class TaskScreen extends StatefulWidget {
  const TaskScreen(this.id, {super.key});
  final String id;

  @override
  State<TaskScreen> createState() => _TaskScreenState();
}

class _TaskScreenState extends State<TaskScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  int _rows = 0;

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Follows new steps, unless the person has scrolled up to read.
  void _follow(int rows) {
    if (rows == _rows) return;
    final first = _rows == 0;
    _rows = rows;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      context.read<Workspace>().markSeen(widget.id);
      final p = _scroll.position;
      if (!first && p.maxScrollExtent - p.pixels > 420) return;
      context.calm || first
          ? p.jumpTo(p.maxScrollExtent)
          : p.animateTo(p.maxScrollExtent, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>();
    final t = ws.task(widget.id);
    if (t == null) return const MissingScreen();
    final now = ws.clock();
    final state = t.state(now);
    final last = t.lastRun;
    final at = last.position(now);
    _follow(t.runs.length * 100 + at.floor() + (state == RunState.done ? 50 : 0));
    return Scaffold(
      appBar: AppBar(
        title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
              tooltip: 'Task options',
              onPressed: () => showTaskMenu(context, t, onRemoved: () => context.canPop() ? context.pop() : context.go('/')),
              icon: const Icon(Icons.more_vert_rounded)),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              child: Measure(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final (i, run) in t.runs.indexed) _RunView(task: t, run: run, now: now, last: i == t.runs.length - 1),
                ]),
              ),
            ),
          ),
          Measure(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (state == RunState.working) _Dock(t, at),
                Composer(
                  controller: _text,
                  compact: true,
                  hint: state == RunState.working ? 'Add a note while I work' : (t.work == null ? 'Tell me what to do differently' : 'Ask for a change'),
                  onStop: state == RunState.working ? () => ws.stop(t.id) : null,
                  onSend: (v) => ws.tell(t.id, v),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// What the agent is doing right now; opens the live view.
class _Dock extends StatelessWidget {
  const _Dock(this.task, this.at);
  final AgentTask task;
  final double at;

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    final plan = task.lastRun.plan;
    final i = at.floor().clamp(0, plan.length - 1);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Pane(
        radius: 24,
        onTap: () => showLiveView(context, task.id),
        padding: const EdgeInsets.all(8),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(width: 84, height: 56, child: FittedBox(child: SizedBox(width: 330, height: 220, child: LiveDesk(task.lastRun, at)))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(plan[i].title, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 7),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(value: at / plan.length, minHeight: 5, color: c.mainText, backgroundColor: c.line),
              ),
            ]),
          ),
          const SizedBox(width: 12),
          Text('${i + 1}/${plan.length}', style: MxType.text(13.5, color: c.inkSoft, weight: FontWeight.w600)),
          const SizedBox(width: 8),
          Icon(Icons.open_in_full_rounded, size: 18, color: c.inkSoft),
          const SizedBox(width: 6),
        ]),
      ),
    );
  }
}

class _RunView extends StatelessWidget {
  const _RunView({required this.task, required this.run, required this.now, required this.last});
  final AgentTask task;
  final Run run;
  final DateTime now;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    final state = run.state(now);
    final at = run.position(now);
    final shown = state == RunState.done ? run.plan.length : (at.floor() + 1).clamp(0, run.plan.length);
    final ws = context.read<Workspace>();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(left: 48, top: 10, bottom: 18),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
              color: c.main,
              borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20), topRight: Radius.circular(20), bottomLeft: Radius.circular(20), bottomRight: Radius.circular(6))),
          child: SelectableText(run.instruction, style: MxType.text(15.5, color: c.onMain)),
        ),
      ),
      for (var i = 0; i < shown; i++)
        _Knot(
          key: ValueKey('${run.startedAt}$i'),
          step: run.plan[i].title,
          detail: run.plan[i].detail,
          first: i == 0,
          state: i < at.floor() || state == RunState.done ? RunState.done : state,
          onTap: run.outcome == null ? null : () => showLiveView(context, task.id, run: task.runs.indexOf(run), step: i),
        ),
      if (state == RunState.stopped)
        Padding(
          padding: const EdgeInsets.only(left: 42, top: 4),
          child: Wrap(spacing: 10, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text('Stopped here.', style: MxType.text(15, color: c.inkSoft)),
            if (last) OutlinedButton(onPressed: () => ws.retry(task.id), child: const Text('Start again')),
          ]),
        ),
      if (state == RunState.done) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(42, 6, 0, 14),
          child: Text(run.outcome!.reply, style: MxType.text(16, color: c.ink)),
        ),
        _Hand(task: task, work: last ? (task.work ?? run.outcome!.work) : run.outcome!.work, last: last),
        const SizedBox(height: 8),
      ],
    ]);
  }
}

/// A step on the thread.
class _Knot extends StatelessWidget {
  const _Knot({super.key, required this.step, required this.detail, required this.first, required this.state, this.onTap});
  final String step, detail;
  final bool first;
  final RunState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    final busy = state == RunState.working;
    return TweenAnimationBuilder(
      tween: Tween(begin: context.calm ? 1.0 : 0.0, end: 1.0),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => CustomPaint(
        painter: _ThreadLine(c.mainText, c.spark, first: first, grow: t, done: state == RunState.done, stopped: state == RunState.stopped),
        child: Opacity(opacity: t, child: child),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(42, 9, 8, 11),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(step, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 1),
                Text(detail, style: MxType.text(14, color: c.inkSoft)),
              ]),
            ),
            if (busy) const BusyMark(size: 24),
          ]),
        ),
      ),
    );
  }
}

class _ThreadLine extends CustomPainter {
  const _ThreadLine(this.color, this.spark, {required this.first, required this.grow, required this.done, required this.stopped});
  final Color color, spark;
  final bool first, done, stopped;
  final double grow;

  static const x = 16.0, y = 21.0;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    if (!first) canvas.drawLine(const Offset(x, 0), Offset(x, y * grow), pen);
    if (done) {
      // The thread loops once round itself: a tied knot.
      final path = Path()
        ..moveTo(x, first ? y - 9 : y - 12)
        ..cubicTo(x, y - 3, x + 11, y - 5, x + 9, y + 3)
        ..cubicTo(x + 7, y + 10, x - 9, y + 8, x - 8, y)
        ..cubicTo(x - 7, y - 7, x, y - 2, x, y + 12);
      canvas.drawPath(path, pen);
      canvas.drawLine(const Offset(x, y + 12), Offset(x, y + 12 + (size.height - y - 12) * grow), pen);
    } else {
      canvas.drawCircle(const Offset(x, y), 9, Paint()..color = stopped ? color : spark);
      canvas.drawCircle(const Offset(x, y), 9, pen..strokeWidth = 3);
    }
  }

  @override
  bool shouldRepaint(_ThreadLine o) =>
      o.grow != grow || o.done != done || o.color != color || o.spark != spark || o.stopped != stopped;
}

/// The finished piece at the end of the thread.
class _Hand extends StatelessWidget {
  const _Hand({required this.task, required this.work, required this.last});
  final AgentTask task;
  final Work work;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    final ws = context.read<Workspace>();
    return Padding(
      padding: const EdgeInsets.only(left: 42),
      child: Pane(
        clip: true,
        padding: EdgeInsets.zero,
        onTap: last ? () => context.push('/work/${task.id}') : null,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (last) WorkPreview(work),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(work.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
                  Text(last ? work.kind.label : 'Earlier version', style: MxType.text(13.5, color: c.inkSoft)),
                ]),
              ),
              if (last)
                FilledButton(onPressed: () => context.push('/work/${task.id}'), child: const Text('Open'))
              else
                TextButton(
                  onPressed: () {
                    final before = task.work;
                    ws.saveWork(task.id, work);
                    say(context, 'That version is current again',
                        action: 'Undo', onAction: () => before == null ? null : ws.saveWork(task.id, before));
                  },
                  child: const Text('Restore'),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}
