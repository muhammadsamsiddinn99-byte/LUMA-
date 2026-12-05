import 'models.dart';

class RewardChest {
  RewardChest({required this.id, required this.title, required this.description, required this.kind, this.assetId, this.claimed = false});
  final String id;
  final String title;
  final String description;
  final String kind;
  final String assetId;
  bool claimed;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'kind': kind,
        'assetId': assetId,
        'claimed': claimed,
      };

  factory RewardChest.fromJson(Map<String, dynamic> j) => RewardChest(
        id: j['id'],
        title: j['title'],
        description: j['description'],
        kind: j['kind'] ?? 'daily',
        assetId: j['assetId'] ?? 'olive_tree',
        claimed: j['claimed'] ?? false,
      );
}

/// Evaluates meaningful reward opportunities without turning every task into a reward.
class RewardEngine {
  const RewardEngine();

  List<RewardChest> evaluate({
    required Rhythm rhythm,
    required List<Achievement> achievements,
    required int recoveryCount,
    required int chestsClaimed,
    required List<RewardChest> existing,
  }) {
    final result = [...existing];
    final current = rhythm.periods.where((p) => p.finalized && !p.missed).toList();

    if (current.isNotEmpty && _weeklyCompleted(current)) {
      _ensure(result, RewardChest(
        id: 'weekly-${current.last.key}',
        title: 'Haftalık Sandık',
        description: 'Bu ritmi tamamladın. Ormanına küçük bir keşif eklenebilir.',
        kind: 'weekly', assetId: 'young_oak',
      ));
    }

    final meaningfulDays = current.fold<int>(0, (sum, p) => sum + p.completed);
    if (meaningfulDays > 0) {
      final todayKey = periodKey(DateTime.now(), RhythmType.daily);
      _ensure(result, RewardChest(
        id: 'daily-$todayKey',
        title: 'Günlük Küçük Sandık',
        description: 'Bugün anlamlı bir adım attın. Küçük bir ödül zamanı.',
        kind: 'daily', assetId: 'lavender',
      ));
    }

    if (recoveryCount >= 1) {
      _ensure(result, RewardChest(
        id: 'recovery-1',
        title: 'Geri Dönüş Sandığı',
        description: 'Aksaklıktan sonra yeniden başladığın için.',
        kind: 'recovery', assetId: 'forest_mushroom',
      ));
    }

    final unlocked = achievements.where((a) => a.unlocked).length;
    if (unlocked >= 3) {
      _ensure(result, RewardChest(
        id: 'milestone-3-achievements',
        title: 'Keşif Sandığı',
        description: 'Üç önemli keşfi tamamladın.',
        kind: 'milestone', assetId: 'blue_butterfly',
      ));
    }

    return result;
  }

  bool _weeklyCompleted(List<RhythmPeriod> periods) => periods.any((p) => p.completed >= p.expected);

  void _ensure(List<RewardChest> list, RewardChest chest) {
    if (!list.any((x) => x.id == chest.id)) list.add(chest);
  }
}
