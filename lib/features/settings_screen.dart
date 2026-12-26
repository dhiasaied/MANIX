import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../domain/capability.dart';
import '../state/theme_controller.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import '../widgets/logo.dart';
import 'colours_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    final ws = context.watch<Workspace>();
    final now = ws.clock();
    final tasks = ws.tasks;
    final counts = {for (final k in Capability.values) k: tasks.where((t) => t.kind == k).length};
    final steps = tasks.fold(0, (s, t) => s + t.stepsDone(now));
    Widget head(String t) => Padding(padding: const EdgeInsets.fromLTRB(0, 28, 0, 10), child: Text(t, style: Theme.of(context).textTheme.titleLarge));
    Widget row(IconData icon, String title, String about, VoidCallback onTap) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon),
        title: Text(title, style: Theme.of(context).textTheme.titleMedium),
        subtitle: Text(about, style: MxType.text(14, color: c.inkSoft)),
        trailing: Icon(Icons.chevron_right_rounded, color: c.inkSoft),
        onTap: onTap);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Measure(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
          row(Icons.person_outline_rounded, ws.name.isEmpty ? 'Add your name' : ws.name, 'Used in the greeting', () async {
            final t = await askText(context, title: 'Your first name', initial: ws.name);
            if (t != null) ws.setName(t);
          }),
          row(Icons.format_paint_outlined, 'Colours', context.watch<ThemeController>().palette.name, () => context.push('/colours')),
          row(Icons.cable_rounded, 'Connections', '${ws.links.length} chosen', () => context.push('/connections')),
          row(Icons.desktop_windows_outlined, 'Computer', 'Your desk inside MANIX', () => context.push('/computer')),
          head('Light and dark'),
          const ModePicks(),
          head('Usage'),
          Text(tasks.isEmpty ? 'Nothing yet. Your first task will show up here.' : '${tasks.length} ${tasks.length == 1 ? 'task' : 'tasks'}, $steps steps worked through',
              style: MxType.text(15, color: c.inkSoft)),
          const SizedBox(height: 14),
          for (final k in Capability.values)
            if (counts[k]! > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(children: [
                  SizedBox(width: 118, child: Align(alignment: Alignment.centerLeft, child: FittedBox(fit: BoxFit.scaleDown, child: CapTag(k, size: 14)))),
                  const SizedBox(width: 10),
                  Expanded(
                    child: LinearProgressIndicator(
                        value: counts[k]! / counts.values.reduce((a, b) => a > b ? a : b),
                        minHeight: 10,
                        borderRadius: BorderRadius.circular(4),
                        color: c.main,
                        backgroundColor: c.sunken),
                  ),
                  SizedBox(width: 36, child: Text('${counts[k]}', textAlign: TextAlign.right, style: Theme.of(context).textTheme.titleMedium)),
                ]),
              ),
          head('How MANIX works'),
          Text(
              'This version works on your device. It plans, structures, calculates and lays out what you give it. It does not search the web, '
              'and it marks the places where only you know the facts. Your tasks never leave the device unless you share them.',
              style: MxType.text(15, color: c.ink)),
          head('Your data'),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: c.danger),
            onPressed: () async {
              final yes = await confirm(context,
                  title: 'Erase everything?', text: 'All tasks, files, schedules and notes are removed from this device. This cannot be undone.', action: 'Erase');
              if (!yes || !context.mounted) return;
              context.read<ThemeController>().reset();
              await context.read<Workspace>().eraseAll();
            },
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('Erase everything'),
          ),
          const SizedBox(height: 32),
          const Center(child: Wordmark(size: 24)),
          const SizedBox(height: 6),
          Center(child: Text('Version 1.0.0', style: MxType.text(13.5, color: c.inkSoft))),
        ]),
      ),
    );
  }
}
