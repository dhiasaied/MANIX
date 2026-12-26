import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../data/sheet_math.dart';
import '../domain/task.dart';
import '../domain/work.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import '../widgets/logo.dart';
import '../widgets/work_preview.dart';

const _black = Color(0xFF0E0C0F), _panel = Color(0xFF262128), _white = Color(0xFFF6F3F6), _grey = Color(0xFFB5ADB7);

enum _App { files, notes, calculator }

class _Window {
  _Window(this.title, this.at, this.size, {this.app, this.work});
  final String title;
  final _App? app;
  final Work? work;
  final Size size;
  Offset at;
}

/// A small desktop inside the app, driven by a pointer: the lower half of
/// the screen is a trackpad with mouse buttons, a wheel and a keyboard.
class ComputerScreen extends StatefulWidget {
  const ComputerScreen({super.key});

  @override
  State<ComputerScreen> createState() => _ComputerScreenState();
}

class _ComputerScreenState extends State<ComputerScreen> {
  static const _desk = Size(640, 400);
  static const _pointer = 91;

  final _deskKey = GlobalKey();
  final _windows = <_Window>[];
  late final _notes = TextEditingController(text: context.read<Workspace>().notes);
  final _keys = FocusNode();
  Offset _cursor = const Offset(320, 200);
  bool _down = false;
  bool _pressed = false;
  double _speed = 1.4;
  int _wall = 0;
  Offset? _menu;

  @override
  void dispose() {
    if (_pressed) GestureBinding.instance.cancelPointer(_pointer);
    _notes.dispose();
    _keys.dispose();
    super.dispose();
  }

  // The mouse sends real pointer events to whatever is under the cursor, so
  // windows and buttons on the desktop are ordinary widgets.

  Offset get _global => (_deskKey.currentContext!.findRenderObject()! as RenderBox).localToGlobal(_cursor);
  int get _view => View.of(context).viewId;

  void _send(PointerEvent e) => scheduleMicrotask(() => GestureBinding.instance.handlePointerEvent(e));

  void _press() {
    if (_pressed) return;
    _pressed = true;
    _send(PointerDownEvent(pointer: _pointer, position: _global, viewId: _view));
  }

  void _release() {
    if (!_pressed) return;
    _pressed = false;
    _send(PointerUpEvent(pointer: _pointer, position: _global, viewId: _view));
  }

  void _move(Offset delta) {
    final from = _global;
    setState(() {
      final p = _cursor + delta * _speed;
      _cursor = Offset(p.dx.clamp(1, _desk.width - 2), p.dy.clamp(1, _desk.height - 2));
    });
    if (_pressed) _send(PointerMoveEvent(pointer: _pointer, position: _global, delta: _global - from, viewId: _view));
  }

  void _wheel(double dy) => _send(PointerScrollEvent(position: _global, scrollDelta: Offset(0, dy), viewId: _view));

  void _open(_Window w) => setState(() {
        _menu = null;
        _windows.removeWhere((x) => x.title == w.title);
        _windows.add(w);
      });

  void _launch(_App a) => _open(switch (a) {
        _App.files => _Window('Files', const Offset(90, 44), const Size(330, 240), app: a),
        _App.notes => _Window('Notes', const Offset(250, 90), const Size(290, 210), app: a),
        _App.calculator => _Window('Calculator', const Offset(400, 40), const Size(190, 280), app: a),
      });

