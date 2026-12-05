import 'models.dart';
import 'asset_metadata.dart';

class LumaAsset {
  const LumaAsset({
    required this.id,
    required this.name,
    required this.kind,
    required this.rarity,
    required this.description,
    this.metadata = const AssetMetadata(assetId: ''),
  });

  final String id;
  final String name;
  final WorldKind kind;
  final Rarity rarity;
  final String description;
  final AssetMetadata metadata;
}

/// Single source of truth for reward/world visual identities.
/// The same assetId is used by a world object and its reward/discovery card.
class LumaAssetCatalog {
  static const List<LumaAsset> all = [
    LumaAsset(
      id: 'olive_tree',
      name: 'Zeytin Ağacı',
      kind: WorldKind.tree,
      rarity: Rarity.rare,
      description: 'Sabır, köklenme ve uzun vadeli gelişimi simgeler.',
      metadata: AssetMetadata(
        assetId: 'olive_tree',
        tags: ['tree', 'long_term', 'calm'],
        seasonalVariants: {'autumn': 'olive_tree_autumn'},
        animationProfile: 'gentle_sway',
      ),
    ),
    LumaAsset(
      id: 'lavender',
      name: 'Lavanta',
      kind: WorldKind.flower,
      rarity: Rarity.unique,
      description: 'Sakinlik ve düzenli küçük adımların karşılığı.',
      metadata: AssetMetadata(
        assetId: 'lavender',
        tags: ['flower', 'calm', 'daily'],
        animationProfile: 'soft_breeze',
      ),
    ),
    LumaAsset(
      id: 'forest_mushroom',
      name: 'Orman Mantarı',
      kind: WorldKind.mushroom,
      rarity: Rarity.rare,
      description: 'Yağmurdan sonra yeniden başlayan hayatı temsil eder.',
      metadata: AssetMetadata(
        assetId: 'forest_mushroom',
        tags: ['mushroom', 'recovery', 'rain'],
        atmosphereVariants: {'rain': 'forest_mushroom_rain'},
        animationProfile: 'subtle_pop',
      ),
    ),
    LumaAsset(
      id: 'blue_butterfly',
      name: 'Mavi Kuyruklu Kelebek',
      kind: WorldKind.insect,
      rarity: Rarity.elite,
      description: 'Yeni bir keşfin ve çeşitliliğin işaretidir.',
      metadata: AssetMetadata(
        assetId: 'blue_butterfly',
        tags: ['insect', 'discovery'],
        animationProfile: 'flutter',
      ),
    ),
    LumaAsset(
      id: 'young_oak',
      name: 'Genç Meşe',
      kind: WorldKind.tree,
      rarity: Rarity.legendary,
      description: 'Uzun süreli emeğin güçlenen köklerini temsil eder.',
      metadata: AssetMetadata(
        assetId: 'young_oak',
        tags: ['tree', 'milestone'],
        animationProfile: 'gentle_sway',
      ),
    ),
  ];

  static LumaAsset? find(String id) {
    for (final asset in all) {
      if (asset.id == id) return asset;
    }
    return null;
  }
}
