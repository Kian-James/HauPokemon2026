import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../utils/app_theme.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  final _api = ApiService();
  List<LeaderboardEntry> _entries = [];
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
      _entries = await _api.getLeaderboard();
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Failed to load leaderboard.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Color _rankColor(int rank) {
    switch (rank) {
      case 1: return const Color(0xFFFFD700);
      case 2: return const Color(0xFFC0C0C0);
      case 3: return const Color(0xFFCD7F32);
      default: return AppTheme.textSecondary;
    }
  }

  IconData _rankIcon(int rank) {
    switch (rank) {
      case 1: return Icons.emoji_events;
      case 2: return Icons.emoji_events;
      case 3: return Icons.emoji_events;
      default: return Icons.person;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('TOP 10 HUNTERS'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: AppTheme.accent), onPressed: _load),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.accent))
          : _error != null
          ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.error_outline, color: AppTheme.danger, size: 48),
        const SizedBox(height: 12),
        Text(_error!, style: const TextStyle(color: AppTheme.textSecondary)),
        const SizedBox(height: 20),
        ElevatedButton(onPressed: _load, child: const Text('Retry')),
      ]))
          : RefreshIndicator(
        onRefresh: _load,
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.primaryDark, AppTheme.surface],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.leaderboard, color: AppTheme.accent, size: 32),
                  const SizedBox(width: 12),
                  const Text('Monster Hunter Leaderboard', style: TextStyle(
                    fontFamily: 'Rajdhani', fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.accent,
                  )),
                ],
              ),
            ),
            // Top 3 Podium
            if (_entries.length >= 3)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _PodiumEntry(_entries[1], height: 80),
                    const SizedBox(width: 8),
                    _PodiumEntry(_entries[0], height: 110),
                    const SizedBox(width: 8),
                    _PodiumEntry(_entries[2], height: 60),
                  ],
                ),
              ),
            // Full list
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _entries.length,
                itemBuilder: (_, i) {
                  final e = _entries[i];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: e.rank <= 3
                          ? _rankColor(e.rank).withOpacity(0.08)
                          : AppTheme.cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: e.rank <= 3
                            ? _rankColor(e.rank).withOpacity(0.4)
                            : AppTheme.primary.withOpacity(0.2),
                      ),
                    ),
                    child: ListTile(
                      leading: Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          color: _rankColor(e.rank).withOpacity(0.15),
                          shape: BoxShape.circle,
                          border: Border.all(color: _rankColor(e.rank)),
                        ),
                        child: e.rank <= 3
                            ? Icon(_rankIcon(e.rank), color: _rankColor(e.rank), size: 24)
                            : Center(child: Text(
                          '${e.rank}',
                          style: TextStyle(color: _rankColor(e.rank), fontWeight: FontWeight.w700, fontSize: 16),
                        )),
                      ),
                      title: Text(e.playerName, style: TextStyle(
                        fontFamily: 'Rajdhani',
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: e.rank <= 3 ? _rankColor(e.rank) : AppTheme.textPrimary,
                      )),
                      subtitle: Text('@${e.username}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${e.monstersCaught}',
                            style: TextStyle(
                              fontFamily: 'Rajdhani',
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: _rankColor(e.rank),
                            ),
                          ),
                          const Text('caught', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PodiumEntry extends StatelessWidget {
  final LeaderboardEntry entry;
  final double height;

  const _PodiumEntry(this.entry, {required this.height});

  Color get _color {
    switch (entry.rank) {
      case 1: return const Color(0xFFFFD700);
      case 2: return const Color(0xFFC0C0C0);
      case 3: return const Color(0xFFCD7F32);
      default: return AppTheme.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          CircleAvatar(
            backgroundColor: _color.withOpacity(0.2),
            radius: 24,
            child: Text(
              entry.playerName.substring(0, 1).toUpperCase(),
              style: TextStyle(color: _color, fontWeight: FontWeight.w700, fontSize: 20),
            ),
          ),
          const SizedBox(height: 4),
          Text(entry.playerName, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12),
              maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
          Text('${entry.monstersCaught}', style: TextStyle(
            fontFamily: 'Rajdhani', fontSize: 18, fontWeight: FontWeight.w700, color: _color,
          )),
          Container(
            height: height,
            decoration: BoxDecoration(
              color: _color.withOpacity(0.15),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(6),
                topRight: Radius.circular(6),
              ),
              border: Border.all(color: _color.withOpacity(0.4)),
            ),
            child: Center(child: Icon(Icons.emoji_events, color: _color, size: 28)),
          ),
        ],
      ),
    );
  }
}