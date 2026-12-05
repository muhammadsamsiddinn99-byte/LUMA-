enum SoundscapeKind { none, rain, forest, cafe, fan, whiteNoise }

class SoundscapeState {
  const SoundscapeState({
    this.kind = SoundscapeKind.none,
    this.volume = 0.7,
    this.enabled = false,
  });

  final SoundscapeKind kind;
  final double volume;
  final bool enabled;

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        'volume': volume,
        'enabled': enabled,
      };

  factory SoundscapeState.fromJson(Map<String, dynamic> json) => SoundscapeState(
        kind: SoundscapeKind.values.byName(json['kind'] ?? 'none'),
        volume: (json['volume'] ?? 0.7).toDouble(),
        enabled: json['enabled'] ?? false,
      );
}


/// Audio playback contract. The domain only describes what should play;
/// the concrete player belongs in an infrastructure/platform layer.
abstract interface class SoundscapePlayer {
  Future<void> play(SoundscapeKind kind, {double volume = 0.7});
  Future<void> stop();
  Future<void> setVolume(double volume);
}