  Color get _wallColor => [context.mx.main, context.mx.spark, const Color(0xFF3C4A57)][_wall];

  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>();
    return Theme(
      data: Theme.of(context).copyWith(iconTheme: const IconThemeData(color: _white)),
      child: Scaffold(
        backgroundColor: _black,
        appBar: AppBar(
          backgroundColor: _black,
          foregroundColor: _white,
          centerTitle: true,
          title: Text('Your computer', style: MxType.title(19, color: _white)),
          actions: [IconButton(tooltip: 'Pointer and wallpaper', onPressed: _controls, icon: const Icon(Icons.tune_rounded))],
        ),
        body: SafeArea(
          child: Measure(
            width: 900,
            child: Column(children: [
              if (MediaQuery.sizeOf(context).height < 520)
                Expanded(child: Row(children: [Expanded(flex: 5, child: Center(child: _desktop(ws))), Expanded(flex: 4, child: _trackpad())]))
              else ...[
                Expanded(flex: 5, child: Center(child: _desktop(ws))),
                Expanded(flex: 4, child: _trackpad()),
              ],
              _bar(ws),
              // Receives the phone keyboard; the text appears in Notes.
              SizedBox(
                height: 1,
                child: Opacity(
                  opacity: 0,
                  child: ExcludeSemantics(
                    child: TextField(controller: _notes, focusNode: _keys, maxLines: null, onChanged: (v) {
                      ws.setNotes(v);
                      setState(() {});
                    }),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _desktop(Workspace ws) => AspectRatio(
        aspectRatio: _desk.aspectRatio,
        child: FittedBox(
          child: SizedBox.fromSize(
            key: _deskKey,
            size: _desk,
            child: MediaQuery.withNoTextScaling(
              child: ClipRect(
                child: Stack(children: [
                  Positioned.fill(
                    child: GestureDetector(
                        onTap: () => setState(() => _menu = null),
                        child: ColoredBox(
                            color: _wallColor,
                            child: Center(child: ThreadMark(size: 190, color: Colors.black.withValues(alpha: .16), dot: Colors.black.withValues(alpha: .16))))),
                  ),
                  for (final (i, (a, icon, label)) in const [
                    (_App.files, Icons.folder_rounded, 'Files'),
                    (_App.notes, Icons.sticky_note_2_rounded, 'Notes'),
                    (_App.calculator, Icons.calculate_rounded, 'Calculator'),
                  ].indexed)
                    Positioned(left: 10, top: 14 + i * 82, child: _DeskIcon(icon, label, _wallColor, () => _launch(a))),
                  for (final w in _windows)
                    Positioned(
                      left: w.at.dx,
                      top: w.at.dy,
                      child: _Frame(
                        w,
                        key: ValueKey(w.title),
                        onFront: () {
                          if (_windows.last != w) _open(w);
                        },
                        onMove: (d) => setState(() => w.at = Offset((w.at.dx + d.dx).clamp(-w.size.width + 60, _desk.width - 60), (w.at.dy + d.dy).clamp(0, _desk.height - 34))),
                        onClose: () => setState(() => _windows.remove(w)),
                        child: _content(w, ws),
                      ),
                    ),
                  if (_menu != null) Positioned(left: _menu!.dx.clamp(0, _desk.width - 150), top: _menu!.dy.clamp(0, _desk.height - 110), child: _contextMenu()),
                  Positioned(left: _cursor.dx - 2, top: _cursor.dy - 2, child: IgnorePointer(child: CustomPaint(size: const Size(20, 28), painter: _Arrow(_down)))),
                ]),
              ),
            ),
          ),
        ),
      );

  Widget _contextMenu() => Material(
        color: _white,
        borderRadius: BorderRadius.circular(8),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 150,
          child: Column(children: [
            for (final (label, run) in [
              ('New wallpaper', () => setState(() => _wall = (_wall + 1) % 3)),
              ('Open Notes', () => _launch(_App.notes)),
              ('Close windows', () => setState(_windows.clear)),
            ])
              InkWell(
                onTap: () {
                  setState(() => _menu = null);
                  run();
                },
                child: Container(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Text(label, style: MxType.text(13.5, color: _black))),
              ),
          ]),
        ),
      );

  Widget _content(_Window w, Workspace ws) {
    if (w.work != null) return SingleChildScrollView(child: WorkPreview(w.work!));
    switch (w.app!) {
      case _App.notes:
        return SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: SizedBox(
              width: double.infinity,
              child: Text(_notes.text.isEmpty ? 'Open the keyboard and type.' : '${_notes.text}▌',
                  style: MxType.text(14, color: _notes.text.isEmpty ? const Color(0xFF6C6470) : _black))),
        );
      case _App.calculator:
        return const _Calculator();
      case _App.files:
        final files = [for (final t in ws.tasks) if (t.work != null) t.work!];
        if (files.isEmpty) {
          return Center(child: Text('Finished work appears here.', style: MxType.text(13.5, color: _black)));
        }
        return ListView(padding: EdgeInsets.zero, children: [
          for (final f in files)
            InkWell(
              onTap: () => _open(_Window(f.title, const Offset(170, 60), const Size(320, 232), work: f)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(children: [
                  CapIcon(f.kind, size: 28),
                  const SizedBox(width: 10),
                  Expanded(child: Text(f.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: MxType.text(13.5, color: _black))),
                ]),
              ),
            ),
        ]);
    }
  }

  Widget _trackpad() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: Column(children: [
              Expanded(
                child: Semantics(
                  label: 'Trackpad. Drag to move the pointer, tap to click.',
                  child: GestureDetector(
                    key: const Key('trackpad'),
                    onPanUpdate: (d) => _move(d.delta),
                    onTap: () {
                      _press();
                      _release();
                    },
                    child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(22)),
                        child: Text('Drag to move, tap to click', style: MxType.text(14, color: _grey))),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: _MouseButton('Left', onDown: () { setState(() => _down = true); _press(); }, onUp: () { setState(() => _down = false); _release(); })),
                const SizedBox(width: 8),
                Expanded(child: _MouseButton('Right', onDown: () => setState(() => _menu = _cursor), onUp: () {})),
              ]),
            ]),
          ),
          const SizedBox(width: 10),
          Semantics(
            label: 'Scroll wheel',
            child: GestureDetector(
              key: const Key('wheel'),
              onVerticalDragUpdate: (d) => _wheel(-d.delta.dy * 1.6),
              child: Container(
                width: 56,
                decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(22)),
                child: const Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Padding(padding: EdgeInsets.all(12), child: Icon(Icons.keyboard_arrow_up_rounded, color: _grey)),
                  Icon(Icons.unfold_more_rounded, color: _white),
                  Padding(padding: EdgeInsets.all(12), child: Icon(Icons.keyboard_arrow_down_rounded, color: _grey)),
                ]),
              ),
            ),
          ),
        ]),
      );

  Widget _bar(Workspace ws) => Row(children: [
        for (final (icon, label, run) in [
          (Icons.add_comment_outlined, 'New task', () => context.go('/')),
          (Icons.checklist_rounded, 'Tasks', () => _tasks(ws)),
          (Icons.keyboard_outlined, 'Keyboard', () {
            if (!_windows.any((w) => w.app == _App.notes)) _launch(_App.notes);
            _keys.hasFocus ? _keys.unfocus() : _keys.requestFocus();
          }),
          (Icons.tune_rounded, 'Controls', _controls),
        ])
          Expanded(
            child: InkWell(
              onTap: run,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(children: [
                  Icon(icon, color: _white),
                  const SizedBox(height: 4),
                  MediaQuery.withClampedTextScaling(maxScaleFactor: 1.2, child: Text(label, style: MxType.text(12.5, color: _grey, height: 1.2))),
                ]),
              ),
            ),
          ),
      ]);

  void _tasks(Workspace ws) => openSheet<void>(
        context,
        Builder(builder: (context) {
          final now = ws.clock();
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Tasks', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            if (ws.tasks.isEmpty) Text('No tasks yet.', style: MxType.text(15, color: context.mx.inkSoft)),
            for (final t in ws.tasks.take(8))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CapIcon(t.kind, size: 40),
                title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(switch (t.state(now)) { RunState.working => 'Working', RunState.done => 'Done', _ => 'Stopped' }),
                onTap: () {
                  final router = GoRouter.of(context);
                  Navigator.pop(context);
                  router.push('/task/${t.id}');
                },
              ),
          ]);
        }),
      );

  void _controls() => openSheet<void>(
        context,
        StatefulBuilder(
          builder: (context, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Pointer speed', style: Theme.of(context).textTheme.titleMedium),
            Slider(
                value: _speed,
                min: .6,
                max: 3,
                onChanged: (v) {
                  set(() {});
                  setState(() => _speed = v);
                }),
            const SizedBox(height: 8),
            Text('Wallpaper', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final (i, label) in const ['Thread', 'Spark', 'Slate'].indexed)
                Pick(
                    label: label,
                    on: _wall == i,
                    onTap: () {
                      set(() {});
                      setState(() => _wall = i);
                    }),
            ]),
          ]),
        ),
      );
}

