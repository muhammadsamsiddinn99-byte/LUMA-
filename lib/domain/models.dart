import 'dart:convert';

enum RhythmType { daily, weekly, monthly, custom }
enum RhythmStatus { active, postponed, resting, paused }
enum TaskStatus { planned, completed, postponed, missed }
enum WorldKind { plant, bush, tree, flower, mushroom, insect, bird }
enum Rarity { simple, unique, rare, elite, legendary, ancient, oneOfAKind }
enum EventType { taskCompleted, taskPostponed, taskMadeUp, taskMissed, periodCompleted, periodMissed, rhythmPaused, rhythmResumed, rhythmRested, rhythmResumedFromRest, goalShrunk }

extension RarityX on Rarity {
  String get label => switch (this) {
        Rarity.simple => 'Sade', Rarity.unique => 'Özgün', Rarity.rare => 'Nadir',
        Rarity.elite => 'Seçkin', Rarity.legendary => 'Efsanevi',
        Rarity.ancient => 'Kadim', Rarity.oneOfAKind => 'Eşsiz',
      };
}

class LumaTask {
  LumaTask({required this.id, required this.title, required this.date, required this.periodKey, this.status = TaskStatus.planned, this.sourceTaskId});
  final String id;
  final String title;
  DateTime date;
  final String periodKey;
  TaskStatus status;
  final String? sourceTaskId;

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'date': date.toIso8601String(), 'periodKey': periodKey, 'status': status.name, 'sourceTaskId': sourceTaskId};
  factory LumaTask.fromJson(Map<String, dynamic> j) => LumaTask(
    id: j['id'], title: j['title'], date: DateTime.parse(j['date']), periodKey: j['periodKey'] ?? '',
    status: TaskStatus.values.byName(j['status'] ?? 'planned'), sourceTaskId: j['sourceTaskId'],
  );
}

class RhythmPeriod {
  RhythmPeriod({required this.key, required this.start, required this.end, required this.expected, this.completed = 0, this.finalized = false, this.missed = false});
  final String key;
  final DateTime start;
  final DateTime end;
  final int expected;
  int completed;
  bool finalized;
  bool missed;

  double get progress => expected == 0 ? 0 : (completed / expected).clamp(0, 1);
  Map<String, dynamic> toJson() => {'key': key, 'start': start.toIso8601String(), 'end': end.toIso8601String(), 'expected': expected, 'completed': completed, 'finalized': finalized, 'missed': missed};
  factory RhythmPeriod.fromJson(Map<String, dynamic> j) => RhythmPeriod(
    key: j['key'], start: DateTime.parse(j['start']), end: DateTime.parse(j['end']), expected: j['expected'] ?? 1,
    completed: j['completed'] ?? 0, finalized: j['finalized'] ?? false, missed: j['missed'] ?? false,
  );
}

class Rhythm {
  Rhythm({required this.id, required this.type, required this.expected, this.status = RhythmStatus.active, List<RhythmPeriod>? periods}) : periods = periods ?? [];
  final String id;
  final RhythmType type;
  int expected;
  RhythmStatus status;
  List<RhythmPeriod> periods;

  RhythmPeriod current(DateTime now) {
    final key = periodKey(now, type);
    final found = periods.where((p) => p.key == key).toList();
    if (found.isNotEmpty) return found.first;
    final range = periodRange(now, type);
    final p = RhythmPeriod(key: key, start: range.$1, end: range.$2, expected: expected);
    periods.add(p);
    return p;
  }

  Map<String, dynamic> toJson() => {'id': id, 'type': type.name, 'expected': expected, 'status': status.name, 'periods': periods.map((p) => p.toJson()).toList()};
}

class WorldObject {
  WorldObject({required this.id, required this.name, required this.kind, required this.rarity, required this.assetId, this.growth = 0});
  final String id; final String name; final WorldKind kind; final Rarity rarity; final String assetId; double growth;
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'kind': kind.name, 'rarity': rarity.name, 'assetId': assetId, 'growth': growth};
  factory WorldObject.fromJson(Map<String, dynamic> j) => WorldObject(id: j['id'], name: j['name'], kind: WorldKind.values.byName(j['kind']), rarity: Rarity.values.byName(j['rarity']), assetId: j['assetId'], growth: (j['growth'] ?? 0).toDouble());
}

class Achievement {
  Achievement({required this.id, required this.title, required this.description, required this.target, this.progress = 0, this.unlocked = false});
  final String id; final String title; final String description; final int target; int progress; bool unlocked;
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'description': description, 'target': target, 'progress': progress, 'unlocked': unlocked};
  factory Achievement.fromJson(Map<String, dynamic> j) => Achievement(id: j['id'], title: j['title'], description: j['description'], target: j['target'] ?? 1, progress: j['progress'] ?? 0, unlocked: j['unlocked'] ?? false);
}

String periodKey(DateTime date, RhythmType type) {
  final d = DateTime(date.year, date.month, date.day);
  if (type == RhythmType.daily) return '${d.year}-${d.month}-${d.day}';
  if (type == RhythmType.monthly) return '${d.year}-${d.month}';
  if (type == RhythmType.weekly) {
    final monday = d.subtract(Duration(days: d.weekday - DateTime.monday));
    return '${monday.year}-${monday.month}-${monday.day}';
  }
  return '${d.year}-${d.month}-${d.day}';
}

(DateTime, DateTime) periodRange(DateTime date, RhythmType type) {
  final d = DateTime(date.year, date.month, date.day);
  if (type == RhythmType.daily) return (d, d.add(const Duration(days: 1)));
  if (type == RhythmType.weekly) {
    final start = d.subtract(Duration(days: d.weekday - DateTime.monday));
    return (start, start.add(const Duration(days: 7)));
  }
  if (type == RhythmType.monthly) {
    final start = DateTime(d.year, d.month, 1);
    return (start, DateTime(d.year, d.month + 1, 1));
  }
  return (d, d.add(const Duration(days: 1)));
}

