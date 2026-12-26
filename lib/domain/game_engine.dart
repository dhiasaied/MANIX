import 'dart:math' as math;
import 'dart:ui';
import 'work.dart';

enum GameState { ready, playing, won, lost }

class Hazard {
  Hazard(this.at, this.velocity);
  Offset at;
  Offset velocity;
}

/// Rules of the collecting game, free of any drawing. The arena is
/// [width] x [height] units; steps take seconds.
class GameEngine {
  GameEngine(this.game, {int? seed}) : _random = math.Random(seed) {
    for (var i = 0; i < game.hazards; i++) {
      final a = _random.nextDouble() * math.pi * 2;
      hazards.add(Hazard(_place(far: 34), Offset(math.cos(a), math.sin(a)) * (16 + _random.nextDouble() * 9) * game.speed));
    }
    for (var i = 0; i < math.min(3, game.goal); i++) {
      prizes.add(_place());
    }
  }

  static const width = 100.0, height = 124.0;
  static const playerSize = 5.0, prizeSize = 3.6, hazardSize = 4.4;

  final GameWork game;
  final math.Random _random;
  final hazards = <Hazard>[];
  final prizes = <Offset>[];
  Offset player = const Offset(width / 2, height / 2);

  /// Direction the player faces, in radians.
  double heading = -math.pi / 2;
  int collected = 0;
  int lives = 3;
  double time = 0;

  /// Seconds left during which hazards cannot hurt.
  double shield = 0;
  GameState state = GameState.ready;

  Offset _place({double far = 14}) {
    for (var i = 0; ; i++) {
      final p = Offset(8 + _random.nextDouble() * (width - 16), 8 + _random.nextDouble() * (height - 16));
      if ((p - player).distance > far || i > 60) return p;
    }
  }

  void begin() {
    if (state == GameState.ready) state = GameState.playing;
  }

  /// [stick] is the joystick, at most 1 long.
  void step(double dt, Offset stick) {
    if (state != GameState.playing) return;
    time += dt;
    shield = math.max(0, shield - dt);
    if (stick.distance > .08) {
      heading = stick.direction;
      final p = player + stick * 46 * dt;
      player = Offset(p.dx.clamp(playerSize, width - playerSize), p.dy.clamp(playerSize, height - playerSize));
    }
    for (final h in hazards) {
      h.at += h.velocity * dt;
      if (h.at.dx < hazardSize || h.at.dx > width - hazardSize) h.velocity = Offset(h.velocity.dx.abs() * (h.at.dx < hazardSize ? 1 : -1), h.velocity.dy);
      if (h.at.dy < hazardSize || h.at.dy > height - hazardSize) h.velocity = Offset(h.velocity.dx, h.velocity.dy.abs() * (h.at.dy < hazardSize ? 1 : -1));
      if (shield == 0 && (h.at - player).distance < playerSize + hazardSize - 1.4) {
        lives--;
        shield = 1.6;
        if (lives == 0) state = GameState.lost;
      }
    }
    for (var i = prizes.length - 1; i >= 0; i--) {
      if ((prizes[i] - player).distance > playerSize + prizeSize) continue;
      prizes.removeAt(i);
      collected++;
      if (collected >= game.goal) {
        state = GameState.won;
      } else if (collected + prizes.length < game.goal) {
        prizes.add(_place());
      }
    }
  }
}
