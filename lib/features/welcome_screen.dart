import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../domain/capability.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import '../widgets/logo.dart';

/// The first screen: the thread draws itself, then the capability tags fall
/// into a pile that can be pushed around.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));
  final _name = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.calm) {
      _c.value = 1;
    } else if (_c.value == 0) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _name.dispose();
    super.dispose();
  }

  void _start() => context.read<Workspace>().welcome(_name.text);

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Measure(
                width: 480,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const SizedBox(height: 28),
                    AnimatedBuilder(
                      animation: _c,
                      builder: (_, __) => Align(
                          alignment: Alignment.centerLeft,
                          child: ThreadMark(size: 76, progress: _c.value >= .4 ? 1 : Curves.easeInOut.transform(_c.value / .4))),
                    ),
                    const SizedBox(height: 22),
                    Text('Hand it over.\nGet it back finished.',
                        style: MxType.title(39, color: c.ink, weight: FontWeight.w700, height: 1.06)),
                    const SizedBox(height: 12),
                    Text('Describe a task. MANIX plans it, works through it and returns something you can open, edit and share.',
                        style: MxType.text(16, color: c.inkSoft)),
                    const SizedBox(height: 26),
                    TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _start(),
                      decoration: const InputDecoration(labelText: 'Your first name (optional)'),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: _start, child: const Text('Start')),
                    const SizedBox(height: 10),
                    Text('No account. Everything stays on this device.', style: MxType.text(13.5, color: c.inkSoft)),
                    const SizedBox(height: 20),
                    TagPile(_c),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TagPile extends StatefulWidget {
  const TagPile(this.fall, {super.key});
  final Animation<double> fall;

  @override
  State<TagPile> createState() => _TagPileState();
}

class _TagPileState extends State<TagPile> {
  /// Resting place (fractions of the pile) and tilt of each tag.
  static const _rest = <(double, double, double)>[
    (.78, .66, -.12), (.26, .20, -.2), (.74, .30, .08), (.19, .54, .1), (.30, .94, .04), (.74, .96, -.05), (.42, .73, .1), //
  ];
  final _moved = List.filled(Capability.values.length, Offset.zero);
  int? _held;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 250,
        child: LayoutBuilder(
          builder: (_, box) => AnimatedBuilder(
            animation: widget.fall,
            builder: (_, __) => Stack(clipBehavior: Clip.none, children: [
              for (final k in Capability.values) _tag(k, box.biggest),
            ]),
          ),
        ),
      );

  Widget _tag(Capability k, Size size) {
    final i = k.index;
    final (x, y, tilt) = _rest[i];
    final t = Interval(.3 + i * .05, math.min(1, .66 + i * .055), curve: Curves.bounceOut).transform(widget.fall.value);
    final held = _held == i;
    return AnimatedPositioned(
      duration: held || context.calm ? Duration.zero : const Duration(milliseconds: 620),
      curve: Curves.elasticOut,
      left: x * size.width + _moved[i].dx,
      top: y * (size.height - 40) - (1 - t) * 700 + _moved[i].dy,
      child: FractionalTranslation(
        translation: const Offset(-.5, 0),
        child: Transform.rotate(
          angle: tilt + (1 - t) * (i.isEven ? .7 : -.7) + _moved[i].dx * .002,
          child: GestureDetector(
            onPanStart: (_) => setState(() => _held = i),
            onPanUpdate: (d) => setState(() => _moved[i] += d.delta),
            onPanEnd: (_) => setState(() {
              _held = null;
              _moved[i] = Offset.zero;
            }),
            child: MediaQuery.withNoTextScaling(child: CapTag(k, size: 23)),
          ),
        ),
      ),
    );
  }
}
