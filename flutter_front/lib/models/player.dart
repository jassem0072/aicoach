class Player {
  final String id;
  final String name;
  final String position;
  final String team;
  final double performanceIndex;
  final int goals;
  final int assists;
  final double passAccuracy;
  final double distance;
  final double topSpeed;

  Player({
    required this.id,
    required this.name,
    required this.position,
    required this.team,
    required this.performanceIndex,
    required this.goals,
    required this.assists,
    required this.passAccuracy,
    required this.distance,
    required this.topSpeed,
  });

  factory Player.fromJson(Map<String, dynamic> json) {
    return Player(
      id: json['id'] as String,
      name: json['name'] as String,
      position: json['position'] as String,
      team: json['team'] as String,
      performanceIndex: (json['performanceIndex'] as num).toDouble(),
      goals: json['goals'] as int,
      assists: json['assists'] as int,
      passAccuracy: (json['passAccuracy'] as num).toDouble(),
      distance: (json['distance'] as num).toDouble(),
      topSpeed: (json['topSpeed'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'position': position,
      'team': team,
      'performanceIndex': performanceIndex,
      'goals': goals,
      'assists': assists,
      'passAccuracy': passAccuracy,
      'distance': distance,
      'topSpeed': topSpeed,
    };
  }
}
