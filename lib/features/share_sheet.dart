import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app.dart';
import '../core/theme.dart';
import '../data/connections.dart';
import '../data/exporter.dart';
import '../domain/work.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';

Future<void> showShare(BuildContext context, Work work) async {
  final messenger = ScaffoldMessenger.of(context);
  final said = await openSheet<String>(context, _ShareSheet(work, exportWork(work, context.palette)));
  if (said != null) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(said)));
  }
}

class _ShareSheet extends StatelessWidget {
  const _ShareSheet(this.work, this.file);
  final Work work;
  final Export file;

  Future<void> _file(BuildContext context) async {
    final nav = Navigator.of(context);
    try {
      final data = Uint8List.fromList(utf8.encode(file.text));
      await Share.shareXFiles([XFile.fromData(data, mimeType: file.mime, name: file.name)],
          fileNameOverrides: [file.name], subject: work.title, sharePositionOrigin: const Rect.fromLTWH(0, 0, 1, 1));
      nav.pop();
    } on Object {
      nav.pop('This device could not share the file. Copy it instead.');
    }
  }

  Future<void> _copy(BuildContext context, String text, String said) async {
    final nav = Navigator.of(context);
    await Clipboard.setData(ClipboardData(text: text));
    nav.pop(said);
  }

  Future<void> _send(BuildContext context, Connection to) async {
    final nav = Navigator.of(context);
    var ok = false;
    try {
      ok = await launchUrl(to.compose(work.title, plainText(work)), mode: LaunchMode.externalApplication);
    } on PlatformException {
      ok = false;
    }
    nav.pop(ok ? null : 'Could not open ${to.label} on this device');
  }

  @override
  Widget build(BuildContext context) {
    final links = context.watch<Workspace>().links;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Share', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 2),
      Text(file.name, style: MxType.text(14, color: context.mx.inkSoft)),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(child: FilledButton.icon(onPressed: () => _file(context), icon: const Icon(Icons.ios_share_rounded), label: const Text('Send file'))),
        const SizedBox(width: 10),
        Expanded(
            child: OutlinedButton.icon(
                onPressed: () => _copy(context, file.text, 'Copied ${file.name}'), icon: const Icon(Icons.copy_rounded), label: const Text('Copy file'))),
      ]),
      const SizedBox(height: 18),
      Text('Send as text', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 6),
      for (final l in Connection.values)
        if (links.contains(l))
          ListTile(contentPadding: EdgeInsets.zero, leading: LinkTile(l, size: 40), title: Text(l.label), subtitle: Text(l.about), onTap: () => _send(context, l)),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () {
            final router = GoRouter.of(context);
            Navigator.pop(context);
            router.push('/connections');
          },
          child: const Text('Choose connections'),
        ),
      ),
    ]);
  }
}

/// A plain lettered tile. MANIX does not use the services' own logos.
class LinkTile extends StatelessWidget {
  const LinkTile(this.link, {super.key, this.size = 52, this.on = true});
  final Connection link;
  final double size;
  final bool on;

  static const _icons = {
    Connection.email: Icons.mail_outline_rounded,
    Connection.calendar: Icons.event_outlined,
    Connection.sms: Icons.sms_outlined,
    Connection.whatsapp: Icons.chat_outlined,
    Connection.telegram: Icons.send_outlined,
    Connection.gmail: Icons.mark_email_unread_outlined,
    Connection.outlook: Icons.forward_to_inbox_outlined,
    Connection.x: Icons.short_text_rounded,
    Connection.reddit: Icons.forum_outlined,
  };

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: size,
        height: size,
        decoration: BoxDecoration(color: on ? Color(link.tint) : context.mx.sunken, borderRadius: BorderRadius.circular(size * .3)),
        child: Icon(_icons[link], size: size * .48, color: on ? Colors.white : context.mx.inkSoft),
      );
}
