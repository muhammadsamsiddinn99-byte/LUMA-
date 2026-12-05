enum LumaSeason { spring, summer, autumn, winter }
enum LumaDayPhase { morning, day, evening, night }

class WorldEnvironmentState {
  const WorldEnvironmentState({
    required this.season,
    required this.dayPhase,
    this.atmosphere = 'clear',
  });

  final LumaSeason season;
  final LumaDayPhase dayPhase;
  final String atmosphere;

  factory WorldEnvironmentState.fromDateTime(
    DateTime now, {
    String atmosphere = 'clear',
  }) {
    final season = switch (now.month) {
      3 || 4 || 5 => LumaSeason.spring,
      6 || 7 || 8 => LumaSeason.summer,
      9 || 10 || 11 => LumaSeason.autumn,
      _ => LumaSeason.winter,
    };
    final phase = switch (now.hour) {
      >= 5 && < 10 => LumaDayPhase.morning,
      >= 10 && < 17 => LumaDayPhase.day,
      >= 17 && < 21 => LumaDayPhase.evening,
      _ => LumaDayPhase.night,
    };
    return WorldEnvironmentState(
      season: season,
      dayPhase: phase,
      atmosphere: atmosphere,
    );
  }

  Map<String, dynamic> toJson() => {
        'season': season.name,
        'dayPhase': dayPhase.name,
        'atmosphere': atmosphere,
      };

  factory WorldEnvironmentState.fromJson(Map<String, dynamic> json) =>
      WorldEnvironmentState(
        season: LumaSeason.values.byName(json['season'] ?? 'spring'),
        dayPhase: LumaDayPhase.values.byName(
          json['dayPhase'] ?? 'day',
        ),
        atmosphere: json['atmosphere'] ?? 'clear',
      );
}
