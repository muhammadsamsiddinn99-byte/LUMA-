enum ReminderKind { notification, persistent, alarm }

class LumaReminder {
  LumaReminder({
    required this.id,
    required this.title,
    required this.scheduledAt,
    this.kind = ReminderKind.notification,
    this.enabled = true,
    this.taskId,
    this.goalId,
  });

  final String id;
  String title;
  DateTime scheduledAt;
  ReminderKind kind;
  bool enabled;
  String? taskId;
  String? goalId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'scheduledAt': scheduledAt.toIso8601String(),
        'kind': kind.name,
        'enabled': enabled,
        'taskId': taskId,
        'goalId': goalId,
      };

  factory LumaReminder.fromJson(Map<String, dynamic> json) => LumaReminder(
        id: json['id'],
        title: json['title'] ?? '',
        scheduledAt: DateTime.parse(json['scheduledAt']),
        kind: ReminderKind.values.byName(json['kind'] ?? 'notification'),
        enabled: json['enabled'] ?? true,
        taskId: json['taskId'],
        goalId: json['goalId'],
      );
}


/// Platform-neutral reminder contract. Android/iOS implementations belong
/// outside the domain layer.
abstract interface class NotificationScheduler {
  Future<void> schedule(LumaReminder reminder);
  Future<void> cancel(String reminderId);
}
