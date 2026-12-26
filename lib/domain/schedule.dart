import 'package:flutter/foundation.dart';
import 'capability.dart';
import 'work.dart';

enum Repeat {
  daily('Every day'),
  weekdays('Weekdays'),
  weekly('Every week');

  const Repeat(this.label);
  final String label;
}

/// A prompt that starts by itself at a set time.
@immutable
class Schedule {
  const Schedule({
    required this.id,
    required this.prompt,
    required this.kind,
    required this.repeat,
    required this.minute,
    required this.since,
    this.weekday = DateTime.monday,
    this.on = true,
    this.lastRun,
  });

  factory Schedule.fromJson(Json j) => Schedule(
        id: j['id'] as String,
        prompt: j['prompt'] as String,
        kind: Capability.values.byName(j['kind'] as String),
        repeat: Repeat.values.byName(j['repeat'] as String),
        minute: j['minute'] as int,
        weekday: j['weekday'] as int,
        on: j['on'] as bool,
        since: DateTime.parse(j['since'] as String),
        lastRun: j['lastRun'] == null ? null : DateTime.parse(j['lastRun'] as String),
      );

  final String id;
  final String prompt;
  final Capability kind;
  final Repeat repeat;

  /// Minutes after midnight.
  final int minute;
  final int weekday;
  final bool on;

  /// Nothing scheduled before this moment is ever started.
  final DateTime since;
  final DateTime? lastRun;

  bool _runsOn(DateTime day) => switch (repeat) {
        Repeat.daily => true,
        Repeat.weekdays => day.weekday <= DateTime.friday,
        Repeat.weekly => day.weekday == weekday,
      };

  DateTime _at(DateTime day, int offset) => DateTime(day.year, day.month, day.day + offset, minute ~/ 60, minute % 60);

  /// True when a run was missed or is due now. Several missed runs count once.
  bool isDue(DateTime now) {
    if (!on) return false;
    final after = lastRun ?? since;
    for (var i = 0; i >= -7; i--) {
      final t = _at(now, i);
      if (_runsOn(t) && !t.isAfter(now)) return t.isAfter(after);
    }
    return false;
  }

  DateTime next(DateTime now) {
    for (var i = 0; ; i++) {
      final t = _at(now, i);
      if (_runsOn(t) && t.isAfter(now)) return t;
    }
  }

  Schedule copyWith({bool? on, DateTime? lastRun, DateTime? since}) => Schedule(
        id: id,
        prompt: prompt,
        kind: kind,
        repeat: repeat,
        minute: minute,
        weekday: weekday,
        on: on ?? this.on,
        since: since ?? this.since,
        lastRun: lastRun ?? this.lastRun,
      );

  Json toJson() => {
        'id': id,
        'prompt': prompt,
        'kind': kind.name,
        'repeat': repeat.name,
        'minute': minute,
        'weekday': weekday,
        'on': on,
        'since': since.toIso8601String(),
        if (lastRun != null) 'lastRun': lastRun!.toIso8601String(),
      };
}
