import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import 'api_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthUser? _user;
  bool _loading = false;
  String? _error;

  AuthUser? get user => _user;
  bool get loading => _loading;
  String? get error => _error;
  bool get isAuthenticated => _user != null;

  final _api = ApiService();

  Future<void> tryAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final playerId = prefs.getInt('player_id');
    final playerName = prefs.getString('player_name') ?? '';
    final username = prefs.getString('username') ?? '';
    if (token != null && playerId != null) {
      _user = AuthUser(
          playerId: playerId,
          playerName: playerName,
          username: username,
          token: token);
      notifyListeners();
    }
  }

  Future<bool> login(String username, String password) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _user = await _api.login(username, password);
      await _persist();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      return false;
    } catch (e) {
      _error = 'Connection failed. Check VPN.';
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> register(String playerName, String username, String password) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      // Just call register — don't save token or set user
      // We want them to LOGIN after registering
      await _api.register(playerName, username, password);
      return true;
    } on ApiException catch (e) {
      // Ignore 201 status being treated as error
      if (e.statusCode == 201) {
        return true;
      }
      _error = e.message;
      return false;
    } catch (e) {
      // Check if it actually worked despite the error
      // by trying to login with the credentials
      try {
        final loginResult = await _api.login(username, password);
        if (loginResult.token.isNotEmpty) {
          // Registration worked! Just return true
          return true;
        }
      } catch (_) {}
      _error = 'Connection failed. Check VPN.';
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> _persist() async {
    if (_user == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', _user!.token);
    await prefs.setInt('player_id', _user!.playerId);
    await prefs.setString('player_name', _user!.playerName);
    await prefs.setString('username', _user!.username);
  }

  Future<void> logout() async {
    _user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    notifyListeners();
  }
}