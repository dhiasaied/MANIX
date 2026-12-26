import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../core/theme.dart';
import '../domain/game_engine.dart';
import '../domain/work.dart';

typedef _Look = ({Color ground, Color detail, Color player, Color trim, Color prize, Color hazard, Color text});

const _looks = <GameWorld, _Look>{
  GameWorld.space: (ground: Color(0xFF191B3A), detail: Color(0xFF2B2F5C), player: Color(0xFFF2F0F7), trim: Color(0xFFE8604C), prize: Color(0xFFFFD75E), hazard: Color(0xFF8A84A8), text: Color(0xFFFFFFFF)),
  GameWorld.sea: (ground: Color(0xFF0F5C6E), detail: Color(0xFF17748A), player: Color(0xFFFFC445), trim: Color(0xFF12303B), prize: Color(0xFFFFF1EC), hazard: Color(0xFF2A1F3D), text: Color(0xFFFFFFFF)),
  GameWorld.forest: (ground: Color(0xFF2F6B3F), detail: Color(0xFF3C8250), player: Color(0xFFE98B3A), trim: Color(0xFFFFF3E2), prize: Color(0xFFF2546B), hazard: Color(0xFF17341F), text: Color(0xFFFFFFFF)),
  GameWorld.city: (ground: Color(0xFF43464F), detail: Color(0xFF585C67), player: Color(0xFF58C4A5), trim: Color(0xFF1E2126), prize: Color(0xFFE2B27A), hazard: Color(0xFFFF7A3D), text: Color(0xFFFFFFFF)),
};

/// The game, playable with the on-screen stick.
class GameView extends StatefulWidget {
  const GameView(this.game, {super.key, required this.onFinished, this.seed});
  final GameWork game;
  final ValueChanged<double> onFinished;
  final int? seed;

  @override
  State<GameView> createState() => GameViewState();
}

