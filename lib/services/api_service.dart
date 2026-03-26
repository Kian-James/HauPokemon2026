import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../utils/app_theme.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  String get _base => AppConstants.baseUrl;

  Future<Map<String, String>> get _headers async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token') ?? '';
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<T> _get<T>(String path, T Function(dynamic) parser) async {
    try {
      final res = await http
          .get(Uri.parse('$_base$path'), headers: await _headers)
          .timeout(const Duration(seconds: 15));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return parser(jsonDecode(res.body));
      }
      throw ApiException(res.statusCode, _errorMessage(res.body));
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(0, 'Connection failed: $e');
    }
  }

  Future<T> _post<T>(String path, Map<String, dynamic> body,
      T Function(dynamic) parser) async {
    try {
      final res = await http
          .post(Uri.parse('$_base$path'),
          headers: await _headers, body: jsonEncode(body))
          .timeout(const Duration(seconds: 15));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return parser(jsonDecode(res.body));
      }
      throw ApiException(res.statusCode, _errorMessage(res.body));
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(0, 'Connection failed: $e');
    }
  }

  Future<T> _put<T>(String path, Map<String, dynamic> body,
      T Function(dynamic) parser) async {
    try {
      final res = await http
          .put(Uri.parse('$_base$path'),
          headers: await _headers, body: jsonEncode(body))
          .timeout(const Duration(seconds: 15));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return parser(jsonDecode(res.body));
      }
      throw ApiException(res.statusCode, _errorMessage(res.body));
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(0, 'Connection failed: $e');
    }
  }

  Future<void> _delete(String path) async {
    try {
      final res = await http
          .delete(Uri.parse('$_base$path'), headers: await _headers)
          .timeout(const Duration(seconds: 15));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw ApiException(res.statusCode, _errorMessage(res.body));
      }
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(0, 'Connection failed: $e');
    }
  }

  String _errorMessage(String body) {
    try {
      final m = jsonDecode(body);
      return m['message'] ?? m['error'] ?? 'Server error';
    } catch (_) {
      return body.isNotEmpty ? body : 'Unknown error';
    }
  }

  // ── AUTH ────────────────────────────────────────────────────────────────────
  Future<AuthUser> login(String username, String password) =>
      _post('/auth/login', {'username': username, 'password': password},
              (d) => AuthUser.fromJson(d['data'] ?? d));

  Future<AuthUser> register(
      String playerName, String username, String password) =>
      _post(
          '/auth/register',
          {
            'player_name': playerName,
            'username': username,
            'password': password
          },
              (d) => AuthUser.fromJson(d['data'] ?? d));

  // ── PLAYERS ─────────────────────────────────────────────────────────────────
  Future<List<Player>> getPlayers() => _get('/players',
          (d) => (d['data'] as List).map((e) => Player.fromJson(e)).toList());

  Future<Player> getPlayer(int id) =>
      _get('/players/$id', (d) => Player.fromJson(d['data'] ?? d));

  Future<Player> createPlayer(Player player) =>
      _post('/players', player.toJson(), (d) => Player.fromJson(d['data'] ?? d));

  Future<Player> updatePlayer(Player player) => _put(
      '/players/${player.playerId}',
      player.toJson(),
          (d) => Player.fromJson(d['data'] ?? d));

  Future<void> deletePlayer(int id) => _delete('/players/$id');

  // ── MONSTERS ────────────────────────────────────────────────────────────────
  Future<List<Monster>> getMonsters() => _get('/monsters',
          (d) => (d['data'] as List).map((e) => Monster.fromJson(e)).toList());

  Future<Monster> getMonster(int id) =>
      _get('/monsters/$id', (d) => Monster.fromJson(d['data'] ?? d));

  Future<Monster> createMonster(Monster monster) => _post('/monsters',
      monster.toJson(), (d) => Monster.fromJson(d['data'] ?? d));

  Future<Monster> updateMonster(Monster monster) => _put(
      '/monsters/${monster.monsterId}',
      monster.toJson(),
          (d) => Monster.fromJson(d['data'] ?? d));

  Future<void> deleteMonster(int id) => _delete('/monsters/$id');

  Future<Monster> uploadMonsterImage(
      int monsterId, String base64Image, String mimeType) =>
      _post('/monsters/$monsterId/image',
          {'image': base64Image, 'mime_type': mimeType},
              (d) => Monster.fromJson(d['data'] ?? d));

  // ── LOCATIONS ───────────────────────────────────────────────────────────────
  Future<List<MonsterLocation>> getLocations() => _get('/locations',
          (d) =>
          (d['data'] as List).map((e) => MonsterLocation.fromJson(e)).toList());

  // ── CATCH MONSTERS ──────────────────────────────────────────────────────────
  Future<List<NearbyMonster>> detectNearbyMonsters(
      double lat, double lng) =>
      _post('/monsters/detect', {'latitude': lat, 'longitude': lng},
              (d) => (d['data'] as List)
              .map((e) => NearbyMonster.fromJson(e))
              .toList());

  Future<MonsterCatch> catchMonster(MonsterCatch catch_) => _post('/catches',
      catch_.toJson(), (d) => MonsterCatch.fromJson(d['data'] ?? d));

  Future<List<MonsterCatch>> getPlayerCatches(int playerId) => _get(
      '/catches/player/$playerId',
          (d) => (d['data'] as List)
          .map((e) => MonsterCatch.fromJson(e))
          .toList());

  // ── LEADERBOARD ─────────────────────────────────────────────────────────────
  Future<List<LeaderboardEntry>> getLeaderboard() => _get(
      '/leaderboard',
          (d) => (d['data'] as List)
          .asMap()
          .entries
          .map((e) => LeaderboardEntry.fromJson(e.value, e.key + 1))
          .toList());

  // ── EC2 MANAGEMENT ──────────────────────────────────────────────────────────
  Future<List<EC2Status>> getEC2Status() => _get('/ec2/status',
          (d) => (d['data'] as List).map((e) => EC2Status.fromJson(e)).toList());

  Future<EC2Status> startEC2(String instanceId) => _post('/ec2/start',
      {'instance_id': instanceId}, (d) => EC2Status.fromJson(d['data'] ?? d));

  Future<EC2Status> stopEC2(String instanceId) => _post('/ec2/stop',
      {'instance_id': instanceId}, (d) => EC2Status.fromJson(d['data'] ?? d));
}

