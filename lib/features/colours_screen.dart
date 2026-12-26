import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/palette.dart';
import '../core/theme.dart';
import '../state/theme_controller.dart';
import '../widgets/common.dart';

enum _Role {
  main('Thread', 'Buttons, selections and the thread'),
  spark('Spark', 'Knots and highlights'),
  ground('Ground', 'The tint behind everything');

  const _Role(this.label, this.about);
  final String label, about;

  Color of(Palette p) => switch (this) { main => p.main, spark => p.spark, ground => p.ground };
  Palette set(Palette p, Color c) => switch (this) {
        main => p.copyWith(name: 'My colours', main: c),
        spark => p.copyWith(name: 'My colours', spark: c),
        ground => p.copyWith(name: 'My colours', ground: c),
      };
}

/// The colour studio. The app itself is the preview: every change applies
/// to all screens at once.
class ColoursScreen extends StatefulWidget {
  const ColoursScreen({super.key});

  @override
  State<ColoursScreen> createState() => _ColoursScreenState();
}

class _ColoursScreenState extends State<ColoursScreen> {
  _Role _role = _Role.main;
  late HSVColor _hsv = HSVColor.fromColor(_role.of(context.read<ThemeController>().palette));
  late final _hex = TextEditingController(text: hexOf(_hsv.toColor()));

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  void _read() {
    final color = _role.of(context.read<ThemeController>().palette);
    setState(() => _hsv = HSVColor.fromColor(color));
    _hex.text = hexOf(color);
  }

  void _apply(HSVColor v, {bool typed = false}) {
    final theme = context.read<ThemeController>();
    setState(() => _hsv = v);
    if (!typed) _hex.text = hexOf(v.toColor());
    theme.setPalette(_role.set(theme.palette, v.toColor()));
  }

  void _surprise() {
    final r = math.Random();
    final h = r.nextDouble() * 360;
    final gap = const [120.0, 150.0, 180.0, 210.0, 60.0][r.nextInt(5)];
    context.read<ThemeController>().setPalette(Palette(
          name: 'My colours',
          main: HSLColor.fromAHSL(1, h, .45 + r.nextDouble() * .3, .24 + r.nextDouble() * .1).toColor(),
          spark: HSLColor.fromAHSL(1, (h + gap) % 360, .7 + r.nextDouble() * .25, .68).toColor(),
          ground: HSLColor.fromAHSL(1, h, .14, .952).toColor(),
        ));
    _read();
  }

  Future<void> _paste() async {
    final theme = context.read<ThemeController>();
    final t = await askText(context, title: 'Use a colour code', hint: Palette.mulberry.encode(), action: 'Use');
    if (t == null || !mounted) return;
    final p = Palette.decode(t);
    if (p == null) {
      say(context, 'That is not a colour code. It looks like ${Palette.mulberry.encode()}.');
      return;
    }
    theme.setPalette(p);
    _read();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    final theme = context.watch<ThemeController>();
    final p = theme.palette;
    final wheel = Column(children: [
      Row(children: [
        for (final r in _Role.values)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(left: r.index == 0 ? 0 : 8),
              child: Semantics(
                button: true,
                selected: r == _role,
                child: Material(
                  color: r == _role ? c.surface : Colors.transparent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: r == _role ? c.mainText : c.line, width: r == _role ? 2 : 1)),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      _role = r;
                      _read();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                      child: Column(children: [
                        Container(width: 34, height: 34, decoration: BoxDecoration(color: r.of(p), shape: BoxShape.circle, border: Border.all(color: c.line))),
                        const SizedBox(height: 7),
                        Text(r.label, style: MxType.text(14.5, color: c.ink, weight: FontWeight.w600, height: 1.2)),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 10),
      Text(_role.about, textAlign: TextAlign.center, style: MxType.text(14, color: c.inkSoft)),
      const SizedBox(height: 16),
      ConstrainedBox(constraints: const BoxConstraints(maxWidth: 280), child: ColourWheel(value: _hsv, onChanged: _apply)),
      const SizedBox(height: 18),
      Row(children: [
        Icon(Icons.dark_mode_outlined, size: 20, color: c.inkSoft),
        Expanded(
            child: Slider(
                value: _hsv.value, onChanged: (v) => _apply(_hsv.withValue(v)), semanticFormatterCallback: (v) => 'Brightness ${(v * 100).round()}%')),
        Icon(Icons.light_mode_outlined, size: 20, color: c.inkSoft),
      ]),
      const SizedBox(height: 8),
      TextField(
        controller: _hex,
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9a-fA-F]')), LengthLimitingTextInputFormatter(6)],
        textCapitalization: TextCapitalization.characters,
        style: MxType.mono(16, color: c.ink),
        decoration: const InputDecoration(labelText: 'Hex', prefixText: '#'),
        onChanged: (v) {
          final color = parseHex(v);
          if (color != null) _apply(HSVColor.fromColor(color), typed: true);
        },
      ),
    ]);
    final sets = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Ready-made sets', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: .98,
        children: [
          for (final s in Palette.presets)
            Semantics(
              button: true,
              selected: s.sameColors(p),
              child: Pane(
                color: s.ground,
                padding: EdgeInsets.zero,
                onTap: () {
                  theme.setPalette(s);
                  _read();
                },
                child: DecoratedBox(
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20), border: Border.all(color: s.sameColors(p) ? c.mainText : c.line, width: s.sameColors(p) ? 2.5 : 1)),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    SizedBox(
                      width: 62,
                      height: 40,
                      child: Stack(children: [
                        Container(width: 40, height: 40, decoration: BoxDecoration(color: s.main, shape: BoxShape.circle)),
                        Positioned(right: 0, child: Container(width: 40, height: 40, decoration: BoxDecoration(color: s.spark, shape: BoxShape.circle))),
                      ]),
                    ),
                    const SizedBox(height: 8),
                    MediaQuery.withClampedTextScaling(
                        maxScaleFactor: 1.2,
                        child: Text(s.name, style: MxType.text(13.5, color: const Color(0xFF231C26), weight: FontWeight.w600, height: 1.2))),
                  ]),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 26),
      Text('Light and dark', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      const ModePicks(),
      const SizedBox(height: 26),
      Text('Colour code', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 4),
      SelectableText(p.encode(), style: MxType.mono(14, color: c.inkSoft)),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        OutlinedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: p.encode()));
              say(context, 'Colour code copied');
            },
            icon: const Icon(Icons.copy_rounded),
            label: const Text('Copy')),
        OutlinedButton.icon(onPressed: _paste, icon: const Icon(Icons.content_paste_rounded), label: const Text('Use a code')),
      ]),
      const SizedBox(height: 14),
      Text('Text stays readable: when a colour is too light or too dark for the words on it, MANIX adjusts its lightness.',
          style: MxType.text(13.5, color: c.inkSoft)),
    ]);
    return Scaffold(
      appBar: AppBar(title: const Text('Colours'), actions: [
        IconButton(tooltip: 'Surprise me', onPressed: _surprise, icon: const Icon(Icons.casino_outlined)),
        IconButton(
            tooltip: 'Back to the MANIX colours',
            onPressed: () {
              theme.setPalette(Palette.mulberry);
              _read();
            },
            icon: const Icon(Icons.restart_alt_rounded)),
        const SizedBox(width: 4),
      ]),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
          child: Measure(
            width: context.wide ? 920 : 520,
            child: context.wide
                ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: wheel), const SizedBox(width: 48), Expanded(child: sets)])
                : Column(children: [wheel, const SizedBox(height: 32), sets]),
          ),
        ),
      ),
    );
  }
}

