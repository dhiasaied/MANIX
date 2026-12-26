import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/palette.dart';
import 'core/theme.dart';
import 'data/on_device_agent.dart';
import 'domain/agent.dart';
import 'router.dart';
import 'state/theme_controller.dart';
import 'state/workspace.dart';

class ManixApp extends StatefulWidget {
  const ManixApp({super.key, required this.prefs, this.agent = const OnDeviceAgent(), this.clock, this.start = '/'});
  final SharedPreferences prefs;

  /// Replace this to connect a hosted model.
  final Agent agent;
  final DateTime Function()? clock;
  final String start;

  @override
  State<ManixApp> createState() => _ManixAppState();
}

class _ManixAppState extends State<ManixApp> with WidgetsBindingObserver {
  late final _theme = ThemeController(widget.prefs);
  late final _workspace = Workspace(widget.prefs, widget.agent, clock: widget.clock);
  late final GoRouter _router = buildRouter(_workspace, widget.start);
  final _messenger = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _workspace.finished.addListener(_announce);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _workspace.runDue();
  }

  /// Tells the person when a task ends while they are somewhere else.
  void _announce() {
    final t = _workspace.finished.value;
    if (t == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final here = _router.routerDelegate.currentConfiguration.last.matchedLocation;
      if (here == '/task/${t.id}') return;
      _messenger.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('${t.title} is ready', maxLines: 1, overflow: TextOverflow.ellipsis),
          action: SnackBarAction(label: 'Open', onPressed: () => _router.push('/task/${t.id}')),
        ));
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _workspace.finished.removeListener(_announce);
    _router.dispose();
    _workspace.dispose();
    _theme.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: _theme),
          ChangeNotifierProvider.value(value: _workspace),
        ],
        child: Consumer<ThemeController>(
          builder: (context, theme, _) => MaterialApp.router(
            title: 'MANIX',
            debugShowCheckedModeBanner: false,
            scaffoldMessengerKey: _messenger,
            theme: buildTheme(theme.palette, dark: false),
            darkTheme: buildTheme(theme.palette, dark: true),
            themeMode: theme.mode,
            themeAnimationDuration: const Duration(milliseconds: 260),
            routerConfig: _router,
            // Very large text is honoured up to the point where the fixed
            // parts of the composer and the grid stop fitting a phone.
            builder: (context, child) => MediaQuery.withClampedTextScaling(maxScaleFactor: 1.6, child: child!),
          ),
        ),
      );
}

/// The palette in use, for exports.
extension PaletteOf on BuildContext {
  Palette get palette => read<ThemeController>().palette;
}
