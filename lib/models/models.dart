// ─── Player Model ──────────────────────────────────────────────────────────────
class Player {
  final int? playerId;
  final String playerName;
  final String username;
  final String? password;
  final DateTime? createdAt;
  int? monstersCaught;

  Player({
    this.playerId,
    required this.playerName,
    required this.username,
    this.password,
    this.createdAt,
    this.monstersCaught,
  });

  factory Player.fromJson(Map<String, dynamic> json) => Player(
    playerId: int.tryParse(json['player_id'].toString()),
    playerName: json['player_name'] ?? '',
    username: json['username'] ?? '',
    createdAt: json['created_at'] != null
        ? DateTime.tryParse(json['created_at'])
        : null,
    monstersCaught: json['monsters_caught'] != null
        ? int.tryParse(json['monsters_caught'].toString())
        : null,
  );

  Map<String, dynamic> toJson() => {
    if (playerId != null) 'player_id': playerId,
    'player_name': playerName,
    'username': username,
    if (password != null) 'password': password,
  };

  Player copyWith({
    int? playerId,
    String? playerName,
    String? username,
    String? password,
    int? monstersCaught,
  }) =>
      Player(
        playerId: playerId ?? this.playerId,
        playerName: playerName ?? this.playerName,
        username: username ?? this.username,
        password: password ?? this.password,
        monstersCaught: monstersCaught ?? this.monstersCaught,
      );
}

// ─── Monster Model ─────────────────────────────────────────────────────────────
class Monster {
  final int? monsterId;
  final String monsterName;
  final String monsterType;
  final double spawnLatitude;
  final double spawnLongitude;
  final double spawnRadiusMeters;
  final String? pictureUrl;

  Monster({
    this.monsterId,
    required this.monsterName,
    required this.monsterType,
    required this.spawnLatitude,
    required this.spawnLongitude,
    this.spawnRadiusMeters = 100.0,
    this.pictureUrl,
  });

  factory Monster.fromJson(Map<String, dynamic> json) => Monster(
    monsterId: int.tryParse(json['monster_id'].toString()),
    monsterName: json['monster_name'] ?? '',
    monsterType: json['monster_type'] ?? '',
    spawnLatitude:
    double.tryParse(json['spawn_latitude'].toString()) ?? 0.0,
    spawnLongitude:
    double.tryParse(json['spawn_longitude'].toString()) ?? 0.0,
    spawnRadiusMeters:
    double.tryParse(json['spawn_radius_meters'].toString()) ?? 100.0,
    pictureUrl: json['picture_url'],
  );

  Map<String, dynamic> toJson() => {
    if (monsterId != null) 'monster_id': monsterId,
    'monster_name': monsterName,
    'monster_type': monsterType,
    'spawn_latitude': spawnLatitude,
    'spawn_longitude': spawnLongitude,
    'spawn_radius_meters': spawnRadiusMeters,
    if (pictureUrl != null) 'picture_url': pictureUrl,
  };

  Monster copyWith({
    int? monsterId,
    String? monsterName,
    String? monsterType,
    double? spawnLatitude,
    double? spawnLongitude,
    double? spawnRadiusMeters,
    String? pictureUrl,
  }) =>
      Monster(
        monsterId: monsterId ?? this.monsterId,
        monsterName: monsterName ?? this.monsterName,
        monsterType: monsterType ?? this.monsterType,
        spawnLatitude: spawnLatitude ?? this.spawnLatitude,
        spawnLongitude: spawnLongitude ?? this.spawnLongitude,
        spawnRadiusMeters: spawnRadiusMeters ?? this.spawnRadiusMeters,
        pictureUrl: pictureUrl ?? this.pictureUrl,
      );
}

// ─── Location Model ────────────────────────────────────────────────────────────
class MonsterLocation {
  final int? locationId;
  final String locationName;

  MonsterLocation({this.locationId, required this.locationName});

  factory MonsterLocation.fromJson(Map<String, dynamic> json) =>
      MonsterLocation(
        locationId: int.tryParse(json['location_id'].toString()),
        locationName: json['location_name'] ?? '',
      );

  Map<String, dynamic> toJson() => {
    if (locationId != null) 'location_id': locationId,
    'location_name': locationName,
  };
}

// ─── Monster Catch Model ───────────────────────────────────────────────────────
class MonsterCatch {
  final int? catchId;
  final int playerId;
  final int monsterId;
  final int locationId;
  final double latitude;
  final double longitude;
  final DateTime? catchDatetime;
  final String? monsterName;
  final String? monsterType;
  final String? monsterPictureUrl;
  final String? locationName;

  MonsterCatch({
    this.catchId,
    required this.playerId,
    required this.monsterId,
    required this.locationId,
    required this.latitude,
    required this.longitude,
    this.catchDatetime,
    this.monsterName,
    this.monsterType,
    this.monsterPictureUrl,
    this.locationName,
  });

  factory MonsterCatch.fromJson(Map<String, dynamic> json) => MonsterCatch(
    catchId: int.tryParse(json['catch_id'].toString()),
    playerId: int.tryParse(json['player_id'].toString()) ?? 0,
    monsterId: int.tryParse(json['monster_id'].toString()) ?? 0,
    locationId: int.tryParse(json['location_id'].toString()) ?? 0,
    latitude: double.tryParse(json['latitude'].toString()) ?? 0.0,
    longitude: double.tryParse(json['longitude'].toString()) ?? 0.0,
    catchDatetime: json['catch_datetime'] != null
        ? DateTime.tryParse(json['catch_datetime'])
        : null,
    monsterName: json['monster_name'],
    monsterType: json['monster_type'],
    monsterPictureUrl: json['picture_url'],
    locationName: json['location_name'],
  );

  Map<String, dynamic> toJson() => {
    'player_id': playerId,
    'monster_id': monsterId,
    'location_id': locationId,
    'latitude': latitude,
    'longitude': longitude,
  };
}

// ─── EC2 Instance Status ───────────────────────────────────────────────────────
class EC2Instance {
  final String instanceId;
  final String name;
  final String region;
  final String state;
  final String? publicIp;

  EC2Instance({
    required this.instanceId,
    required this.name,
    required this.region,
    required this.state,
    this.publicIp,
  });

  bool get isRunning => state == 'running';
  bool get isStopped => state == 'stopped';
  bool get isPending => state == 'pending' || state == 'stopping';
}

// ─── Leaderboard Entry ─────────────────────────────────────────────────────────
class LeaderboardEntry {
  final int rank;
  final int playerId;
  final String playerName;
  final String username;
  final int monstersCaught;

  LeaderboardEntry({
    required this.rank,
    required this.playerId,
    required this.playerName,
    required this.username,
    required this.monstersCaught,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json, int rank) =>
      LeaderboardEntry(
        rank: rank,
        playerId: int.tryParse(json['player_id'].toString()) ?? 0,
        playerName: json['player_name'] ?? '',
        username: json['username'] ?? '',
        monstersCaught:
        int.tryParse(json['monsters_caught'].toString()) ?? 0,
      );
}

// ─── Auth State ─────────────────────────────────────────────────────────────────
class AuthUser {
  final int playerId;
  final String playerName;
  final String username;
  final String token;

  AuthUser({
    required this.playerId,
    required this.playerName,
    required this.username,
    required this.token,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
    playerId: int.tryParse(json['player_id'].toString()) ?? 0,
    playerName: json['player_name'] ?? '',
    username: json['username'] ?? '',
    token: json['token'] ?? '',
  );
}