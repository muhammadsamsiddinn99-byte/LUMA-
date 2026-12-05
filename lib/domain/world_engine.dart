import 'models.dart';

/// Owns the rules for translating meaningful progress into world growth.
/// Rendering and persistence stay outside this class.
class WorldEngine {
  const WorldEngine();

  void onTaskCompleted(List<WorldObject> world) {
    if (world.isEmpty) return;
    world.first.growth = (world.first.growth + .035).clamp(0, 1);
  }

  void onRhythmCompleted(List<WorldObject> world) {
    if (world.isEmpty) return;
    world.first.growth = (world.first.growth + .08).clamp(0, 1);
  }
}
