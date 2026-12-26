import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:manix/app.dart';
import 'package:manix/state/workspace.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> loadFonts() async {
  Future<ByteData> read(String p) => rootBundle.load(p);
  for (final (family, files) in const [
    ('FamiljenGrotesk', ['FamiljenGrotesk-500', 'FamiljenGrotesk-600', 'FamiljenGrotesk-700']),
    ('Onest', ['Onest-400', 'Onest-500', 'Onest-600', 'Onest-700']),
    ('DejaVuSansMono', ['DejaVuSansMono']),
  ]) {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(read('assets/fonts/$f.ttf'));
    }
    await l.load();
  }
  await (FontLoader('MaterialIcons')..addFont(read('fonts/MaterialIcons-Regular.otf'))).load();
}

/// A widget test that closes the app at the end, so its timers stop.
void appTest(String name, Future<void> Function(WidgetTester t) body) => testWidgets(name, (t) async {
      await body(t);
      await t.pumpWidget(const SizedBox());
    });

const welcomed = '{"tasks":[],"schedules":[],"links":["email"],"name":"Dhia","notes":"","depth":"standard","welcomed":true}';

/// Opens the app at [route] with a clock that follows the test's own time.
Future<Workspace> openApp(WidgetTester t, String route,
    {Size size = const Size(390, 844), double text = 1, String? saved = welcomed, String mode = 'light', bool calm = true}) async {
  SharedPreferences.setMockInitialValues({if (saved != null) 'manix.workspace': saved, 'manix.mode': mode});
  final prefs = await SharedPreferences.getInstance();
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  t.platformDispatcher.textScaleFactorTestValue = text;
  t.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: calm);
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
  await t.pumpWidget(ManixApp(prefs: prefs, start: route, clock: () => t.binding.clock.now().toLocal(), key: UniqueKey()));
  await step(t);
  return space(t);
}

Workspace space(WidgetTester t) => t.element(find.byType(Scaffold).first).read<Workspace>();

/// Fixed pumps: a running task never settles.
Future<void> step(WidgetTester t, [int n = 6]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// Lets a task run to the end of its plan.
Future<void> finish(WidgetTester t) async {
  for (var i = 0; i < 40; i++) {
    await t.pump(const Duration(milliseconds: 500));
  }
}

Future<void> tapOn(WidgetTester t, Finder f) async {
  await t.ensureVisible(f.first);
  await step(t, 2);
  await t.tap(f.first);
  await step(t);
}

void go(WidgetTester t, String route) => GoRouter.of(t.element(find.byType(Scaffold).last)).go(route);
Future<void> openTask(WidgetTester t, String id) async {
  go(t, '/task/$id');
  await t.pump();
}
