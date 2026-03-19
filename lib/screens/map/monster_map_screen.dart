import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../utils/app_theme.dart';

class MonsterMapScreen extends StatefulWidget {
  const MonsterMapScreen({super.key});

  @override
  State<MonsterMapScreen> createState() => _MonsterMapScreenState();
}

class _MonsterMapScreenState extends State<MonsterMapScreen> {
  final _api = ApiService();
  final _mapController = MapController();

  List<Monster> _monsters = [];
  bool _loading = true;
  String? _error;
  double? _myLat;
  double? _myLng;
  Monster? _selectedMonster;

  // Default center — Holy Angel University
  static const double _defaultLat = 15.1636563;
  static const double _defaultLng = 120.5860201;

  @override
  void initState() {
    super.initState();
    _load();
    _getMyLocation();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      _monsters = await _api.getMonsters();
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Failed to load monsters. Check VPN.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _getMyLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }
      if (permission == LocationPermission.deniedForever) return;

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      if (mounted) {
        setState(() {
          _myLat = pos.latitude;
          _myLng = pos.longitude;
        });
        // Move map to my location
        _mapController.move(LatLng(pos.latitude, pos.longitude), 15);
      }
    } catch (_) {}
  }

  void _goToMyLocation() {
    if (_myLat != null && _myLng != null) {
      _mapController.move(LatLng(_myLat!, _myLng!), 16);
    } else {
      _getMyLocation();
    }
  }

  void _goToAllMonsters() {
    if (_monsters.isEmpty) return;
    _mapController.move(
      LatLng(_defaultLat, _defaultLng),
      14,
    );
  }

  Color _typeColor(String type) {
    switch (type.toLowerCase()) {
      case 'fire': return Colors.orange;
      case 'water': return Colors.blue;
      case 'electric': return Colors.yellow.shade700;
      case 'grass': return Colors.green;
      case 'psychic': return Colors.purple;
      case 'ice': return Colors.cyan;
      case 'rock': return Colors.brown;
      case 'ghost': return Colors.deepPurple;
      case 'dragon': return Colors.indigo;
      case 'dark': return Colors.grey.shade800;
      case 'steel': return Colors.blueGrey;
      case 'fairy': return Colors.pink;
      case 'shark': return Colors.teal;
      default: return AppTheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MONSTER MAP'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.accent),
            onPressed: _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.accent))
          : _error != null
          ? Center(child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: AppTheme.danger, size: 48),
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: AppTheme.textSecondary)),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
            onPressed: _load,
          ),
        ],
      ))
          : Stack(
        children: [
          // ── Map ──────────────────────────────────────────────────
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(_defaultLat, _defaultLng),
              initialZoom: 14,
              onTap: (_, __) => setState(() => _selectedMonster = null),
            ),
            children: [
              // OpenStreetMap tiles
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.haupokemon',
              ),

              // Spawn radius circles
              CircleLayer(
                circles: _monsters.map((m) => CircleMarker(
                  point: LatLng(m.spawnLatitude, m.spawnLongitude),
                  radius: m.spawnRadiusMeters,
                  useRadiusInMeter: true,
                  color: _typeColor(m.monsterType).withOpacity(0.15),
                  borderColor: _typeColor(m.monsterType).withOpacity(0.6),
                  borderStrokeWidth: 2,
                )).toList(),
              ),

              // My location circle
              if (_myLat != null && _myLng != null)
                CircleLayer(
                  circles: [
                    CircleMarker(
                      point: LatLng(_myLat!, _myLng!),
                      radius: 20,
                      useRadiusInMeter: true,
                      color: AppTheme.info.withOpacity(0.3),
                      borderColor: AppTheme.info,
                      borderStrokeWidth: 2,
                    ),
                  ],
                ),

              // Monster markers
              MarkerLayer(
                markers: _monsters.map((m) => Marker(
                  point: LatLng(m.spawnLatitude, m.spawnLongitude),
                  width: 44,
                  height: 44,
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedMonster = m),
                    child: Container(
                      decoration: BoxDecoration(
                        color: _typeColor(m.monsterType),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: _typeColor(m.monsterType).withOpacity(0.5),
                            blurRadius: 6,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: m.pictureUrl != null && m.pictureUrl!.isNotEmpty
                          ? ClipOval(
                        child: Image.network(
                          m.pictureUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                          const Icon(Icons.pets, color: Colors.white, size: 22),
                        ),
                      )
                          : const Icon(Icons.pets, color: Colors.white, size: 22),
                    ),
                  ),
                )).toList(),
              ),

              // My location marker
              if (_myLat != null && _myLng != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: LatLng(_myLat!, _myLng!),
                      width: 32,
                      height: 32,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppTheme.info,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.5),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.info.withOpacity(0.4),
                              blurRadius: 8,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: const Icon(Icons.person, color: Colors.white, size: 18),
                      ),
                    ),
                  ],
                ),
            ],
          ),

          // ── Monster count badge ───────────────────────────────────
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.cardBg.withOpacity(0.95),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.primary.withOpacity(0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.pets, color: AppTheme.accent, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    '${_monsters.length} Monsters',
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Map controls ─────────────────────────────────────────
          Positioned(
            right: 12,
            bottom: _selectedMonster != null ? 220 : 80,
            child: Column(
              children: [
                // My location button
                FloatingActionButton.small(
                  heroTag: 'my_location',
                  backgroundColor: AppTheme.cardBg,
                  onPressed: _goToMyLocation,
                  child: const Icon(Icons.my_location, color: AppTheme.accent),
                ),
                const SizedBox(height: 8),
                // See all monsters button
                FloatingActionButton.small(
                  heroTag: 'all_monsters',
                  backgroundColor: AppTheme.cardBg,
                  onPressed: _goToAllMonsters,
                  child: const Icon(Icons.zoom_out_map, color: AppTheme.accent),
                ),
                const SizedBox(height: 8),
                // Zoom in
                FloatingActionButton.small(
                  heroTag: 'zoom_in',
                  backgroundColor: AppTheme.cardBg,
                  onPressed: () => _mapController.move(
                    _mapController.camera.center,
                    _mapController.camera.zoom + 1,
                  ),
                  child: const Icon(Icons.add, color: AppTheme.accent),
                ),
                const SizedBox(height: 8),
                // Zoom out
                FloatingActionButton.small(
                  heroTag: 'zoom_out',
                  backgroundColor: AppTheme.cardBg,
                  onPressed: () => _mapController.move(
                    _mapController.camera.center,
                    _mapController.camera.zoom - 1,
                  ),
                  child: const Icon(Icons.remove, color: AppTheme.accent),
                ),
              ],
            ),
          ),

          // ── Selected monster bottom card ──────────────────────────
          if (_selectedMonster != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _MonsterInfoCard(
                monster: _selectedMonster!,
                typeColor: _typeColor(_selectedMonster!.monsterType),
                onClose: () => setState(() => _selectedMonster = null),
                onNavigate: () {
                  _mapController.move(
                    LatLng(_selectedMonster!.spawnLatitude, _selectedMonster!.spawnLongitude),
                    17,
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

// ── Monster Info Card (shown when marker is tapped) ────────────────────────────
class _MonsterInfoCard extends StatelessWidget {
  final Monster monster;
  final Color typeColor;
  final VoidCallback onClose;
  final VoidCallback onNavigate;

  const _MonsterInfoCard({
    required this.monster,
    required this.typeColor,
    required this.onClose,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: typeColor.withOpacity(0.5), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: typeColor.withOpacity(0.2),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // Monster image or icon
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: typeColor.withOpacity(0.15),
                  shape: BoxShape.circle,
                  border: Border.all(color: typeColor, width: 2),
                ),
                child: monster.pictureUrl != null && monster.pictureUrl!.isNotEmpty
                    ? ClipOval(
                  child: Image.network(
                    monster.pictureUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        Icon(Icons.pets, color: typeColor, size: 32),
                  ),
                )
                    : Icon(Icons.pets, color: typeColor, size: 32),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(monster.monsterName, style: const TextStyle(
                      fontFamily: 'Rajdhani',
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    )),
                    // Type badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: typeColor.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: typeColor.withOpacity(0.5)),
                      ),
                      child: Text(
                        monster.monsterType,
                        style: TextStyle(
                          color: typeColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Close button
              IconButton(
                icon: const Icon(Icons.close, color: AppTheme.textSecondary),
                onPressed: onClose,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: AppTheme.surface),
          const SizedBox(height: 8),
          // Spawn details
          Row(
            children: [
              Expanded(
                child: _DetailItem(
                  icon: Icons.location_on,
                  label: 'Latitude',
                  value: monster.spawnLatitude.toStringAsFixed(6),
                  color: typeColor,
                ),
              ),
              Expanded(
                child: _DetailItem(
                  icon: Icons.location_on,
                  label: 'Longitude',
                  value: monster.spawnLongitude.toStringAsFixed(6),
                  color: typeColor,
                ),
              ),
              Expanded(
                child: _DetailItem(
                  icon: Icons.radar,
                  label: 'Radius',
                  value: '${monster.spawnRadiusMeters.toStringAsFixed(0)} m',
                  color: typeColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Navigate button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: typeColor),
              onPressed: onNavigate,
              icon: const Icon(Icons.zoom_in_map),
              label: const Text('ZOOM TO SPAWN'),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _DetailItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
        Text(value, style: const TextStyle(
          color: AppTheme.textPrimary, fontSize: 11, fontWeight: FontWeight.w600,
        )),
      ],
    );
  }
}