class _DeskIcon extends StatelessWidget {
  const _DeskIcon(this.icon, this.label, this.wall, this.onTap);
  final IconData icon;
  final String label;
  final Color wall;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = wall.computeLuminance() > .3 ? _black : _white;
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        width: 72,
        height: 74,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 40, color: fg),
          Text(label, style: MxType.text(12.5, color: fg, weight: FontWeight.w500, height: 1.2)),
        ]),
      ),
    );
  }
}

class _Frame extends StatelessWidget {
  const _Frame(this.w, {super.key, required this.child, required this.onFront, required this.onMove, required this.onClose});
  final _Window w;
  final Widget child;
  final VoidCallback onFront, onClose;
  final ValueChanged<Offset> onMove;

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => onFront(),
        child: Material(
          color: _white,
          elevation: 8,
          borderRadius: BorderRadius.circular(10),
          clipBehavior: Clip.antiAlias,
          child: SizedBox.fromSize(
            size: w.size,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanUpdate: (d) => onMove(d.delta),
                child: Container(
                  height: 32,
                  color: const Color(0xFFE4DEE5),
                  padding: const EdgeInsets.only(left: 12),
                  child: Row(children: [
                    Expanded(child: Text(w.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: MxType.text(13, color: _black, weight: FontWeight.w600))),
                    InkWell(onTap: onClose, child: const SizedBox(width: 38, height: 32, child: Icon(Icons.close_rounded, size: 17, color: _black, semanticLabel: 'Close window'))),
                  ]),
                ),
              ),
              Expanded(child: child),
            ]),
          ),
        ),
      );
}

