import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../utils/app_theme.dart';

// ── Monster List ────────────────────────────────────────────────────────────────
class MonsterListScreen extends StatefulWidget {
  const MonsterListScreen({super.key});

  @override
  State<MonsterListScreen> createState() => _MonsterListScreenState();
}

class _MonsterListScreenState extends State<MonsterListScreen> {
  final _api = ApiService();
  List<Monster> _monsters = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      _monsters = await _api.getMonsters();
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Failed to load monsters. Is VPN connected?';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _delete(Monster m) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.cardBg,
        title: const Text('Delete Monster', style: TextStyle(color: AppTheme.textPrimary)),
        content: Text('Are you sure you want to delete ${m.monsterName}?',
            style: const TextStyle(color: AppTheme.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _api.deleteMonster(m.monsterId!);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MONSTERS'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: AppTheme.accent), onPressed: _load),
          IconButton(
            icon: const Icon(Icons.add_circle, color: AppTheme.accent),
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddEditMonsterScreen()));
              _load();
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.accent))
          : _error != null
          ? _ErrorWidget(_error!, _load)
          : _monsters.isEmpty
          ? const Center(child: Text('No monsters registered yet.',
          style: TextStyle(color: AppTheme.textSecondary)))
          : RefreshIndicator(
        onRefresh: _load,
        child: ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: _monsters.length,
          itemBuilder: (_, i) => _MonsterCard(
            monster: _monsters[i],
            onEdit: () async {
              await Navigator.push(context,
                  MaterialPageRoute(builder: (_) => AddEditMonsterScreen(monster: _monsters[i])));
              _load();
            },
            onDelete: () => _delete(_monsters[i]),
          ),
        ),
      ),
    );
  }
}

class _MonsterCard extends StatelessWidget {
  final Monster monster;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MonsterCard({required this.monster, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: monster.pictureUrl != null && monster.pictureUrl!.isNotEmpty
              ? Image.network(monster.pictureUrl!, width: 56, height: 56, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _TypeIcon(monster.monsterType))
              : _TypeIcon(monster.monsterType),
        ),
        title: Text(monster.monsterName, style: const TextStyle(
          fontFamily: 'Rajdhani', fontSize: 18,
          fontWeight: FontWeight.w600, color: AppTheme.textPrimary,
        )),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Type: ${monster.monsterType}',
                style: const TextStyle(color: AppTheme.accent, fontSize: 13)),
            Text(
              'Lat: ${monster.spawnLatitude.toStringAsFixed(4)}  '
                  'Lng: ${monster.spawnLongitude.toStringAsFixed(4)}',
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            Text('Radius: ${monster.spawnRadiusMeters.toStringAsFixed(0)} m',
                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(icon: const Icon(Icons.edit_outlined, color: AppTheme.info), onPressed: onEdit),
            IconButton(icon: const Icon(Icons.delete_outline, color: AppTheme.danger), onPressed: onDelete),
          ],
        ),
      ),
    );
  }
}

class _TypeIcon extends StatelessWidget {
  final String type;
  const _TypeIcon(this.type);

  Color get _color {
    switch (type.toLowerCase()) {
      case 'fire': return Colors.orange;
      case 'water': return Colors.blue;
      case 'electric': return Colors.yellow;
      case 'grass': return Colors.green;
      case 'psychic': return Colors.purple;
      default: return AppTheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56, height: 56,
      color: _color.withOpacity(0.2),
      child: Icon(Icons.pets, color: _color, size: 32),
    );
  }
}

// ── Add / Edit Monster ──────────────────────────────────────────────────────────
class AddEditMonsterScreen extends StatefulWidget {
  final Monster? monster;
  const AddEditMonsterScreen({super.key, this.monster});

  @override
  State<AddEditMonsterScreen> createState() => _AddEditMonsterScreenState();
}