// ─── Supporting API Models ──────────────────────────────────────────────────────
class NearbyMonster {
  final int monsterId;
  final String monsterName;
  final String monsterType;
  final String? pictureUrl;
  final double distanceMeters;
  final double spawnLatitude;
  final double spawnLongitude;

  NearbyMonster({
    required this.monsterId,
    required this.monsterName,
    required this.monsterType,
    this.pictureUrl,
    required this.distanceMeters,
    required this.spawnLatitude,
    required this.spawnLongitude,
  });

  factory NearbyMonster.fromJson(Map<String, dynamic> json) => NearbyMonster(
    monsterId: json['monster_id'] ?? 0,
    monsterName: json['monster_name'] ?? '',
    monsterType: json['monster_type'] ?? '',
    pictureUrl: json['picture_url'],
    distanceMeters:
    double.tryParse(json['distance_meters'].toString()) ?? 0.0,
    spawnLatitude:
    double.tryParse(json['spawn_latitude'].toString()) ?? 0.0,
    spawnLongitude:
    double.tryParse(json['spawn_longitude'].toString()) ?? 0.0,
  );
}

class EC2Status {
  final String instanceId;
  final String name;
  final String region;
  final String state;
  final String? publicIp;

  EC2Status({
    required this.instanceId,
    required this.name,
    required this.region,
    required this.state,
    this.publicIp,
  });

  factory EC2Status.fromJson(Map<String, dynamic> json) => EC2Status(
    instanceId: json['instance_id'] ?? '',
    name: json['name'] ?? '',
    region: json['region'] ?? '',
    state: json['state'] ?? 'unknown',
    publicIp: json['public_ip'],
  );

  bool get isRunning => state == 'running';
  bool get isStopped => state == 'stopped';
  bool get isPending => state == 'pending' || state == 'stopping';
}

class ApiException implements Exception {
  final int statusCode;
  final String message;
  ApiException(this.statusCode, this.message);

  @override
  String toString() => 'ApiException($statusCode): $message';
}