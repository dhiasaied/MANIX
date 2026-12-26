import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../data/exporter.dart';
import '../domain/agent.dart';
import '../domain/task.dart';
import '../domain/work.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import '../widgets/work_preview.dart';

void showLiveView(BuildContext context, String id, {int? run, int? step}) =>
    openSheet<void>(context, _LiveSheet(id: id, run: run, step: step));

/// Watch the agent's desk live, or drag the slider to replay any moment.
class _LiveSheet extends StatefulWidget {
  const _LiveSheet({required this.id, this.run, this.step});
  final String id;
  final int? run;
  final int? step;

  @override
  State<_LiveSheet> createState() => _LiveSheetState();
}

class _LiveSheetState extends State<_LiveSheet> {
  /// Null means live.
  late double? _at = widget.step == null ? null : widget.step! + .92;

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    final ws = context.watch<Workspace>();
    final t = ws.task(widget.id);
    if (t == null) return const SizedBox();
    final run = widget.run == null ? t.lastRun : t.runs[widget.run!];
    final live = run.position(ws.clock());
    final at = math.min(_at ?? live, live);
    final i = at.floor().clamp(0, run.plan.length - 1);
    final working = run.state(ws.clock()) == RunState.working;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text(run.plan[i].title, style: Theme.of(context).textTheme.titleLarge)),
        if (working) Pick(label: 'Live', on: _at == null, onTap: () => setState(() => _at = _at == null ? live : null)),
      ]),
      const SizedBox(height: 2),
      Text(run.plan[i].detail, style: MxType.text(14.5, color: c.inkSoft)),
      const SizedBox(height: 14),
      ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: AspectRatio(aspectRatio: 1.5, child: FittedBox(child: SizedBox(width: 330, height: 220, child: LiveDesk(run, at))))),
      const SizedBox(height: 8),
      Slider(
        value: at,
        max: math.max(.01, live),
        onChanged: (v) => setState(() => _at = v),
        semanticFormatterCallback: (v) => 'Step ${v.floor() + 1} of ${run.plan.length}',
      ),
      for (final (n, p) in run.plan.indexed)
        ListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          enabled: n <= live,
          leading: Icon(n < live.floor() ? Icons.check_circle_rounded : (n == live.floor() ? Icons.adjust_rounded : Icons.circle_outlined),
              color: n < live ? c.mainText : c.inkSoft),
          title: Text(p.title, style: MxType.text(15, color: n <= live ? c.ink : c.inkSoft, weight: n == i ? FontWeight.w600 : FontWeight.w400)),
          onTap: () => setState(() => _at = math.min(n + .92, live)),
        ),
    ]);
  }
}

/// The picture of the desk at a moment of a run. It shows the text actually
/// being produced, so the replay matches the result.
class LiveDesk extends StatelessWidget {
  const LiveDesk(this.run, this.at, {super.key});
  final Run run;
  final double at;

  static const _bg = Color(0xFF1B171D), _fg = Color(0xFFF3EFF3), _dim = Color(0xFFA79FA9);

  @override
  Widget build(BuildContext context) {
    final i = at.floor().clamp(0, run.plan.length - 1);
    final step = run.plan[i];
    final f = at >= run.plan.length ? 1.0 : (at - i).clamp(0.0, 1.0);
    final work = run.outcome?.work;
    return MediaQuery.withNoTextScaling(
      child: ColoredBox(
        color: _bg,
        child: work == null
            ? const SizedBox()
            : switch (step.desk) {
                Desk.reading => _typed('${run.instruction}\n\n${step.detail}', f * 1.3, big: true),
                Desk.writing => _typed(plainText(work), f),
                Desk.team => _team(context, work, f),
                Desk.layout => _layout(context, work, f),
                Desk.checking => _checks(context, work, f),
              },
      ),
    );
  }

  Widget _typed(String text, double f, {bool big = false}) {
    final n = (text.length * f.clamp(0.0, 1.0)).round();
    return Padding(
      padding: const EdgeInsets.all(16),
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.bottomLeft,
          maxHeight: double.infinity,
          child: Align(
            alignment: Alignment.topLeft,
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 188),
              child: Text.rich(TextSpan(text: text.substring(0, n), children: const [TextSpan(text: '▌')]),
                  style: MxType.mono(big ? 12.5 : 10.5, color: _fg)),
            ),
          ),
        ),
      ),
    );
  }

  /// Research helpers, each on its own question.
  Widget _team(BuildContext context, Work work, double f) {
    final parts = work is TextWork ? work.sections : const <Section>[];
    final c = context.mx;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: Column(children: [
        for (final (i, s) in parts.take(9).indexed)
          Expanded(
            child: Row(children: [
              Expanded(flex: 5, child: Text(s.heading, maxLines: 1, overflow: TextOverflow.ellipsis, style: MxType.text(11, color: _fg, height: 1.1))),
              const SizedBox(width: 10),
              Expanded(
                flex: 4,
                child: LinearProgressIndicator(
                  value: (f * (1.05 + (i * 37 % 10) / 14)).clamp(0.0, 1.0),
                  minHeight: 6,
                  color: c.spark,
                  backgroundColor: const Color(0xFF3A343D),
                ),
              ),
            ]),
          ),
      ]),
    );
  }

  Widget _layout(BuildContext context, Work work, double f) => Padding(
        padding: const EdgeInsets.all(18),
        child: Center(
          child: Stack(children: [
            WorkPreview(work),
            Positioned.fill(
              child: FractionallySizedBox(
                alignment: Alignment.centerRight,
                widthFactor: 1 - f,
                child: Container(decoration: BoxDecoration(color: _bg, border: Border(left: BorderSide(color: context.mx.spark, width: 3)))),
              ),
            ),
          ]),
        ),
      );

  Widget _checks(BuildContext context, Work work, double f) {
    final items = checksFor(work);
    final shown = (items.length * f * 1.2).ceil().clamp(0, items.length);
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final (label, value) in items.take(shown))
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Row(children: [
              Icon(Icons.check_rounded, size: 16, color: context.mx.spark),
              const SizedBox(width: 9),
              Expanded(child: Text(label, style: MxType.text(12.5, color: _dim, height: 1.2))),
              Text(value, style: MxType.text(12.5, color: _fg, weight: FontWeight.w600, height: 1.2)),
            ]),
          ),
      ]),
    );
  }
}

/// Measured from the piece itself.
List<(String, String)> checksFor(Work work) => switch (work) {
      TextWork() => [
          ('Parts', '${work.sections.length}'),
          ('Empty parts', '${work.sections.where((s) => s.points.isEmpty).length}'),
          ('Words', '${plainText(work).split(RegExp(r'\s+')).where((w) => w.contains(RegExp(r'\w'))).length}'),
          ('Repeated headings', '${work.sections.length - {for (final s in work.sections) s.heading.toLowerCase()}.length}'),
          ('Facts for you to add', '${work.blanks}'),
        ],
      SheetWork() => [
          ('Rows', '${work.rows.length}'),
          ('Columns', '${work.columns.length}'),
          ('Formulas', '${work.rows.expand((r) => r).where((c) => c.startsWith('=')).length}'),
          ('Empty cells', '${work.rows.expand((r) => r).where((c) => c.isEmpty).length}'),
        ],
      PosterWork() => [
          ('Layers', '${work.items.length}'),
          ('Words', '${plainText(work).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length}'),
        ],
      GameWork() => [
          ('To collect', '${work.goal} ${work.world.prize}'),
          ('Hazards', '${work.hazards} ${work.world.hazard}'),
          ('Speed', '${work.speed.toStringAsFixed(1)}x'),
        ],
    };
