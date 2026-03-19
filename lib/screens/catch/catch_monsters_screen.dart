import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:torch_light/torch_light.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../services/auth_provider.dart';
import '../../utils/app_theme.dart';

class CatchMonstersScreen extends StatefulWidget {
  const CatchMonstersScreen({super.key});

  @override
  State<CatchMonstersScreen> createState() => _CatchMonstersScreenState();
}

class _CatchMonstersScreenState extends State<CatchMonstersScreen> with SingleTickerProviderStateMixin {
  final _api = ApiService();
  final _audioPlayer = AudioPlayer();

  double? _lat;
  double? _lng;
  bool _detecting = false;
  bool _catching = false;
  List<NearbyMonster> _detected = [];
  String? _statusMsg;
  String? _error;

  late AnimationController _pulseCtrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 1))
      ..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.9, end: 1.1).animate(
        CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
    _getLocation();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _getLocation() async {
    setState(() {
      _statusMsg = 'Getting GPS location...';
      _error = null;
    });

    try {
      // Check if location service is enabled
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() => _error = 'Location services are disabled. Please enable GPS.');
        return;
      }

      // Check permission
      LocationPermission permission = await Geolocator.checkPermission();

      // If denied, request it
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() => _error = 'Location permission denied.');
          return;
        }
      }

      // If permanently denied, tell user to go to settings
      if (permission == LocationPermission.deniedForever) {
        setState(() => _error = 'Location permission permanently denied. Please enable it in Settings → Apps → HAUPokemon → Permissions → Location.');
        return;
      }

      // Permission granted, get position
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );

      setState(() {
        _lat = pos.latitude;
        _lng = pos.longitude;
        _statusMsg = null;
      });

    } on LocationServiceDisabledException {
      setState(() => _error = 'GPS is turned off. Please enable location.');
    } on PermissionDeniedException {
      setState(() => _error = 'Location permission denied.');
    } catch (e) {
      setState(() => _error = 'Could not get GPS location. Try again.');
    }
  }

  Future<void> _detectMonsters() async {
    if (_lat == null || _lng == null) {
      await _getLocation();
      return;
    }
    setState(() {
      _detecting = true;
      _detected = [];
      _error = null;
      _statusMsg = 'Scanning...';
    });
    try {
      final nearby = await _api.detectNearbyMonsters(_lat!, _lng!);
      setState(() {
        _detected = nearby;
        _statusMsg = nearby.isEmpty ? 'No monsters nearby.' : '${nearby.length} monster(s) detected!';
      });
      if (nearby.isNotEmpty) {
        await _triggerAlarm();
      }
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Detection failed. Check VPN connection.');
    } finally {
      if (mounted) setState(() => _detecting = false);
    }
  }

  Future<void> _triggerAlarm() async {
    // Play alarm sound
    try {
      await _audioPlayer.play(AssetSource('sounds/alarm.mp3'));
    } catch (_) {}

    // Flash torch for 5 seconds
    try {
      for (int i = 0; i < 10; i++) {
        await TorchLight.enableTorch();
        await Future.delayed(const Duration(milliseconds: 250));
        await TorchLight.disableTorch();
        await Future.delayed(const Duration(milliseconds: 250));
      }
    } catch (_) {}
  }

  Future<void> _catchMonster(NearbyMonster nearby) async {
    if (_catching) return;
    final auth = context.read<AuthProvider>();
    setState(() => _catching = true);

    try {
      final locations = await _api.getLocations();
      final locationId = locations.isNotEmpty ? locations.first.locationId! : 1;

      final catch_ = MonsterCatch(
        playerId: auth.user!.playerId,
        monsterId: nearby.monsterId,
        locationId: locationId,
        latitude: _lat!,
        longitude: _lng!,
      );
      await _api.catchMonster(catch_);

      if (mounted) {
        setState(() => _detected.remove(nearby));
        _showCatchSuccess(nearby);
      }
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppTheme.danger));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Catch failed.'), backgroundColor: AppTheme.danger));
    } finally {
      if (mounted) setState(() => _catching = false);
    }
  }

  void _showCatchSuccess(NearbyMonster m) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppTheme.accent),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.catching_pokemon, size: 72, color: AppTheme.accent),
            const SizedBox(height: 16),
            Text('${m.monsterName} caught!', style: const TextStyle(
              fontFamily: 'Rajdhani', fontSize: 24, fontWeight: FontWeight.w700, color: AppTheme.accent,
            )),
            Text('Type: ${m.monsterType}', style: const TextStyle(color: AppTheme.textSecondary)),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('AWESOME!'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CATCH MONSTERS'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location, color: AppTheme.accent),
            onPressed: _getLocation,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // GPS Coordinates Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Your Location', style: TextStyle(
                      fontFamily: 'Rajdhani', fontSize: 18, fontWeight: FontWeight.w600, color: AppTheme.accent,
                    )),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.gps_fixed, size: 16, color: AppTheme.accent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _lat != null ? 'Latitude: ${_lat!.toStringAsFixed(7)}' : 'Acquiring GPS...',
                            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.gps_fixed, size: 16, color: AppTheme.accent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _lng != null ? 'Longitude: ${_lng!.toStringAsFixed(7)}' : '',
                            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                    // Show refresh button if error
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.warning),
                        onPressed: _getLocation,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry Location'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            // Detect button with pulse animation
            AnimatedBuilder(
              animation: _pulse,
              builder: (_, child) => Transform.scale(
                scale: _detecting ? _pulse.value : 1.0,
                child: child,
              ),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.info,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                ),
                onPressed: _detecting ? null : _detectMonsters,
                icon: _detecting
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.radar, size: 28),
                label: Text(
                  _detecting ? 'SCANNING...' : 'DETECT MONSTERS',
                  style: const TextStyle(fontSize: 18),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Status message
            if (_statusMsg != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _detected.isNotEmpty ? AppTheme.success.withOpacity(0.15) : AppTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _detected.isNotEmpty ? AppTheme.success : AppTheme.primary.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _detected.isNotEmpty ? Icons.catching_pokemon : Icons.info_outline,
                      color: _detected.isNotEmpty ? AppTheme.success : AppTheme.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _statusMsg!,
                        style: TextStyle(
                          color: _detected.isNotEmpty ? AppTheme.success : AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            // Error message
            if (_error != null)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.danger.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.danger.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: AppTheme.danger, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _error!,
                        style: const TextStyle(color: AppTheme.danger),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 20),
            // Detected monsters
            if (_detected.isNotEmpty) ...[
              const Text('Monsters Detected Nearby!', style: TextStyle(
                fontFamily: 'Rajdhani', fontSize: 20, fontWeight: FontWeight.w600, color: AppTheme.success,
              )),
              const SizedBox(height: 12),
              ..._detected.map((m) => _NearbyMonsterCard(
                monster: m,
                onCatch: _catching ? null : () => _catchMonster(m),
              )),
            ],
          ],
        ),
      ),
    );
  }
}

class _NearbyMonsterCard extends StatelessWidget {
  final NearbyMonster monster;
  final VoidCallback? onCatch;

  const _NearbyMonsterCard({required this.monster, this.onCatch});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppTheme.success, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 60, height: 60,
              decoration: BoxDecoration(
                color: AppTheme.success.withOpacity(0.15),
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.success),
              ),
              child: monster.pictureUrl != null
                  ? ClipOval(
                child: Image.network(
                  monster.pictureUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(Icons.pets, color: AppTheme.success, size: 30),
                ),
              )
                  : const Icon(Icons.pets, color: AppTheme.success, size: 30),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(monster.monsterName, style: const TextStyle(
                    fontFamily: 'Rajdhani', fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.textPrimary,
                  )),
                  Text('Type: ${monster.monsterType}', style: const TextStyle(color: AppTheme.accent, fontSize: 13)),
                  Text(
                    '${monster.distanceMeters.toStringAsFixed(2)} m away',
                    style: const TextStyle(color: AppTheme.success, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.success),
              onPressed: onCatch,
              child: const Text('CATCH!'),
            ),
          ],
        ),
      ),
    );
  }
}