import 'dart:convert';

/// User-adjustable configuration kept separate from domain rules.
/// New settings can be added without changing feature models.
class LumaSettings {
  const LumaSettings({
    this.focusDefaultTechniqueId = 'pomodoro',
    this.focusWorkMinutes = 25,
    this.focusShortBreakMinutes = 5,
    this.focusLongBreakMinutes = 15,
    this.notificationsEnabled = true,
    this.remindersEnabled = true,
    this.soundEnabled = false,
    this.soundscapeId = 'none',
    this.preferredMascotId = 'mountain_goat',
  });

  final String focusDefaultTechniqueId;
  final int focusWorkMinutes;
  final int focusShortBreakMinutes;
  final int focusLongBreakMinutes;
  final bool notificationsEnabled;
  final bool remindersEnabled;
  final bool soundEnabled;
  final String soundscapeId;
  final String preferredMascotId;

  Map<String, dynamic> toJson() => {
        'focusDefaultTechniqueId': focusDefaultTechniqueId,
        'focusWorkMinutes': focusWorkMinutes,
        'focusShortBreakMinutes': focusShortBreakMinutes,
        'focusLongBreakMinutes': focusLongBreakMinutes,
        'notificationsEnabled': notificationsEnabled,
        'remindersEnabled': remindersEnabled,
        'soundEnabled': soundEnabled,
        'soundscapeId': soundscapeId,
        'preferredMascotId': preferredMascotId,
      };

  factory LumaSettings.fromJson(Map<String, dynamic> json) => LumaSettings(
        focusDefaultTechniqueId:
            json['focusDefaultTechniqueId'] ?? 'pomodoro',
        focusWorkMinutes: json['focusWorkMinutes'] ?? 25,
        focusShortBreakMinutes: json['focusShortBreakMinutes'] ?? 5,
        focusLongBreakMinutes: json['focusLongBreakMinutes'] ?? 15,
        notificationsEnabled: json['notificationsEnabled'] ?? true,
        remindersEnabled: json['remindersEnabled'] ?? true,
        soundEnabled: json['soundEnabled'] ?? false,
        soundscapeId: json['soundscapeId'] ?? 'none',
        preferredMascotId: json['preferredMascotId'] ?? 'mountain_goat',
      );

  String encode() => jsonEncode(toJson());
}
