import 'package:flutter/material.dart';
import '../core/theme.dart';

/// The MANIX mark: one thread that ties a knot in the shape of an M and ends
/// in a point, the way a task is handed over and tied off.
class ThreadMark extends StatelessWidget {
  const ThreadMark({super.key, this.size = 30, this.progress = 1, this.color, this.dot});
  final double size;
  final double progress;
  final Color? color;
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    return CustomPaint(
      size: Size.square(size),
      painter: ThreadPainter(thread: color ?? c.mainText, dot: dot ?? c.spark, progress: progress),
    );
  }
}

class ThreadPainter extends CustomPainter {
  const ThreadPainter({required this.thread, required this.dot, this.progress = 1});
  final Color thread, dot;
  final double progress;

  static final path = Path()
    ..moveTo(12, 84)
    ..cubicTo(12, 48, 14, 18, 28, 18)
    ..cubicTo(38, 18, 46, 42, 52, 54)
    ..cubicTo(58, 66, 58, 79, 50, 79)
    ..cubicTo(42, 79, 42, 66, 48, 54)
    ..cubicTo(54, 42, 62, 18, 72, 18)
    ..cubicTo(86, 18, 88, 40, 88, 58);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    final pen = Paint()
      ..color = thread
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round;
    if (progress >= 1) {
      canvas.drawPath(path, pen);
      canvas.drawCircle(const Offset(88, 81), 8.5, Paint()..color = dot);
      return;
    }
    final m = path.computeMetrics().first;
    final end = m.length * progress.clamp(0.0, 1.0);
    canvas.drawPath(path, Paint.from(pen)..color = thread.withValues(alpha: .16));
    canvas.drawPath(m.extractPath(0, end), pen);
    canvas.drawCircle(m.getTangentForOffset(end)!.position, 9.5, Paint()..color = dot);
  }

  @override
  bool shouldRepaint(ThreadPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.thread != thread || oldDelegate.dot != dot;
}

/// The mark with the name.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 30});
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'MANIX',
        excludeSemantics: true,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          ThreadMark(size: size),
          SizedBox(width: size * .3),
          Text('manix', style: MxType.title(size * .92, color: context.mx.ink, weight: FontWeight.w700, height: 1)),
        ]),
      );
}

/// The thread running along the mark while the agent is busy.
class BusyMark extends StatefulWidget {
  const BusyMark({super.key, this.size = 26});
  final double size;

  @override
  State<BusyMark> createState() => _BusyMarkState();
}

class _BusyMarkState extends State<BusyMark> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    context.calm ? _c.stop() : _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) => ThreadMark(size: widget.size, progress: context.calm ? .6 : Curves.easeInOut.transform(_c.value) * .999),
      );
}