class GameViewState extends State<GameView> with SingleTickerProviderStateMixin {
  late GameEngine engine = GameEngine(widget.game, seed: widget.seed);
  late final Ticker _ticker;
  final _frame = ValueNotifier(0);
  Duration _last = Duration.zero;
  Offset _stick = Offset.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
  }

  void start() {
    setState(() {
      if (engine.state != GameState.ready) engine = GameEngine(widget.game, seed: widget.seed);
      engine.begin();
      _last = Duration.zero;
      _stick = Offset.zero;
    });
    if (!_ticker.isActive) _ticker.start();
  }

  void _tick(Duration now) {
    final dt = _last == Duration.zero ? 0.0 : (now - _last).inMicroseconds / 1e6;
    _last = now;
    engine.step(math.min(dt, .05), _stick);
    _frame.value++;
    if (engine.state == GameState.playing) return;
    _ticker.stop();
    setState(() {});
    if (engine.state == GameState.won) widget.onFinished(engine.time);
  }

  @override
  void didUpdateWidget(GameView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final a = oldWidget.game, b = widget.game;
    if (a.world != b.world || a.goal != b.goal || a.hazards != b.hazards || a.speed != b.speed) {
      _ticker.stop();
      engine = GameEngine(b, seed: widget.seed);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _steer(Offset local, double radius) {
    final v = (local - Offset(radius, radius)) / radius;
    setState(() => _stick = v.distance > 1 ? v / v.distance : v);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    final look = _looks[widget.game.world]!;
    final playing = engine.state == GameState.playing;
    final small = MxType.text(14, color: look.text, weight: FontWeight.w600);
    return Column(children: [
      AspectRatio(
        aspectRatio: GameEngine.width / GameEngine.height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(fit: StackFit.expand, children: [
            RepaintBoundary(child: CustomPaint(painter: GamePainter(engine, _frame))),
            Positioned(
              left: 16,
              right: 16,
              top: 14,
              child: ValueListenableBuilder(
                valueListenable: _frame,
                builder: (_, __, ___) => Row(children: [
                  Text('${engine.collected} / ${widget.game.goal}', style: small),
                  const Spacer(),
                  Semantics(
                    label: '${engine.lives} lives',
                    child: Row(children: [
                      for (var i = 0; i < 3; i++)
                        Icon(i < engine.lives ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: 18, color: look.text),
                    ]),
                  ),
                  const Spacer(),
                  Text('${engine.time.toStringAsFixed(1)} s', style: small),
                ]),
              ),
            ),
            if (!playing)
              ColoredBox(
                color: look.ground.withValues(alpha: .82),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(
                          switch (engine.state) {
                            GameState.won => 'Done in ${engine.time.toStringAsFixed(1)} s',
                            GameState.lost => 'Caught by the ${widget.game.world.hazard}',
                            _ => widget.game.title,
                          },
                          textAlign: TextAlign.center,
                          style: MxType.title(28, color: look.text, weight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Text(
                          engine.state == GameState.lost
                              ? 'You collected ${engine.collected} of ${widget.game.goal}.'
                              : 'Collect ${widget.game.goal} ${widget.game.world.prize}. Avoid the ${widget.game.world.hazard}.',
                          textAlign: TextAlign.center,
                          style: MxType.text(15, color: look.text)),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: c.spark, foregroundColor: c.onSpark),
                        onPressed: start,
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(engine.state == GameState.ready ? 'Play' : 'Play again'),
                      ),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
      ),
      const SizedBox(height: 18),
      Semantics(
        label: 'Joystick',
        child: GestureDetector(
          onPanDown: (d) => _steer(d.localPosition, 66),
          onPanUpdate: (d) => _steer(d.localPosition, 66),
          onPanEnd: (_) => setState(() => _stick = Offset.zero),
          onPanCancel: () => setState(() => _stick = Offset.zero),
          child: Container(
            width: 132,
            height: 132,
            decoration: BoxDecoration(color: c.sunken, shape: BoxShape.circle, border: Border.all(color: c.line, width: 1.5)),
            child: Align(
              alignment: Alignment(_stick.dx * .8, _stick.dy * .8),
              child: Container(width: 56, height: 56, decoration: BoxDecoration(color: c.main, shape: BoxShape.circle)),
            ),
          ),
        ),
      ),
    ]);
  }
}

class GamePainter extends CustomPainter {
  GamePainter(this.engine, Listenable frame) : super(repaint: frame);
  final GameEngine engine;

  @override
  void paint(Canvas canvas, Size size) {
    final world = engine.game.world;
    final k = _looks[world]!;
    canvas.scale(size.width / GameEngine.width);
    canvas.drawRect(const Rect.fromLTWH(0, 0, GameEngine.width, GameEngine.height), Paint()..color = k.ground);
    final detail = Paint()..color = k.detail;
    final r = math.Random(7);
    for (var i = 0; i < 26; i++) {
      final p = Offset(r.nextDouble() * GameEngine.width, r.nextDouble() * GameEngine.height);
      switch (world) {
        case GameWorld.space:
          canvas.drawCircle(p, .5 + r.nextDouble() * .9, detail);
        case GameWorld.sea:
          canvas.drawArc(Rect.fromCenter(center: p, width: 9, height: 5), math.pi, math.pi, false, _line(k.detail, 1));
        case GameWorld.forest:
          canvas.drawCircle(p, 1.5 + r.nextDouble() * 4, detail);
        case GameWorld.city:
          canvas.drawRect(Rect.fromLTWH((p.dx / 20).floor() * 20.0 + 8.6, p.dy, 1.6, 7), detail);
      }
    }
    for (final p in engine.prizes) {
      _prize(canvas, world, p, k);
    }
    for (final h in engine.hazards) {
      _hazard(canvas, world, h.at, k);
    }
    if (engine.shield > 0 && (engine.shield * 8).floor().isOdd) return;
    canvas.save();
    canvas.translate(engine.player.dx, engine.player.dy);
    _player(canvas, world, k, engine.heading);
    canvas.restore();
  }

  Paint _line(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round;

  static Path _star(Offset c, int points, double outer, double inner) {
    final path = Path();
    for (var i = 0; i < points * 2; i++) {
      final a = -math.pi / 2 + i * math.pi / points;
      final p = c + Offset(math.cos(a), math.sin(a)) * (i.isEven ? outer : inner);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  void _prize(Canvas canvas, GameWorld w, Offset p, _Look k) {
    final paint = Paint()..color = k.prize;
    switch (w) {
      case GameWorld.space:
        canvas.drawPath(_star(p, 5, 4, 1.8), paint);
      case GameWorld.sea:
        canvas.drawArc(Rect.fromCircle(center: p + const Offset(0, .6), radius: 4), 0, math.pi, true, Paint()..color = const Color(0xFFF2A79B));
        canvas.drawCircle(p, 2.3, paint);
      case GameWorld.forest:
        canvas.drawCircle(p + const Offset(-1.6, .9), 2.3, paint);
        canvas.drawCircle(p + const Offset(1.6, .9), 2.3, paint);
        canvas.drawPath(Path()..moveTo(p.dx - 1.6, p.dy - 1)..lineTo(p.dx, p.dy - 4)..lineTo(p.dx + 1.6, p.dy - 1), _line(const Color(0xFFD4EBC0), .8));
      case GameWorld.city:
        canvas.drawRect(Rect.fromCenter(center: p, width: 6.4, height: 6.4), paint);
        canvas.drawRect(Rect.fromCenter(center: p, width: 1.4, height: 6.4), Paint()..color = const Color(0xFFF6E3C8));
    }
  }

  void _hazard(Canvas canvas, GameWorld w, Offset p, _Look k) {
    final paint = Paint()..color = k.hazard;
    switch (w) {
      case GameWorld.space:
        canvas.drawPath(_star(p, 4, 4.8, 3.9), paint);
        canvas.drawCircle(p + const Offset(-1.2, -.8), 1, Paint()..color = k.ground);
        canvas.drawCircle(p + const Offset(1.4, 1.2), .7, Paint()..color = k.ground);
      case GameWorld.sea:
        canvas.drawPath(_star(p, 11, 5, 2.8), paint);
        canvas.drawCircle(p, 1.2, Paint()..color = const Color(0xFF8E6BB0));
      case GameWorld.forest:
        canvas.drawPath(_star(p, 7, 5, 2.2), paint);
        canvas.drawCircle(p, 1.4, Paint()..color = const Color(0xFFB7C94A));
      case GameWorld.city:
        canvas.drawPath(Path()..moveTo(p.dx, p.dy - 5)..lineTo(p.dx + 3.6, p.dy + 4)..lineTo(p.dx - 3.6, p.dy + 4)..close(), paint);
        canvas.drawRect(Rect.fromCenter(center: p + const Offset(0, 4), width: 9, height: 1.6), paint);
        canvas.drawRect(Rect.fromCenter(center: p + const Offset(0, .6), width: 4, height: 1.5), Paint()..color = const Color(0xFFFFFFFF));
    }
  }

  void _player(Canvas canvas, GameWorld w, _Look k, double heading) {
    final body = Paint()..color = k.player, trim = Paint()..color = k.trim;
    final left = math.cos(heading) < -.05;
    switch (w) {
      case GameWorld.space:
        canvas.rotate(heading + math.pi / 2);
        canvas.drawPath(Path()..moveTo(-3, 1)..lineTo(-5, 5.5)..lineTo(5, 5.5)..lineTo(3, 1)..close(), trim);
        canvas.drawPath(Path()..moveTo(0, -6.5)..quadraticBezierTo(4.4, -1, 2.8, 4.6)..lineTo(-2.8, 4.6)..quadraticBezierTo(-4.4, -1, 0, -6.5)..close(), body);
        canvas.drawCircle(const Offset(0, -1), 1.4, Paint()..color = k.ground);
      case GameWorld.sea:
        if (left) canvas.scale(-1, 1);
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-2, -5.6, 4, 4), const Radius.circular(1)), body);
        canvas.drawPath(Path()..moveTo(-4, 0)..lineTo(-7.4, -3)..lineTo(-7.4, 3)..close(), trim);
        canvas.drawOval(const Rect.fromLTWH(-6, -3.4, 12, 7), body);
        canvas.drawCircle(const Offset(2.4, 0), 1.7, trim);
        canvas.drawCircle(const Offset(-1.8, 0), 1.2, trim);
      case GameWorld.forest:
        canvas.drawPath(Path()..moveTo(-5.4, -5.6)..lineTo(-1, -3.4)..lineTo(-4.4, 0)..close(), body);
        canvas.drawPath(Path()..moveTo(5.4, -5.6)..lineTo(1, -3.4)..lineTo(4.4, 0)..close(), body);
        canvas.drawPath(Path()..moveTo(-5, -1.6)..quadraticBezierTo(0, -5.4, 5, -1.6)..lineTo(0, 5.4)..close(), body);
        canvas.drawPath(Path()..moveTo(-3.6, .8)..lineTo(0, 5.4)..lineTo(3.6, .8)..lineTo(0, 1.6)..close(), trim);
        final dark = Paint()..color = const Color(0xFF2B1A10);
        canvas.drawCircle(const Offset(-2, -.7), .75, dark);
        canvas.drawCircle(const Offset(2, -.7), .75, dark);
        canvas.drawCircle(const Offset(0, 4.7), .9, dark);
      case GameWorld.city:
        if (left) canvas.scale(-1, 1);
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-6, -4.4, 8, 7), const Radius.circular(1)), body);
        canvas.drawPath(Path()..moveTo(2.4, -2.6)..lineTo(4.8, -2.6)..lineTo(6.4, .2)..lineTo(6.4, 2.6)..lineTo(2.4, 2.6)..close(), body);
        canvas.drawPath(Path()..moveTo(3.2, -1.8)..lineTo(4.5, -1.8)..lineTo(5.5, .2)..lineTo(3.2, .2)..close(), trim);
        canvas.drawCircle(const Offset(-3.4, 3), 1.6, trim);
        canvas.drawCircle(const Offset(4, 3), 1.6, trim);
    }
  }

  @override
  bool shouldRepaint(GamePainter oldDelegate) => oldDelegate.engine != engine;
}