class ModePicks extends StatelessWidget {
  const ModePicks({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeController>();
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final (m, label, icon) in const [
        (ThemeMode.system, 'Automatic', Icons.brightness_auto_outlined),
        (ThemeMode.light, 'Light', Icons.light_mode_outlined),
        (ThemeMode.dark, 'Dark', Icons.dark_mode_outlined),
      ])
        Pick(label: label, icon: icon, on: theme.mode == m, onTap: () => theme.setMode(m)),
    ]);
  }
}

/// Hue around the circle, saturation from the centre outwards.
class ColourWheel extends StatelessWidget {
  const ColourWheel({super.key, required this.value, required this.onChanged});
  final HSVColor value;
  final ValueChanged<HSVColor> onChanged;

  void _pick(Offset p, double r) {
    final v = p - Offset(r, r);
    onChanged(value.withHue((v.direction * 180 / math.pi + 360) % 360).withSaturation((v.distance / r).clamp(0.0, 1.0)));
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Colour wheel',
        value: 'Hue ${value.hue.round()}, saturation ${(value.saturation * 100).round()}%',
        increasedValue: 'Hue ${(value.hue.round() + 10) % 360}',
        decreasedValue: 'Hue ${(value.hue.round() + 350) % 360}',
        onIncrease: () => onChanged(value.withHue((value.hue + 10) % 360)),
        onDecrease: () => onChanged(value.withHue((value.hue + 350) % 360)),
        child: AspectRatio(
          aspectRatio: 1,
          child: LayoutBuilder(builder: (_, box) {
            final r = box.maxWidth / 2;
            final a = value.hue * math.pi / 180;
            final at = Offset(r, r) + Offset(math.cos(a), math.sin(a)) * value.saturation * r;
            return RawGestureDetector(
              // Claims the finger at once, so the page behind never scrolls.
              gestures: {
                EagerPan: GestureRecognizerFactoryWithHandlers<EagerPan>(EagerPan.new, (g) => g
                  ..onDown = ((d) => _pick(d.localPosition, r))
                  ..onUpdate = ((d) => _pick(d.localPosition, r))),
              },
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _Wheel(value.value)))),
                Positioned(
                  left: at.dx - 17,
                  top: at.dy - 17,
                  child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                          color: value.toColor(),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3.5),
                          boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 5)])),
                ),
              ]),
            );
          }),
        ),
      );
}

class EagerPan extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class _Wheel extends CustomPainter {
  const _Wheel(this.value);
  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size, r = size.width / 2, mid = rect.center;
    // A colour picker has to show the full range, hence the only gradients
    // in the app.
    canvas
      ..drawCircle(
          mid,
          r,
          Paint()
            ..shader = SweepGradient(colors: [for (var h = 0; h <= 360; h += 30) HSVColor.fromAHSV(1, h % 360, 1, 1).toColor()]).createShader(rect))
      ..drawCircle(mid, r, Paint()..shader = const RadialGradient(colors: [Colors.white, Color(0x00FFFFFF)]).createShader(rect))
      ..drawCircle(mid, r, Paint()..color = Colors.black.withValues(alpha: (1 - value) * .72));
  }

  @override
  bool shouldRepaint(_Wheel oldDelegate) => oldDelegate.value != value;
}
