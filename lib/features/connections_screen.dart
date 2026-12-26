import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../data/connections.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import 'share_sheet.dart';

class ConnectionsScreen extends StatelessWidget {
  const ConnectionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.mx;
    final ws = context.watch<Workspace>();
    return Scaffold(
      appBar: AppBar(title: const Text('Connections')),
      body: Measure(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 28), children: [
          Text('Choose where finished work can go. Each one opens that service with your text filled in; you press send there.',
              style: MxType.text(15.5, color: c.inkSoft)),
          const SizedBox(height: 20),
          LayoutBuilder(builder: (context, box) {
            final n = box.maxWidth > 520 ? 4 : 3;
            final w = (box.maxWidth - (n - 1) * 10) / n;
            return Wrap(spacing: 10, runSpacing: 10, children: [
              for (final l in Connection.values)
                Semantics(
                  button: true,
                  toggled: ws.links.contains(l),
                  child: SizedBox(
                    width: w,
                    height: 124 + MediaQuery.textScalerOf(context).scale(16),
                    child: Pane(
                      onTap: () => ws.toggleLink(l),
                      padding: const EdgeInsets.fromLTRB(8, 18, 8, 10),
                      child: Column(children: [
                        Stack(clipBehavior: Clip.none, children: [
                          LinkTile(l, on: ws.links.contains(l)),
                          if (ws.links.contains(l))
                            Positioned(
                              right: -7,
                              bottom: -7,
                              child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(color: c.spark, shape: BoxShape.circle, border: Border.all(color: c.surface, width: 2)),
                                  child: Icon(Icons.check_rounded, size: 13, color: c.onSpark)),
                            ),
                        ]),
                        const Spacer(),
                        Text(l.label, textAlign: TextAlign.center, maxLines: 2, style: MxType.text(13.5, color: c.ink, weight: FontWeight.w500, height: 1.2)),
                        const Spacer(),
                      ]),
                    ),
                  ),
                ),
            ]);
          }),
        ]),
      ),
    );
  }
}
