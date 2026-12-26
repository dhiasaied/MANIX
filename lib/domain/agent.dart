import 'package:flutter/foundation.dart';
import 'capability.dart';
import 'work.dart';

/// What the person asked for, with any text or table they attached.
@immutable
class Brief {
  const Brief(this.prompt, {this.material = '', this.kind = Capability.docs, this.depth = Depth.standard});
  final String prompt;
  final String material;
  final Capability kind;
  final Depth depth;
}

/// The desk the agent works at during a step; decides what the live view shows.
enum Desk { reading, writing, team, layout, checking }

@immutable
class PlanStep {
  const PlanStep(this.title, this.detail, this.desk, this.millis);
  factory PlanStep.fromJson(Json j) =>
      PlanStep(j['t'] as String, j['d'] as String, Desk.values.byName(j['k'] as String), j['ms'] as int);

  final String title;
  final String detail;
  final Desk desk;
  final int millis;

  Json toJson() => {'t': title, 'd': detail, 'k': desk.name, 'ms': millis};
}

@immutable
class Outcome {
  const Outcome(this.work, this.reply);
  final Work work;

  /// What the agent says when it hands the work over.
  final String reply;
}

/// The seam between the app and whatever does the work. The app ships with
/// an on-device implementation; a hosted model can replace it here.
abstract interface class Agent {
  /// Guesses the capability from the words of a prompt.
  Capability guess(String prompt);
  List<PlanStep> plan(Brief brief);
  Future<Outcome> compose(Brief brief);
  List<PlanStep> planRevision(Work work, String instruction);
  Future<Outcome> revise(Work work, String instruction);
}
