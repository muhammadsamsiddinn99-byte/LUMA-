import 'package:flutter_test/flutter_test.dart';
import '../lib/core/luma_config.dart';
import '../lib/core/tool_action.dart';
import '../lib/domain/focus.dart';
import '../lib/domain/notes.dart';
import '../lib/domain/learning.dart';
import '../lib/domain/notifications.dart';
import '../lib/domain/soundscape.dart';
import '../lib/domain/world_state.dart';

void main() {
  test('focus technique and session round-trip', () {
    final technique = TimerTechnique.pomodoro;
    final session = FocusSession(
      id: 'f1',
      techniqueId: technique.id,
      startedAt: DateTime(2026, 12, 3, 10),
      plannedMinutes: technique.workMinutes,
    );
    final restored = FocusSession.fromJson(session.toJson());
    expect(restored.techniqueId, 'pomodoro');
    expect(restored.plannedMinutes, 25);
  });

  test('foundation models serialize without losing core state', () {
    final settings = LumaSettings();
    expect(LumaSettings.fromJson(settings.toJson()).notificationsEnabled, isTrue);

    final note = LumaNote(
      id: 'n1',
      title: 'Quick',
      content: 'Test',
      createdAt: DateTime(2026, 12, 3),
      type: NoteType.quick,
    );
    expect(LumaNote.fromJson(note.toJson()).content, 'Test');

    final learning = LearningItem(
      id: 'l1',
      title: 'Recall',
      createdAt: DateTime(2026, 12, 3),
      method: LearningMethod.activeRecall,
    );
    expect(LearningItem.fromJson(learning.toJson()).method, LearningMethod.activeRecall);

    final reminder = LumaReminder(
      id: 'r1',
      title: 'Reminder',
      scheduledAt: DateTime(2026, 12, 3, 12),
      kind: ReminderKind.persistent,
    );
    expect(LumaReminder.fromJson(reminder.toJson()).kind, ReminderKind.persistent);

    final sound = SoundscapeState(
      kind: SoundscapeKind.rain,
      volume: 0.5,
      enabled: true,
    );
    expect(SoundscapeState.fromJson(sound.toJson()).kind, SoundscapeKind.rain);

    final world = WorldEnvironmentState.fromDateTime(DateTime(2026, 12, 3, 19));
    expect(world.season, LumaSeason.winter);
    expect(world.dayPhase, LumaDayPhase.evening);
  });

  test('AI action layer exposes tools without exposing persistence', () {
    const registry = LumaToolRegistry();
    expect(registry.available.map((x) => x.kind), contains(LumaActionKind.startFocus));
    expect(registry.available.map((x) => x.kind), contains(LumaActionKind.createNote));
  });
}
