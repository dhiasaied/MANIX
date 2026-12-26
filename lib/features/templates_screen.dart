import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../data/on_device_agent.dart';
import '../data/templates.dart';
import '../domain/agent.dart';
import '../domain/capability.dart';
import '../domain/work.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import '../widgets/work_preview.dart';
import 'shell.dart';

class TemplatesScreen extends StatefulWidget {
  const TemplatesScreen({super.key});

  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  Capability? _kind;
  final _works = <Template, Work>{};

  @override
  void initState() {
    super.initState();
    _draw();
  }

  /// Previews are the real result of each template, not pictures of one.
  Future<void> _draw() async {
    const agent = OnDeviceAgent();
    for (final t in templates) {
      _works[t] = (await agent.compose(Brief(t.prompt, material: t.material, kind: t.kind))).work;
    }
    if (mounted) setState(() {});
  }

  Future<void> _use(Template t) async {
    final ws = context.read<Workspace>();
    final router = GoRouter.of(context);
    final task = await ws.start(t.prompt, kind: t.kind, material: t.material);
    router.push('/task/${task.id}');
  }

  @override
  Widget build(BuildContext context) {
    final list = [for (final t in templates) if (_kind == null || t.kind == _kind) t];
    return Measure(
      width: 1000,
      child: CustomScrollView(slivers: [
        const SliverToBoxAdapter(child: TabHeader('Templates')),
        SliverToBoxAdapter(
          child: PickRow(children: [
            Pick(label: 'All', on: _kind == null, onTap: () => setState(() => _kind = null)),
            for (final k in Capability.values)
              Pick(label: k.label, icon: capabilityIcons[k], on: _kind == k, onTap: () => setState(() => _kind = k)),
          ]),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          sliver: SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 260,
                mainAxisSpacing: 18,
                crossAxisSpacing: 14,
                mainAxisExtent: 172 + MediaQuery.textScalerOf(context).scale(34)),
            itemCount: list.length,
            itemBuilder: (context, i) => _Card(list[i], _works[list[i]], () => _use(list[i])),
          ),
        ),
      ]),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card(this.template, this.work, this.onTap);
  final Template template;
  final Work? work;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'Use template ${template.title}',
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: double.infinity,
                  color: context.mx.sunken,
                  child: work == null ? null : FittedBox(fit: BoxFit.cover, alignment: previewAnchor(work!), child: SizedBox(width: 260, child: WorkPreview(work!))),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(template.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
            Text(template.kind.label, style: MxType.text(13.5, color: context.mx.inkSoft)),
          ]),
        ),
      );
}
