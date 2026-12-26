import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme.dart';
import '../../domain/work.dart';
import '../../widgets/common.dart';
import '../../widgets/text_views.dart';
import 'section_sheet.dart';

class DeckEditor extends StatefulWidget {
  const DeckEditor(this.work, this.onChange, {super.key});
  final TextWork work;
  final void Function(Work) onChange;

  @override
  State<DeckEditor> createState() => _DeckEditorState();
}

class _DeckEditorState extends State<DeckEditor> {
  int _page = 0;

  TextWork get w => widget.work;
  int get _last => w.sections.length;

  void _sections(List<Section> s, int page) {
    setState(() => _page = page);
    widget.onChange(w.copyWith(sections: s));
  }

  void _move(int by) {
    final s = [...w.sections];
    s.insert(_page - 1 + by, s.removeAt(_page - 1));
    _sections(s, _page + by);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    final page = _page.clamp(0, _last);
    final inside = page > 0;
    return ListView(padding: const EdgeInsets.only(bottom: 88), children: [
      Measure(
        width: 900,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          GestureDetector(
            onTap: () => editPart(context, w, page - 1, widget.onChange),
            onHorizontalDragEnd: (d) {
              final v = d.primaryVelocity ?? 0;
              if (v.abs() > 120) setState(() => _page = (page + (v < 0 ? 1 : -1)).clamp(0, _last));
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AnimatedSwitcher(
                  duration: context.calm ? Duration.zero : const Duration(milliseconds: 260),
                  child: SlideView(w, page, key: ValueKey(page)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(child: Text('${page + 1} of ${_last + 1}. Tap the slide to edit it.', style: MxType.text(13.5, color: c.inkSoft))),
          const SizedBox(height: 14),
          SizedBox(
            height: 74,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              scrollDirection: Axis.horizontal,
              itemCount: _last + 1,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => Semantics(
                button: true,
                selected: i == page,
                label: 'Slide ${i + 1}',
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: () => setState(() => _page = i),
                  child: Container(
                    width: 124,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12), border: Border.all(color: i == page ? c.mainText : Colors.transparent, width: 2.5)),
                    child: ClipRRect(borderRadius: BorderRadius.circular(8), child: SlideView(w, i)),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              IconButton(tooltip: 'Move slide earlier', onPressed: page > 1 ? () => _move(-1) : null, icon: const Icon(Icons.arrow_back_rounded)),
              IconButton(
                  tooltip: 'Add slide',
                  onPressed: () => _sections([...w.sections]..insert(page, const Section('New slide', ['Add: your first point'])), page + 1),
                  icon: const Icon(Icons.add_rounded)),
              IconButton(
                  tooltip: 'Duplicate slide',
                  onPressed: inside ? () => _sections([...w.sections]..insert(page, w.sections[page - 1]), page + 1) : null,
                  icon: const Icon(Icons.copy_all_outlined)),
              IconButton(
                  tooltip: 'Delete slide',
                  onPressed: inside && _last > 1 ? () => _sections([...w.sections]..removeAt(page - 1), page - 1) : null,
                  icon: const Icon(Icons.delete_outline_rounded)),
              IconButton(tooltip: 'Move slide later', onPressed: inside && page < _last ? () => _move(1) : null, icon: const Icon(Icons.arrow_forward_rounded)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              StylePicks(w, widget.onChange),
              const SizedBox(height: 18),
              FilledButton.icon(
                  onPressed: () => Navigator.of(context, rootNavigator: true)
                      .push(PageRouteBuilder<void>(pageBuilder: (_, __, ___) => _Present(w, page), transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child))),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Present')),
            ]),
          ),
        ]),
      ),
    ]);
  }
}

/// Full screen, in landscape on phones. Tap the right or left half, or swipe.
class _Present extends StatefulWidget {
  const _Present(this.work, this.start);
  final TextWork work;
  final int start;

  @override
  State<_Present> createState() => _PresentState();
}

class _PresentState extends State<_Present> {
  late final _pages = PageController(initialPage: widget.start);

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _pages.dispose();
    super.dispose();
  }

  void _turn(int by) {
    final to = _pages.page!.round() + by;
    if (to < 0) return;
    if (to >= SlideView.count(widget.work)) {
      Navigator.pop(context);
      return;
    }
    context.calm ? _pages.jumpToPage(to) : _pages.animateToPage(to, duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        body: Stack(children: [
          GestureDetector(
            onTapUp: (d) => _turn(d.localPosition.dx > MediaQuery.sizeOf(context).width * .35 ? 1 : -1),
            child: PageView.builder(
                controller: _pages,
                itemCount: SlideView.count(widget.work),
                itemBuilder: (_, i) => Center(child: SlideView(widget.work, i))),
          ),
          Positioned(
            right: 12,
            top: 12,
            child: SafeArea(
              child: IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: Colors.black54, foregroundColor: Colors.white),
                  tooltip: 'Stop presenting',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded)),
            ),
          ),
        ]),
      );
}
