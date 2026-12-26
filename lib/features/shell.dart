import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import '../widgets/logo.dart';

const _tabs = [
  (Icons.edit_note_rounded, 'New'),
  (Icons.checklist_rounded, 'Tasks'),
  (Icons.dashboard_customize_outlined, 'Templates'),
  (Icons.folder_open_rounded, 'Files'),
];

/// Bottom bar on phones, side rail on wide screens.
class Shell extends StatelessWidget {
  const Shell(this.shell, {super.key});
  final StatefulNavigationShell shell;

  void _go(int i) => shell.goBranch(i, initialLocation: i == shell.currentIndex);

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    final busy = context.select<Workspace, int>((w) => w.running.length);
    final items = [
      for (final (i, (icon, label)) in _tabs.indexed)
        _Tab(icon: icon, label: label, on: i == shell.currentIndex, badge: i == 1 ? busy : 0, onTap: () => _go(i)),
    ];
    if (context.wide) {
      return Scaffold(
        body: SafeArea(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(
              width: 104,
              decoration: BoxDecoration(border: Border(right: BorderSide(color: c.line))),
              child: Column(children: [
                const SizedBox(height: 22),
                const ThreadMark(size: 40),
                const SizedBox(height: 30),
                for (final w in items) SizedBox(height: 72, child: w),
              ]),
            ),
            Expanded(child: shell),
          ]),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(bottom: false, child: shell),
      bottomNavigationBar: Material(
        color: c.surface,
        shape: Border(top: BorderSide(color: c.line)),
        child: SafeArea(top: false, child: SizedBox(height: 66, child: Row(children: [for (final w in items) Expanded(child: w)]))),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.icon, required this.label, required this.on, required this.badge, required this.onTap});
  final IconData icon;
  final String label;
  final bool on;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    final color = on ? c.mainText : c.inkSoft;
    return Semantics(
      selected: on,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Badge(
            isLabelVisible: badge > 0,
            label: Text('$badge'),
            backgroundColor: c.main,
            textColor: c.onMain,
            child: Icon(icon, color: color, size: 25),
          ),
          const SizedBox(height: 3),
          MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.25,
              child: Text(label, style: MxType.text(12, color: color, weight: on ? FontWeight.w600 : FontWeight.w500, height: 1.2))),
        ]),
      ),
    );
  }
}

/// The heading row shared by the four tabs.
class TabHeader extends StatelessWidget {
  const TabHeader(this.title, {super.key, this.trailing = const []});
  final String title;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 12, 14),
        child: Row(children: [
          Expanded(child: Text(title, style: Theme.of(context).textTheme.headlineLarge)),
          ...trailing,
        ]),
      );
}

class MissingScreen extends StatelessWidget {
  const MissingScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: EmptyNote(
          title: 'This page is gone',
          text: 'The task may have been removed.',
          action: 'Start a new task',
          onAction: () => context.go('/'),
        ),
      );
}
