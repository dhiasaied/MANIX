import 'package:flutter/foundation.dart';
import 'agent.dart';
import 'capability.dart';
import 'work.dart';

enum RunState { working, done, stopped }

/// One round of work: the first makes the piece, later ones revise it.
/// Progress is a function of the clock, so a run continues while the app is
/// closed and is simply further along when it opens again.
@immutable
class Run {
  const Run({required this.instruction, required this.plan, required this.startedAt, this.outcome, this.stoppedAt});

  factory Run.fromJson(Json j) => Run(
        instruction: j['instruction'] as String,
        plan: [for (final s in j['plan'] as List) PlanStep.fromJson(s as Json)],
        startedAt: DateTime.parse(j['startedAt'] as String),
        stoppedAt: j['stoppedAt'] == null ? null : DateTime.parse(j['stoppedAt'] as String),
        outcome: j['work'] == null ? null : Outcome(Work.fromJson(j['work'] as Json), j['reply'] as String),
      );

  final String instruction;
  final List<PlanStep> plan;
  final DateTime startedAt;
  final DateTime? stoppedAt;

  /// Known as soon as the agent has composed it, shown once the plan is done.
  final Outcome? outcome;

  int get totalMillis => plan.fold(0, (s, p) => s + p.millis);

  int elapsed(DateTime now) =>
      (stoppedAt ?? now).difference(startedAt).inMilliseconds.clamp(0, totalMillis);

  RunState state(DateTime now) {
    if (elapsed(now) >= totalMillis && outcome != null) return RunState.done;
    return stoppedAt != null ? RunState.stopped : RunState.working;
  }

  /// Steps completed, with the current step's share as the fraction.
  double position(DateTime now) {
    var left = elapsed(now);
    for (var i = 0; i < plan.length; i++) {
      if (left < plan[i].millis) return i + left / plan[i].millis;
      left -= plan[i].millis;
    }
    return plan.length.toDouble();
  }

  Run copyWith({String? instruction, List<PlanStep>? plan, Outcome? outcome, DateTime? stoppedAt}) => Run(
        instruction: instruction ?? this.instruction,
        plan: plan ?? this.plan,
        startedAt: startedAt,
        outcome: outcome ?? this.outcome,
        stoppedAt: stoppedAt ?? this.stoppedAt,
      );

  Json toJson() => {
        'instruction': instruction,
        'plan': [for (final p in plan) p.toJson()],
        'startedAt': startedAt.toIso8601String(),
        if (stoppedAt != null) 'stoppedAt': stoppedAt!.toIso8601String(),
        if (outcome != null) ...{'work': outcome!.work.toJson(), 'reply': outcome!.reply},
      };
}

@immutable
class AgentTask {
  const AgentTask({
    required this.id,
    required this.title,
    required this.kind,
    required this.depth,
    required this.runs,
    this.material = '',
    this.work,
    this.pinned = false,
    this.seen = false,
  });

  factory AgentTask.fromJson(Json j) => AgentTask(
        id: j['id'] as String,
        title: j['title'] as String,
        kind: Capability.values.byName(j['kind'] as String),
        depth: Depth.values.byName(j['depth'] as String),
        material: j['material'] as String,
        runs: [for (final r in j['runs'] as List) Run.fromJson(r as Json)],
        work: j['work'] == null ? null : Work.fromJson(j['work'] as Json),
        pinned: j['pinned'] as bool,
        seen: j['seen'] as bool,
      );

  final String id;
  final String title;
  final Capability kind;
  final Depth depth;
  final String material;
  final List<Run> runs;

  /// The piece as it stands, including edits made by hand.
  final Work? work;
  final bool pinned;
  final bool seen;

  Run get lastRun => runs.last;
  DateTime get startedAt => runs.first.startedAt;
  DateTime get touchedAt => lastRun.startedAt;
  RunState state(DateTime now) => lastRun.state(now);
  int stepsDone(DateTime now) => runs.fold(0, (s, r) => s + r.position(now).floor());

  AgentTask copyWith({String? title, List<Run>? runs, Work? work, bool? pinned, bool? seen}) => AgentTask(
        id: id,
        title: title ?? this.title,
        kind: kind,
        depth: depth,
        material: material,
        runs: runs ?? this.runs,
        work: work ?? this.work,
        pinned: pinned ?? this.pinned,
        seen: seen ?? this.seen,
      );

  AgentTask withLastRun(Run run) => copyWith(runs: [...runs.take(runs.length - 1), run]);

  Json toJson() => {
        'id': id,
        'title': title,
        'kind': kind.name,
        'depth': depth.name,
        'material': material,
        'runs': [for (final r in runs) r.toJson()],
        if (work != null) 'work': work!.toJson(),
        'pinned': pinned,
        'seen': seen,
      };
}