class _MouseButton extends StatefulWidget {
  const _MouseButton(this.label, {required this.onDown, required this.onUp});
  final String label;
  final VoidCallback onDown, onUp;

  @override
  State<_MouseButton> createState() => _MouseButtonState();
}

class _MouseButtonState extends State<_MouseButton> {
  bool _on = false;

  void _set(bool v) {
    setState(() => _on = v);
    v ? widget.onDown() : widget.onUp();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: '${widget.label} mouse button',
        excludeSemantics: true,
        onTap: () {
          widget.onDown();
          widget.onUp();
        },
        child: Listener(
          onPointerDown: (_) => _set(true),
          onPointerUp: (_) => _set(false),
          onPointerCancel: (_) => _set(false),
          child: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: _on ? const Color(0xFF4A424D) : _panel, borderRadius: BorderRadius.circular(16)),
              child: Text(widget.label, style: MxType.text(14.5, color: _white, weight: FontWeight.w500))),
        ),
      );
}

class _Calculator extends StatefulWidget {
  const _Calculator();

  @override
  State<_Calculator> createState() => _CalculatorState();
}

class _CalculatorState extends State<_Calculator> {
  String _sum = '';

  void _key(String k) => setState(() {
        switch (k) {
          case 'C':
            _sum = '';
          case '=':
            // The spreadsheet engine does the arithmetic.
            final s = SheetWork('', const ['A'], [['=$_sum']]);
            final v = SheetMath(s).number(0, 0);
            if (_sum.isNotEmpty) _sum = v == null || !v.isFinite ? 'Error' : (v == v.roundToDouble() ? v.toStringAsFixed(0) : '${double.parse(v.toStringAsFixed(6))}');
          default:
            _sum = _sum == 'Error' ? k : _sum + k;
        }
      });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(8),
        child: Column(children: [
          Container(
              height: 40,
              width: double.infinity,
              alignment: Alignment.centerRight,
              child: FittedBox(fit: BoxFit.scaleDown, child: Text(_sum.isEmpty ? '0' : _sum, key: const Key('sum'), style: MxType.title(26, color: _black)))),
          for (final row in const ['789/', '456*', '123-', 'C0.+', '='])
            Expanded(
              child: Row(children: [
                for (final k in row.split(''))
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Material(
                        color: k == '=' ? context.mx.main : const Color(0xFFE4DEE5),
                        borderRadius: BorderRadius.circular(7),
                        child: InkWell(
                            onTap: () => _key(k),
                            child: Center(child: Text(k == '*' ? '×' : (k == '/' ? '÷' : k), style: MxType.text(16, color: k == '=' ? context.mx.onMain : _black, weight: FontWeight.w500)))),
                      ),
                    ),
                  ),
              ]),
            ),
        ]),
      );
}

class _Arrow extends CustomPainter {
  const _Arrow(this.down);
  final bool down;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(2, 2)
      ..lineTo(2, 21)
      ..lineTo(7, 16.5)
      ..lineTo(10.5, 24.5)
      ..lineTo(14, 23)
      ..lineTo(10.6, 15.2)
      ..lineTo(17, 15)
      ..close();
    if (down) canvas.scale(.88);
    canvas
      ..drawPath(p, Paint()..color = Colors.black)
      ..drawPath(
          p,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8
            ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_Arrow oldDelegate) => oldDelegate.down != down;
}
