import 'models.dart';

/// Extensible metadata for world/reward assets. Visual assets remain separate
/// from the rules so seasonal and atmospheric changes can reuse the same base asset.
class AssetMetadata {
  const AssetMetadata({
    required this.assetId,
    this.tags = const [],
    this.seasonalVariants = const {},
    this.atmosphereVariants = const {},
    this.story = '',
    this.meaning = '',
    this.animationProfile = 'default',
  });

  final String assetId;
  final List<String> tags;
  final Map<String, String> seasonalVariants;
  final Map<String, String> atmosphereVariants;
  final String story;
  final String meaning;
  final String animationProfile;

  Map<String, dynamic> toJson() => {
        'assetId': assetId,
        'tags': tags,
        'seasonalVariants': seasonalVariants,
        'atmosphereVariants': atmosphereVariants,
        'story': story,
        'meaning': meaning,
        'animationProfile': animationProfile,
      };

  factory AssetMetadata.fromJson(Map<String, dynamic> json) => AssetMetadata(
        assetId: json['assetId'] ?? '',
        tags: List<String>.from(json['tags'] ?? const []),
        seasonalVariants:
            Map<String, String>.from(json['seasonalVariants'] ?? const {}),
        atmosphereVariants:
            Map<String, String>.from(json['atmosphereVariants'] ?? const {}),
        story: json['story'] ?? '',
        meaning: json['meaning'] ?? '',
        animationProfile: json['animationProfile'] ?? 'default',
      );

  WorldKind get kindHint => WorldKind.values.firstWhere(
        (kind) => tags.contains(kind.name),
        orElse: () => WorldKind.plant,
      );
}
