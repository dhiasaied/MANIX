import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../data/exporter.dart';
import '../../domain/work.dart';
import '../../widgets/common.dart';
import '../../widgets/game_view.dart';

enum _Tab { play, rules, code }

class GameEditor extends StatefulWidget {
  const GameEditor(this.work, this.onChange, {super.key});
  final GameWork work;
  final void Function(Work, {bool record}) onChange;

  @override
  State<GameEditor> createState() => _GameEditorState();
}

class _GameEditorState extends State<GameEditor> {
  _Tab _tab = _Tab.play;

  void _finished(double seconds) {
    final t = (seconds * 10).round(), w = widget.work;
    if (w.best != 0 && w.best <= t) return;
    widget.onChange(w.copyWith(best: t), record: false);
    say(context, 'New best time');
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.work;
    return Column(children: [
      PickRow(inset: 14, children: [
        for (final (t, icon, label) in const [
          (_Tab.play, Icons.sports_esports_outlined, 'Play'),
          (_Tab.rules, Icons.tune_rounded, 'Rules'),
          (_Tab.code, Icons.data_object_rounded, 'Data'),
        ])
          Pick(label: label, icon: icon, on: _tab == t, onTap: () => setState(() => _tab = t)),
      ]),
      const SizedBox(height: 12),
      Expanded(
        child: switch (_tab) {
          _Tab.play => LayoutBuilder(
              builder: (_, box) => SingleChildScrollView(
                // The stick must not scroll the page.
                physics: box.maxHeight > 420 ? const NeverScrollableScrollPhysics() : null,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Center(
                  child: SizedBox(
                    width: ((box.maxHeight - 200) / 1.24).clamp(220.0, 520.0),
                    child: Column(children: [
                      GameView(w, onFinished: _finished),
                      if (w.best > 0) ...[
                        const SizedBox(height: 8),
                        Text('Best ${(w.best / 10).toStringAsFixed(1)} s', style: MxType.text(14, color: context.mx.inkSoft, height: 1.2)),
                      ],
                    ]),
                  ),
                ),
              ),
            ),
          _Tab.rules => _Rules(w, (n) => widget.onChange(n)),
          _Tab.code => SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: SizedBox(width: double.infinity, child: SelectableText(plainText(w), style: MxType.mono(13, color: context.mx.ink)))),
        },
      ),
    ]);
  }
}

class _Rules extends StatelessWidget {
  const _Rules(this.w, this.onChange);
  final GameWork w;
  final ValueChanged<GameWork> onChange;

  @override
  Widget build(BuildContext context) => Measure(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), children: [
          Text('World', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final g in GameWorld.values)
              Pick(label: g.label, on: g == w.world, onTap: () => onChange(w.copyWith(world: g, best: 0))),
          ]),
          const SizedBox(height: 22),
          _slide(context, '${w.goal} ${w.world.prize} to collect', w.goal.toDouble(), 3, 40, 37, (v) => w.copyWith(goal: v.round(), best: 0)),
          _slide(context, '${w.hazards} ${w.world.hazard}', w.hazards.toDouble(), 1, 9, 8, (v) => w.copyWith(hazards: v.round(), best: 0)),
          _slide(context, 'Speed ${w.speed.toStringAsFixed(1)}x', w.speed, .6, 2, 14, (v) => w.copyWith(speed: (v * 10).round() / 10, best: 0)),
          Text('Changing a rule clears the best time.', style: MxType.text(13.5, color: context.mx.inkSoft)),
        ]),
      );

  Widget _slide(BuildContext context, String label, double value, double min, double max, int steps, GameWork Function(double) make) =>
      _RuleSlider(label: label, value: value, min: min, max: max, steps: steps, onDone: (v) => onChange(make(v)));
}

class _RuleSlider extends StatefulWidget {
  const _RuleSlider({required this.label, required this.value, required this.min, required this.max, required this.steps, required this.onDone});
  final String label;
  final double value, min, max;
  final int steps;
  final ValueChanged<double> onDone;

  @override
  State<_RuleSlider> createState() => _RuleSliderState();
}

class _RuleSliderState extends State<_RuleSlider> {
  double? _moving;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.label, style: Theme.of(context).textTheme.titleMedium),
        Slider(
          value: (_moving ?? widget.value).clamp(widget.min, widget.max),
          min: widget.min,
          max: widget.max,
          divisions: widget.steps,
          label: (_moving ?? widget.value).toStringAsFixed(widget.max <= 2 ? 1 : 0),
          onChanged: (v) => setState(() => _moving = v),
          onChangeEnd: (v) {
            setState(() => _moving = null);
            widget.onDone(v);
          },
        ),
        const SizedBox(height: 10),
      ]);
}
