import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../domain/capability.dart';

const capabilityIcons = <Capability, IconData>{
  Capability.slides: Icons.co_present_outlined,
  Capability.website: Icons.web_asset_rounded,
  Capability.docs: Icons.article_outlined,
  Capability.sheet: Icons.table_chart_outlined,
  Capability.design: Icons.palette_outlined,
  Capability.game: Icons.sports_esports_outlined,
  Capability.research: Icons.travel_explore_rounded,
};

/// The coloured label that names a capability everywhere in the app.
class CapTag extends StatelessWidget {
  const CapTag(this.kind, {super.key, this.size = 13, this.label});
  final Capability kind;
  final double size;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: size * .62, vertical: size * .3),
      decoration: BoxDecoration(color: c.tag(kind), borderRadius: BorderRadius.circular(size * .55)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(capabilityIcons[kind], size: size * 1.2, color: c.onTag(kind)),
        SizedBox(width: size * .36),
        Text(label ?? kind.label, style: MxType.title(size, color: c.onTag(kind), weight: FontWeight.w600, height: 1.2)),
      ]),
    );
  }
}

class CapIcon extends StatelessWidget {
  const CapIcon(this.kind, {super.key, this.size = 44});
  final Capability kind;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: context.mx.tag(kind), borderRadius: BorderRadius.circular(size * .3)),
        child: Icon(capabilityIcons[kind], size: size * .5, color: context.mx.onTag(kind)),
      );
}

/// A surface that can be pressed.
class Pane extends StatelessWidget {
  const Pane({super.key, required this.child, this.onTap, this.onLongPress, this.padding = const EdgeInsets.all(16), this.color, this.radius = 20, this.clip = false});
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsets padding;
  final Color? color;
  final double radius;
  final bool clip;

  @override
  Widget build(BuildContext context) => Material(
        color: color ?? context.mx.surface,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: clip || onTap != null ? Clip.antiAlias : Clip.none,
        child: InkWell(onTap: onTap, onLongPress: onLongPress, child: Padding(padding: padding, child: child)),
      );
}

/// A round 44 px button with an outline, as in the composer.
class RoundButton extends StatelessWidget {
  const RoundButton(this.icon, {super.key, required this.label, required this.onTap, this.filled = false, this.active = false, this.size = 44});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool filled;
  final bool active;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    final on = onTap != null;
    final bg = filled ? (on ? c.main : c.sunken) : (active ? c.spark : Colors.transparent);
    final fg = filled ? (on ? c.onMain : c.inkSoft) : (active ? c.onSpark : c.ink);
    return Semantics(
      button: true,
      enabled: on,
      child: Tooltip(
        message: label,
        child: Material(
          color: bg,
          shape: CircleBorder(side: filled || active ? BorderSide.none : BorderSide(color: c.line)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox.square(dimension: size, child: Icon(icon, size: size * .5, color: fg)),
          ),
        ),
      ),
    );
  }
}

/// A pill that is either on or off.
class Pick extends StatelessWidget {
  const Pick({super.key, required this.label, required this.on, required this.onTap, this.icon});
  final String label;
  final bool on;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    final fg = on ? c.onMain : c.ink;
    return Semantics(
      button: true,
      selected: on,
      child: Material(
        color: on ? c.main : c.surface,
        shape: StadiumBorder(side: BorderSide(color: on ? c.main : c.line)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: 18, color: fg), const SizedBox(width: 8)],
                Text(label, style: MxType.text(14.5, color: fg, weight: FontWeight.w500)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// A row of pills that scrolls past the page margins.
class PickRow extends StatelessWidget {
  const PickRow({super.key, required this.children, this.inset = 20});
  final List<Widget> children;
  final double inset;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: inset),
        child: Row(children: [
          for (final (i, w) in children.indexed) Padding(padding: EdgeInsets.only(left: i == 0 ? 0 : 8), child: w),
        ]),
      );
}

/// Keeps a page readable on tablets and desktops.
class Measure extends StatelessWidget {
  const Measure({super.key, required this.child, this.width = 720});
  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) =>
      Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: BoxConstraints(maxWidth: width), child: child));
}

class EmptyNote extends StatelessWidget {
  const EmptyNote({super.key, required this.title, required this.text, this.action, this.onAction});
  final String title;
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 48, 20, 48),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        LooseThread(color: c.line),
        const SizedBox(height: 20),
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(text, style: MxType.text(15, color: c.inkSoft)),
        if (action != null) ...[const SizedBox(height: 18), FilledButton(onPressed: onAction, child: Text(action!))],
      ]),
    );
  }
}

/// A loose end: the thread before anything has been tied.
class LooseThread extends StatelessWidget {
  const LooseThread({super.key, required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(size: const Size(120, 34), painter: _Loose(color));
}

class _Loose extends CustomPainter {
  const _Loose(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
      Path()
        ..moveTo(4, 26)
        ..cubicTo(24, 0, 40, 6, 46, 20)
        ..cubicTo(52, 34, 34, 36, 40, 20)
        ..cubicTo(50, 0, 84, 8, 114, 14),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round);

  @override
  bool shouldRepaint(_Loose o) => o.color != color;
}

void say(BuildContext context, String text, {String? action, VoidCallback? onAction}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(text),
      duration: const Duration(seconds: 4),
      action: action == null ? null : SnackBarAction(label: action, onPressed: onAction!),
    ));
}

Future<T?> openSheet<T>(BuildContext context, Widget child) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), child: child),
      ),
    );

Future<bool> confirm(BuildContext context, {required String title, required String text, required String action}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: context.mx.danger, foregroundColor: context.mx.surface),
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

/// Asks for one line or a block of text; returns null when dismissed.
Future<String?> askText(BuildContext context, {required String title, String initial = '', String? hint, int lines = 1, String action = 'Save'}) =>
    openSheet<String>(context, _AskText(title: title, initial: initial, hint: hint, lines: lines, action: action));

class _AskText extends StatefulWidget {
  const _AskText({required this.title, required this.initial, this.hint, required this.lines, required this.action});
  final String title, initial, action;
  final String? hint;
  final int lines;

  @override
  State<_AskText> createState() => _AskTextState();
}

class _AskTextState extends State<_AskText> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 14),
        TextField(
          controller: _text,
          autofocus: true,
          minLines: widget.lines,
          maxLines: widget.lines == 1 ? 1 : 10,
          decoration: InputDecoration(hintText: widget.hint),
          onSubmitted: widget.lines == 1 ? (v) => Navigator.pop(context, v) : null,
        ),
        const SizedBox(height: 14),
        FilledButton(onPressed: () => Navigator.pop(context, _text.text), child: Text(widget.action)),
      ]);
}

String ago(DateTime t, DateTime now) {
  final d = now.difference(t);
  if (d.inMinutes < 1) return 'Just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24 && now.day == t.day) return '${d.inHours} h ago';
  return '${t.day} ${_months[t.month - 1]}';
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

String hhmm(int minute) => '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';
