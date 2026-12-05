enum FocusStatus { active, completed, cancelled, paused }

class TimerTechnique {
  const TimerTechnique({
    required this.id,
    required this.name,
    required this.workMinutes,
    required this.shortBreakMinutes,
    required this.longBreakMinutes,
    required this.rounds,
  });

  final String id;
  final String name;
  final int workMinutes;
  final int shortBreakMinutes;
  final int longBreakMinutes;
  final int rounds;

  static const pomodoro = TimerTechnique(
    id: 'pomodoro',
    name: 'Pomodoro',
    workMinutes: 25,
    shortBreakMinutes: 5,
    longBreakMinutes: 15,
    rounds: 4,
  );

  static const quickStart = TimerTechnique(
    id: 'quick_start',
    name: 'Quick Start',
    workMinutes: 5,
    shortBreakMinutes: 0,
    longBreakMinutes: 0,
    rounds: 1,
  );

  static const flowtime = TimerTechnique(
    id: 'flowtime',
    name: 'Flowtime',
    workMinutes: 25,
    shortBreakMinutes: 5,
    longBreakMinutes: 0,
    rounds: 1,
  );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'workMinutes': workMinutes,
        'shortBreakMinutes': shortBreakMinutes,
        'longBreakMinutes': longBreakMinutes,
        'rounds': rounds,
      };

  factory TimerTechnique.fromJson(Map<String, dynamic> json) => TimerTechnique(
        id: json['id'] ?? 'pomodoro',
        name: json['name'] ?? 'Pomodoro',
        workMinutes: json['workMinutes'] ?? 25,
        shortBreakMinutes: json['shortBreakMinutes'] ?? 5,
        longBreakMinutes: json['longBreakMinutes'] ?? 15,
        rounds: json['rounds'] ?? 4,
      );
}

/// Execution contract. A real countdown implementation can live in a
/// platform/service layer without changing FocusSession or techniques.
abstract interface class TimerEngine {
  Future<void> start(FocusTimerConfig config);
  Future<void> pause();
  Future<void> resume();
  Future<void> stop();
}

class FocusSession {
  FocusSession({
    required this.id,
    required this.techniqueId,
    required this.startedAt,
    this.taskId,
    this.goalId,
    this.plannedMinutes = 25,
    this.completedMinutes = 0,
    this.round = 1,
    this.status = FocusStatus.active,
  });

  final String id;
  final String techniqueId;
  final DateTime startedAt;
  final String? taskId;
  final String? goalId;
  final int plannedMinutes;
  int completedMinutes;
  int round;
  FocusStatus status;
  DateTime? endedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'techniqueId': techniqueId,
        'startedAt': startedAt.toIso8601String(),
        'taskId': taskId,
        'goalId': goalId,
        'plannedMinutes': plannedMinutes,
        'completedMinutes': completedMinutes,
        'round': round,
        'status': status.name,
        'endedAt': endedAt?.toIso8601String(),
      };

  factory FocusSession.fromJson(Map<String, dynamic> json) => FocusSession(
        id: json['id'],
        techniqueId: json['techniqueId'] ?? 'pomodoro',
        startedAt: DateTime.parse(json['startedAt']),
        taskId: json['taskId'],
        goalId: json['goalId'],
        plannedMinutes: json['plannedMinutes'] ?? 25,
        completedMinutes: json['completedMinutes'] ?? 0,
        round: json['round'] ?? 1,
        status: FocusStatus.values.byName(json['status'] ?? 'completed'),
      )..endedAt = json['endedAt'] == null
          ? null
          : DateTime.tryParse(json['endedAt']);
}

class FocusTimerConfig {
  const FocusTimerConfig({
    required this.technique,
    this.overrideWorkMinutes,
    this.overrideShortBreakMinutes,
    this.overrideLongBreakMinutes,
  });

  final TimerTechnique technique;
  final int? overrideWorkMinutes;
  final int? overrideShortBreakMinutes;
  final int? overrideLongBreakMinutes;

  int get workMinutes => overrideWorkMinutes ?? technique.workMinutes;
  int get shortBreakMinutes =>
      overrideShortBreakMinutes ?? technique.shortBreakMinutes;
  int get longBreakMinutes =>
      overrideLongBreakMinutes ?? technique.longBreakMinutes;
}
