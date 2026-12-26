import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../domain/capability.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import '../widgets/work_preview.dart';
import 'shell.dart';

class FilesScreen extends StatefulWidget {
  const FilesScreen({super.key});

  @override
  State<FilesScreen> createState() => _FilesScreenState();
}

class _FilesScreenState extends State<FilesScreen> {
  Capability? _kind;

  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>();
    final all = [for (final t in ws.tasks) if (t.work != null) t];
    final kinds = {for (final t in all) t.kind};
    final kind = kinds.contains(_kind) ? _kind : null;
    final list = [for (final t in all) if (kind == null || t.kind == kind) t];
    return Measure(
      width: 1000,
      child: CustomScrollView(slivers: [
        const SliverToBoxAdapter(child: TabHeader('Files')),
        if (all.isEmpty)
          SliverToBoxAdapter(
            child: EmptyNote(
                title: 'No files yet',
                text: 'Finished work is kept here, ready to open, edit and share.',
                action: 'Browse templates',
                onAction: () => context.go('/templates')),
          )
        else ...[
          if (kinds.length > 1)
            SliverToBoxAdapter(
              child: PickRow(children: [
                Pick(label: 'All', on: kind == null, onTap: () => setState(() => _kind = null)),
                for (final k in Capability.values)
                  if (kinds.contains(k)) Pick(label: k.label, icon: capabilityIcons[k], on: kind == k, onTap: () => setState(() => _kind = k)),
              ]),
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 420, mainAxisSpacing: 20, crossAxisSpacing: 16, mainAxisExtent: 262 + MediaQuery.textScalerOf(context).scale(34)),
              itemCount: list.length,
              itemBuilder: (context, i) {
                final t = list[i];
                return InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => context.push('/work/${t.id}'),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: SizedBox(width: double.infinity, child: FittedBox(fit: BoxFit.cover, alignment: previewAnchor(t.work!), child: SizedBox(width: 390, child: WorkPreview(t.work!))))),
                    ),
                    const SizedBox(height: 10),
                    Text(t.work!.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
                    Text('${t.kind.label}, ${ago(t.touchedAt, ws.clock()).toLowerCase()}', style: MxType.text(13.5, color: context.mx.inkSoft)),
                  ]),
                );
              },
            ),
          ),
        ],
      ]),
    );
  }
}
