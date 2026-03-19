import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../utils/app_theme.dart';

class PlayerListScreen extends StatefulWidget {
  const PlayerListScreen({super.key});

  @override
  State<PlayerListScreen> createState() => _PlayerListScreenState();
}

class _PlayerListScreenState extends State<PlayerListScreen> {
  final _api = ApiService();
  List<Player> _players = [];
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
      _players = await _api.getPlayers();
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Failed to load players.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _delete(Player p) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.cardBg,
        title: const Text('Delete Player', style: TextStyle(color: AppTheme.textPrimary)),
        content: Text('Delete ${p.playerName}?', style: const TextStyle(color: AppTheme.textSecondary)),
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
      await _api.deletePlayer(p.playerId!);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PLAYERS'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: AppTheme.accent), onPressed: _load),
          IconButton(
            icon: const Icon(Icons.person_add, color: AppTheme.accent),
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddEditPlayerScreen()));
              _load();
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.accent))
          : _error != null
          ? _Err(_error!, _load)
          : _players.isEmpty
          ? const Center(child: Text('No players yet.', style: TextStyle(color: AppTheme.textSecondary)))
          : RefreshIndicator(
        onRefresh: _load,
        child: ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: _players.length,
          itemBuilder: (_, i) {
            final p = _players[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppTheme.primary,
                  child: Text(
                    p.playerName.substring(0, 1).toUpperCase(),
                    style: const TextStyle(color: AppTheme.accent, fontWeight: FontWeight.w700),
                  ),
                ),
                title: Text(p.playerName, style: const TextStyle(
                  fontFamily: 'Rajdhani', fontSize: 18, fontWeight: FontWeight.w600, color: AppTheme.textPrimary,
                )),
                subtitle: Text('@${p.username}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, color: AppTheme.info),
                      onPressed: () async {
                        await Navigator.push(context,
                            MaterialPageRoute(builder: (_) => AddEditPlayerScreen(player: p)));
                        _load();
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: AppTheme.danger),
                      onPressed: () => _delete(p),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class AddEditPlayerScreen extends StatefulWidget {
  final Player? player;
  const AddEditPlayerScreen({super.key, this.player});

  @override
  State<AddEditPlayerScreen> createState() => _AddEditPlayerScreenState();
}

class _AddEditPlayerScreenState extends State<AddEditPlayerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _api = ApiService();
  late TextEditingController _nameCtrl;
  late TextEditingController _userCtrl;
  final _passCtrl = TextEditingController();
  bool _saving = false;
  bool _obscure = true;

  bool get _editing => widget.player != null;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.player?.playerName ?? '');
    _userCtrl = TextEditingController(text: widget.player?.username ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final player = Player(
        playerId: widget.player?.playerId,
        playerName: _nameCtrl.text.trim(),
        username: _userCtrl.text.trim(),
        password: _passCtrl.text.isEmpty ? null : _passCtrl.text,
      );
      if (_editing) {
        await _api.updatePlayer(player);
      } else {
        await _api.createPlayer(player);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Player saved!'), backgroundColor: AppTheme.success));
        Navigator.pop(context);
      }
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppTheme.danger));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Save failed.'), backgroundColor: AppTheme.danger));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'EDIT PLAYER' : 'ADD PLAYER')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameCtrl,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Player Name',
                  prefixIcon: Icon(Icons.badge_outlined, color: AppTheme.accent),
                ),
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _userCtrl,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Username',
                  prefixIcon: Icon(Icons.person_outline, color: AppTheme.accent),
                ),
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passCtrl,
                obscureText: _obscure,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: InputDecoration(
                  labelText: _editing ? 'New Password (leave blank to keep)' : 'Password',
                  prefixIcon: const Icon(Icons.lock_outline, color: AppTheme.accent),
                  suffixIcon: IconButton(
                    icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility, color: AppTheme.textSecondary),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: (v) {
                  if (!_editing && (v == null || v.isEmpty)) return 'Required';
                  if (v != null && v.isNotEmpty && v.length < 6) return 'At least 6 characters';
                  return null;
                },
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.save),
                label: Text(_editing ? 'UPDATE PLAYER' : 'CREATE PLAYER'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Err extends StatelessWidget {
  final String msg;
  final VoidCallback retry;
  const _Err(this.msg, this.retry);
  @override
  Widget build(BuildContext context) {
    return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.error_outline, color: AppTheme.danger, size: 48),
      const SizedBox(height: 12),
      Text(msg, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.textSecondary)),
      const SizedBox(height: 20),
      ElevatedButton.icon(icon: const Icon(Icons.refresh), label: const Text('Retry'), onPressed: retry),
    ]));
  }
}