import 'package:flutter_test/flutter_test.dart';
import '../lib/domain/models.dart';
import '../lib/domain/progress_engine.dart';

void main() {
  group('Luma rhythm invariants', () {
    test('same task cannot be completed twice', () {
      final rhythm = Rhythm(id: 'r', type: RhythmType.daily, expected: 2);
      final task = LumaTask(id: 't', title: 'Test', date: DateTime(2026, 12, 2), periodKey: '2026-12-2');
      final engine = const ProgressEngine();
      final first = engine.completeTask(rhythm: rhythm, task: task, now: DateTime(2026, 12, 2, 10));
      final second = engine.completeTask(rhythm: rhythm, task: task, now: DateTime(2026, 12, 2, 11));
      expect(first.changed, isTrue);
      expect(second.changed, isFalse);
      expect(rhythm.current(DateTime(2026, 12, 2, 11)).completed, 1);
    });

    test('future task cannot be completed', () {
      final rhythm = Rhythm(id: 'r', type: RhythmType.daily, expected: 1);
      final task = LumaTask(id: 't', title: 'Future', date: DateTime(2026, 12, 3), periodKey: '2026-12-2');
      final result = const ProgressEngine().completeTask(rhythm: rhythm, task: task, now: DateTime(2026, 12, 2, 10));
      expect(result.changed, isFalse);
    });
  });
}