class _AddEditMonsterScreenState extends State<AddEditMonsterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _api = ApiService();
  final _mapController = MapController();

  late TextEditingController _nameCtrl;
  late TextEditingController _typeCtrl;
  late TextEditingController _radiusCtrl;

  double _lat = 15.1823162;
  double _lng = 120.5763874;
  bool _saving = false;
  File? _imageFile;

  bool get _editing => widget.monster != null;

  @override
  void initState() {
    super.initState();
    final m = widget.monster;
    _nameCtrl = TextEditingController(text: m?.monsterName ?? '');
    _typeCtrl = TextEditingController(text: m?.monsterType ?? '');
    _radiusCtrl = TextEditingController(
        text: (m?.spawnRadiusMeters ?? 100.0).toStringAsFixed(0));
    if (m != null) {
      _lat = m.spawnLatitude;
      _lng = m.spawnLongitude;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _typeCtrl.dispose();
    _radiusCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await ImagePicker().pickImage(
        source: source, imageQuality: 70, maxWidth: 800);
    if (picked != null) setState(() => _imageFile = File(picked.path));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final monster = Monster(
        monsterId: widget.monster?.monsterId,
        monsterName: _nameCtrl.text.trim(),
        monsterType: _typeCtrl.text.trim(),
        spawnLatitude: _lat,
        spawnLongitude: _lng,
        spawnRadiusMeters: double.tryParse(_radiusCtrl.text) ?? 100.0,
        pictureUrl: widget.monster?.pictureUrl,
      );

      Monster saved;
      if (_editing) {
        saved = await _api.updateMonster(monster);
      } else {
        saved = await _api.createMonster(monster);
      }

      // Upload image if selected
      if (_imageFile != null && saved.monsterId != null) {
        final bytes = await _imageFile!.readAsBytes();
        final b64 = base64Encode(bytes);
        await _api.uploadMonsterImage(saved.monsterId!, b64, 'image/jpeg');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Monster saved!'),
              backgroundColor: AppTheme.success),
        );
        Navigator.pop(context);
      }
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppTheme.danger));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Save failed. Check VPN.'),
              backgroundColor: AppTheme.danger));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final radius = double.tryParse(_radiusCtrl.text) ?? 100.0;

    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'EDIT MONSTER' : 'ADD MONSTER')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Monster Name
              TextFormField(
                controller: _nameCtrl,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Monster Name',
                  prefixIcon: Icon(Icons.pets, color: AppTheme.accent),
                ),
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              // Monster Type
              TextFormField(
                controller: _typeCtrl,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Monster Type',
                  prefixIcon: Icon(Icons.category_outlined, color: AppTheme.accent),
                ),
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              // Radius
              TextFormField(
                controller: _radiusCtrl,
                style: const TextStyle(color: AppTheme.textPrimary),
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Spawn Radius (meters)',
                  prefixIcon: Icon(Icons.radar, color: AppTheme.accent),
                ),
                onChanged: (_) => setState(() {}),
                validator: (v) {
                  final n = double.tryParse(v ?? '');
                  return n == null || n <= 0 ? 'Enter valid radius' : null;
                },
              ),
              const SizedBox(height: 20),
              // Map label
              const Text('Spawn Location', style: TextStyle(
                fontFamily: 'Rajdhani', fontSize: 18,
                fontWeight: FontWeight.w600, color: AppTheme.accent,
              )),
              const Text('Tap on map to set spawn point',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
              const SizedBox(height: 8),
              // OpenStreetMap
              SizedBox(
                height: 280,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: LatLng(_lat, _lng),
                      initialZoom: 16,
                      onTap: (_, point) {
                        setState(() {
                          _lat = point.latitude;
                          _lng = point.longitude;
                        });
                        _mapController.move(point, 16);
                      },
                    ),
                    children: [
                      // OpenStreetMap tile layer — free, no API key needed
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.haupokemon',
                      ),
                      // Spawn radius circle
                      CircleLayer(
                        circles: [
                          CircleMarker(
                            point: LatLng(_lat, _lng),
                            radius: radius,
                            useRadiusInMeter: true,
                            color: AppTheme.primary.withOpacity(0.2),
                            borderColor: AppTheme.primary,
                            borderStrokeWidth: 2,
                          ),
                        ],
                      ),
                      // Spawn point marker
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: LatLng(_lat, _lng),
                            width: 40,
                            height: 40,
                            child: const Icon(
                              Icons.location_on,
                              color: AppTheme.danger,
                              size: 40,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              // Coordinates display
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Latitude: ${_lat.toStringAsFixed(7)}\n'
                      'Longitude: ${_lng.toStringAsFixed(7)}\n'
                      'Radius: ${radius.toStringAsFixed(0)} meters',
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 16),
              // Photo section
              const Text('Monster Photo', style: TextStyle(
                fontFamily: 'Rajdhani', fontSize: 18,
                fontWeight: FontWeight.w600, color: AppTheme.accent,
              )),
              const SizedBox(height: 8),
              if (_imageFile != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(_imageFile!, height: 160, fit: BoxFit.cover),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppTheme.accent)),
                      icon: const Icon(Icons.camera_alt, color: AppTheme.accent),
                      label: const Text('Camera',
                          style: TextStyle(color: AppTheme.accent)),
                      onPressed: () => _pickImage(ImageSource.camera),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppTheme.accent)),
                      icon: const Icon(Icons.photo_library, color: AppTheme.accent),
                      label: const Text('Gallery',
                          style: TextStyle(color: AppTheme.accent)),
                      onPressed: () => _pickImage(ImageSource.gallery),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              // Save button
              ElevatedButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(height: 18, width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.save),
                label: Text(_editing ? 'UPDATE MONSTER' : 'SAVE MONSTER'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorWidget extends StatelessWidget {
  final String message;
  final VoidCallback retry;
  const _ErrorWidget(this.message, this.retry);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: AppTheme.danger, size: 48),
            const SizedBox(height: 12),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.textSecondary)),
            const SizedBox(height: 20),
            ElevatedButton.icon(
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
                onPressed: retry),
          ],
        ),
      ),
    );
  }
}