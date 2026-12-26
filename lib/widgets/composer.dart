import 'package:flutter/material.dart';
import '../core/theme.dart';
import 'common.dart';

/// Where every task begins. The tall form sits on the home screen; the
/// compact one closes a conversation.
class Composer extends StatefulWidget {
  const Composer({
    super.key,
    required this.controller,
    required this.onSend,
    required this.hint,
    this.focus,
    this.compact = false,
    this.tools = const [],
    this.attachment,
    this.onStop,
  });

  final TextEditingController controller;
  final ValueChanged<String> onSend;
  final String hint;
  final FocusNode? focus;
  final bool compact;
  final List<Widget> tools;
  final Widget? attachment;

  /// When set and the field is empty, the send button stops the run.
  final VoidCallback? onStop;

  @override
  State<Composer> createState() => _ComposerState();
}

class _ComposerState extends State<Composer> {
  late final _own = FocusNode();
  FocusNode get _focus => widget.focus ?? _own;

  @override
  void dispose() {
    _own.dispose();
    super.dispose();
  }

  void _send() {
    final t = widget.controller.text.trim();
    if (t.isEmpty) return;
    widget.controller.clear();
    _focus.unfocus();
    widget.onSend(t);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    final send = ListenableBuilder(
      listenable: widget.controller,
      builder: (_, __) {
        final empty = widget.controller.text.trim().isEmpty;
        if (empty && widget.onStop != null) {
          return RoundButton(Icons.stop_rounded, label: 'Stop', filled: true, onTap: widget.onStop);
        }
        return RoundButton(Icons.arrow_upward_rounded, label: 'Send', filled: true, onTap: empty ? null : _send);
      },
    );
    final field = TextField(
      controller: widget.controller,
      focusNode: _focus,
      minLines: widget.compact ? 1 : 3,
      maxLines: widget.compact ? 4 : 8,
      textCapitalization: TextCapitalization.sentences,
      style: MxType.text(16, color: c.ink),
      decoration: InputDecoration(
        hintText: widget.hint,
        hintStyle: MxType.text(16, color: c.inkSoft),
        filled: false,
        isDense: true,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        contentPadding: widget.compact ? const EdgeInsets.symmetric(vertical: 11) : EdgeInsets.zero,
      ),
    );
    return ListenableBuilder(
      listenable: _focus,
      builder: (_, child) => AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: widget.compact ? const EdgeInsets.fromLTRB(18, 6, 6, 6) : const EdgeInsets.fromLTRB(18, 18, 12, 12),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: _focus.hasFocus ? c.mainText : c.line, width: 1.4),
        ),
        child: child,
      ),
      child: widget.compact
          ? Row(crossAxisAlignment: CrossAxisAlignment.end, children: [Expanded(child: field), const SizedBox(width: 8), send])
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(padding: const EdgeInsets.only(right: 6), child: field),
              if (widget.attachment != null) ...[const SizedBox(height: 10), widget.attachment!],
              const SizedBox(height: 14),
              Row(children: [
                for (final t in widget.tools) Padding(padding: const EdgeInsets.only(right: 8), child: t),
                const Spacer(),
                send,
              ]),
            ]),
    );
  }
}
