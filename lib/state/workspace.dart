import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/connections.dart';
import '../domain/agent.dart';
import '../domain/capability.dart';
import '../domain/schedule.dart';
import '../domain/task.dart';
import '../domain/work.dart';

/// Everything the person owns in MANIX, stored on the device.
class Workspace extends ChangeNotifier {
  Workspace(this._prefs, this.agent, {DateTime Function()? clock}) : clock = clock ?? DateTime.now {
    _load();
    _wake();
  }

  static const _key = 'manix.workspace';

  final SharedPreferences _prefs;
  final Agent agent;
  final DateTime Function() clock;

  final _tasks = <AgentTask>[];
  final _schedules = <Schedule>[];
  final _links = <Connection>{Connection.email};
  String _name = '';
  String _notes = '';
  Depth _depth = Depth.standard;
  bool _welcomed = false;
  Timer? _beat;
  Timer? _watch;
  int _serial = 0;
  bool _gone = false;

  /// The task that finished last while the app was open; the shell shows it.
  final finished = ValueNotifier<AgentTask?>(null);

  bool get welcomed => _welcomed;
  String get name => _name;
  String get notes => _notes;
  Depth get depth => _depth;
  Set<Connection> get links => Set.unmodifiable(_links);
  List<Schedule> get schedules => List.unmodifiable(_schedules);

  /// Pinned first, then the most recently touched.
  List<AgentTask> get tasks => [..._tasks]..sort((a, b) =>
      a.pinned != b.pinned ? (a.pinned ? -1 : 1) : b.touchedAt.compareTo(a.touchedAt));

  Iterable<AgentTask> get running => _tasks.where((t) => t.state(clock()) == RunState.working);

  AgentTask? task(String id) {
    for (final t in _tasks) {
      if (t.id == id) return t;
    }
    return null;
  }

  // ------------------------------------------------------------------- tasks

  Future<AgentTask> start(String prompt, {Capability? kind, String material = '', Depth? depth}) async {
    final brief = Brief(prompt.trim(), material: material, kind: kind ?? agent.guess(prompt), depth: depth ?? _depth);
    final run = Run(instruction: brief.prompt, plan: agent.plan(brief), startedAt: clock());
    final t = AgentTask(
      id: _id(),
      title: brief.prompt.split('\n').first,
      kind: brief.kind,
      depth: brief.depth,
      material: material,
      runs: [run],
    );
    _tasks.add(t);
    _changed();
    await _compose(t.id, brief);
    return t;
  }

  Future<void> _compose(String id, Brief brief) async {
    final o = await agent.compose(brief);
    final t = task(id);
    if (t == null) return;
    _put(t.withLastRun(t.lastRun.copyWith(outcome: o)));
  }

  /// A note sent while working changes the brief; one sent afterwards starts
  /// a revision of the finished piece.
  Future<void> tell(String id, String text) async {
    final t = task(id);
    if (t == null || text.trim().isEmpty) return;
    final now = clock();
    if (t.state(now) == RunState.working && t.runs.length == 1) {
      final run = t.lastRun;
      final note = '${run.instruction}\n${text.trim()}';
      final at = run.position(now).floor() + 1;
      final plan = [...run.plan]..insert(at, PlanStep('Take in your note', text.trim(), Desk.reading, 1200));
      _put(t.withLastRun(run.copyWith(instruction: note, plan: plan)));
      await _compose(id, Brief(note, material: t.material, kind: t.kind, depth: t.depth));
      return;
    }
    final work = t.work;
    if (work == null) {
      await retry(id, extra: text.trim());
      return;
    }
    final run = Run(instruction: text.trim(), plan: agent.planRevision(work, text.trim()), startedAt: now);
    _put(t.copyWith(runs: [...t.runs, run], seen: false));
    final o = await agent.revise(work, text.trim());
    final again = task(id);
    if (again != null) _put(again.withLastRun(again.lastRun.copyWith(outcome: o)));
  }

  void stop(String id) {
    final t = task(id);
    if (t == null || t.state(clock()) != RunState.working) return;
    _put(t.withLastRun(t.lastRun.copyWith(stoppedAt: clock())));
  }

  /// Starts a stopped task again from the beginning.
  Future<void> retry(String id, {String extra = ''}) async {
    final t = task(id);
    if (t == null) return;
    final last = t.lastRun;
    if (t.work != null) {
      _put(t.copyWith(runs: t.runs.take(t.runs.length - 1).toList()));
      return tell(id, last.instruction);
    }
    final prompt = extra.isEmpty ? last.instruction : '${last.instruction}\n$extra';
    final brief = Brief(prompt, material: t.material, kind: t.kind, depth: t.depth);
    _put(t.withLastRun(Run(instruction: prompt, plan: agent.plan(brief), startedAt: clock())));
    await _compose(id, brief);
  }

  void rename(String id, String title) {
    final t = task(id);
    if (t != null && title.trim().isNotEmpty) _put(t.copyWith(title: title.trim()));
  }

  void togglePin(String id) {
    final t = task(id);
    if (t != null) _put(t.copyWith(pinned: !t.pinned));
  }

  void markSeen(String id) {
    final t = task(id);
    if (t != null && !t.seen && t.state(clock()) != RunState.working) _put(t.copyWith(seen: true));
  }

  void saveWork(String id, Work work) {
    final t = task(id);
    if (t != null) _put(t.copyWith(work: work));
  }

