class Match {
  final String id;
  final String homeTeam;
  final String awayTeam;
  final int homeScore;
  final int awayScore;
  final String time;
  final String competition;
  final bool isLive;
  final double homeXG;
  final double awayXG;

  Match({
    required this.id,
    required this.homeTeam,
    required this.awayTeam,
    required this.homeScore,
    required this.awayScore,
    required this.time,
    required this.competition,
    required this.isLive,
    required this.homeXG,
    required this.awayXG,
  });

  factory Match.fromJson(Map<String, dynamic> json) {
    return Match(
      id: json['id'] as String,
      homeTeam: json['homeTeam'] as String,
      awayTeam: json['awayTeam'] as String,
      homeScore: json['homeScore'] as int,
      awayScore: json['awayScore'] as int,
      time: json['time'] as String,
      competition: json['competition'] as String,
      isLive: json['isLive'] as bool,
      homeXG: (json['homeXG'] as num).toDouble(),
      awayXG: (json['awayXG'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'homeTeam': homeTeam,
      'awayTeam': awayTeam,
      'homeScore': homeScore,
      'awayScore': awayScore,
      'time': time,
      'competition': competition,
      'isLive': isLive,
      'homeXG': homeXG,
      'awayXG': awayXG,
    };
  }
}
