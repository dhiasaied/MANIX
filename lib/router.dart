import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'features/colours_screen.dart';
import 'features/computer_screen.dart';
import 'features/connections_screen.dart';
import 'features/files_screen.dart';
import 'features/home_screen.dart';
import 'features/settings_screen.dart';
import 'features/shell.dart';
import 'features/task_screen.dart';
import 'features/tasks_screen.dart';
import 'features/templates_screen.dart';
import 'features/welcome_screen.dart';
import 'features/work_screen.dart';
import 'state/workspace.dart';

GoRouter buildRouter(Workspace ws, String start) {
  final root = GlobalKey<NavigatorState>();
  GoRoute page(String path, Widget Function(GoRouterState s) build) =>
      GoRoute(path: path, parentNavigatorKey: root, builder: (_, s) => build(s));
  StatefulShellBranch tab(String path, Widget child) =>
      StatefulShellBranch(routes: [GoRoute(path: path, builder: (_, __) => child)]);
  return GoRouter(
    navigatorKey: root,
    initialLocation: start,
    refreshListenable: ws,
    redirect: (_, s) {
      final atDoor = s.matchedLocation == '/welcome';
      if (!ws.welcomed) return atDoor ? null : '/welcome';
      return atDoor ? '/' : null;
    },
    errorBuilder: (_, __) => const MissingScreen(),
    routes: [
      StatefulShellRoute.indexedStack(
        parentNavigatorKey: root,
        builder: (_, __, shell) => Shell(shell),
        branches: [
          tab('/', const HomeScreen()),
          tab('/tasks', const TasksScreen()),
          tab('/templates', const TemplatesScreen()),
          tab('/files', const FilesScreen()),
        ],
      ),
      page('/welcome', (_) => const WelcomeScreen()),
      page('/task/:id', (s) => TaskScreen(s.pathParameters['id']!)),
      page('/work/:id', (s) => WorkScreen(s.pathParameters['id']!)),
      page('/computer', (_) => const ComputerScreen()),
      page('/connections', (_) => const ConnectionsScreen()),
      page('/colours', (_) => const ColoursScreen()),
      page('/settings', (_) => const SettingsScreen()),
    ],
  );
}