  /// Removes a task and returns a function that puts it back.
  VoidCallback remove(String id) {
    final i = _tasks.indexWhere((t) => t.id == id);
    if (i < 0) return () {};
    final gone = _tasks.removeAt(i);
    _changed();
    return () {
      _tasks.insert(i.clamp(0, _tasks.length), gone);
      _changed();
    };
  }

  // --------------------------------------------------------------- schedules

  void addSchedule(String prompt, Capability kind, Repeat repeat, int minute, int weekday) {
    _schedules.add(Schedule(
        id: _id(), prompt: prompt.trim(), kind: kind, repeat: repeat, minute: minute, weekday: weekday, since: clock()));
    _changed();
  }

  void switchSchedule(String id, bool on) {
    final i = _schedules.indexWhere((s) => s.id == id);
    if (i < 0) return;
    _schedules[i] = _schedules[i].copyWith(on: on, lastRun: on ? clock() : null);
    _changed();
  }

  void removeSchedule(String id) {
    _schedules.removeWhere((s) => s.id == id);
    _changed();
  }

  /// Starts whatever fell due, including while the app was closed.
  void runDue() {
    final now = clock();
    for (var i = 0; i < _schedules.length; i++) {
      final s = _schedules[i];
      if (!s.isDue(now)) continue;
      _schedules[i] = s.copyWith(lastRun: now);
      unawaited(start(s.prompt, kind: s.kind));
    }
  }

  // ---------------------------------------------------------------- settings

  void welcome(String name) {
    _name = name.trim();
    _welcomed = true;
    _changed();
  }

  void setName(String v) {
    _name = v.trim();
    _changed();
  }

  void setDepth(Depth d) {
    _depth = d;
    _changed();
  }

  void setNotes(String v) {
    _notes = v;
    _save();
  }

  void toggleLink(Connection c) {
    if (!_links.remove(c)) _links.add(c);
    _changed();
  }

  Future<void> eraseAll() async {
    _tasks.clear();
    _schedules.clear();
    _links
      ..clear()
      ..add(Connection.email);
    _name = '';
    _notes = '';
    _depth = Depth.standard;
    _welcomed = false;
    finished.value = null;
    notifyListeners();
    await _prefs.remove(_key);
  }

  // ----------------------------------------------------------------- engine

  String _id() => '${clock().millisecondsSinceEpoch.toRadixString(36)}${(_serial++).toRadixString(36)}';

  void _put(AgentTask t) {
    final i = _tasks.indexWhere((x) => x.id == t.id);
    if (i < 0) return;
    _tasks[i] = t;
    _changed();
  }

  void _changed() {
    if (_gone) return;
    _settle(quiet: false);
    _save();
    notifyListeners();
    if (_beat == null && running.isNotEmpty) {
      _beat = Timer.periodic(const Duration(milliseconds: 120), (_) => _tick());
    }
  }

  void _tick() {
    if (_settle(quiet: false)) _save();
    if (running.isEmpty) {
      _beat?.cancel();
      _beat = null;
    }
    notifyListeners();
  }

  /// Hands over the work of every run that has reached the end of its plan.
  bool _settle({required bool quiet}) {
    var any = false;
    for (var i = 0; i < _tasks.length; i++) {
      final t = _tasks[i];
      final o = t.lastRun.outcome;
      if (o == null || t.lastRun.stoppedAt != null || t.state(clock()) != RunState.done) continue;
      // stoppedAt doubles as the mark that this run was handed over.
      _tasks[i] = t
          .withLastRun(t.lastRun.copyWith(stoppedAt: t.lastRun.startedAt.add(Duration(milliseconds: t.lastRun.totalMillis))))
          .copyWith(work: o.work, title: o.work.title, seen: false);
      any = true;
      if (!quiet) finished.value = _tasks[i];
    }
    return any;
  }

  void _wake() {
    _settle(quiet: true);
    // A run whose work was not composed before the app closed starts again.
    for (final t in [..._tasks]) {
      if (t.lastRun.outcome == null && t.lastRun.stoppedAt == null) unawaited(retry(t.id));
    }
    runDue();
    _changed();
    _watch = Timer.periodic(const Duration(seconds: 20), (_) => runDue());
  }

  void _load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Json;
      _tasks.addAll([for (final t in j['tasks'] as List) AgentTask.fromJson(t as Json)]);
      _schedules.addAll([for (final s in j['schedules'] as List) Schedule.fromJson(s as Json)]);
      final known = Connection.values.asNameMap();
      _links
        ..clear()
        ..addAll([for (final l in j['links'] as List) if (known[l] != null) known[l]!]);
      _name = j['name'] as String;
      _notes = j['notes'] as String;
      _depth = Depth.values.byName(j['depth'] as String);
      _welcomed = j['welcomed'] as bool;
    } on Object catch (e) {
      // Keep a copy instead of overwriting something we could not read.
      debugPrint('Could not read the saved workspace: $e');
      _prefs.setString('$_key.unreadable', raw);
      _tasks.clear();
      _schedules.clear();
    }
  }

  void _save() {
    _prefs.setString(
        _key,
        jsonEncode({
          'tasks': [for (final t in _tasks) t.toJson()],
          'schedules': [for (final s in _schedules) s.toJson()],
          'links': [for (final l in _links) l.name],
          'name': _name,
          'notes': _notes,
          'depth': _depth.name,
          'welcomed': _welcomed,
        }));
  }

  @override
  void dispose() {
    _gone = true;
    _beat?.cancel();
    _watch?.cancel();
    finished.dispose();
    super.dispose();
  }
}
