import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_provider.dart';
import '../../services/vpn_service.dart';
import '../../utils/app_theme.dart';
import '../auth/login_screen.dart';
import '../monsters/monster_list_screen.dart';
import '../players/player_list_screen.dart';
import '../catch/catch_monsters_screen.dart';
import '../leaderboard/leaderboard_screen.dart';
import '../ec2/ec2_management_screen.dart';
import '../map/monster_map_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  bool _vpnConnected = false;

  final List<Widget> _pages = const [
    _DashboardPage(),
    MonsterListScreen(),
    CatchMonstersScreen(),
    LeaderboardScreen(),
    MonsterMapScreen(),
    EC2ManagementScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _checkVpn();
  }

  Future<void> _checkVpn() async {
    final connected = await VpnService().isConnectedToVpn();
    if (mounted) setState(() => _vpnConnected = connected);
  }

  void _navigateTo(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('HAUPokemon'),
        leading: Container(
          padding: const EdgeInsets.all(8),
          child: const Icon(Icons.catching_pokemon, color: AppTheme.accent),
        ),
        actions: [
          // VPN Indicator
          GestureDetector(
            onTap: _checkVpn,
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _vpnConnected
                    ? AppTheme.success.withOpacity(0.2)
                    : AppTheme.warning.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: _vpnConnected ? AppTheme.success : AppTheme.warning),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _vpnConnected ? Icons.vpn_lock : Icons.vpn_lock_outlined,
                    size: 14,
                    color: _vpnConnected ? AppTheme.success : AppTheme.warning,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _vpnConnected ? 'VPN' : 'NO VPN',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _vpnConnected ? AppTheme.success : AppTheme.warning,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Player menu
          PopupMenuButton<String>(
            icon: CircleAvatar(
              backgroundColor: AppTheme.primary,
              radius: 16,
              child: Text(
                (auth.user?.playerName ?? 'P').substring(0, 1).toUpperCase(),
                style: const TextStyle(
                    color: AppTheme.accent, fontWeight: FontWeight.w700),
              ),
            ),
            color: AppTheme.cardBg,
            itemBuilder: (_) => [
              PopupMenuItem(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(auth.user?.playerName ?? '',
                        style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w600)),
                    Text('@${auth.user?.username ?? ''}',
                        style: const TextStyle(
                            color: AppTheme.textSecondary, fontSize: 12)),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                  value: 'players',
                  child: Row(children: [
                    Icon(Icons.people_outline, color: AppTheme.accent, size: 18),
                    SizedBox(width: 8),
                    Text('Manage Players',
                        style: TextStyle(color: AppTheme.textPrimary)),
                  ])),
              const PopupMenuItem(
                  value: 'logout',
                  child: Row(children: [
                    Icon(Icons.logout, color: AppTheme.danger, size: 18),
                    SizedBox(width: 8),
                    Text('Logout', style: TextStyle(color: AppTheme.danger)),
                  ])),
            ],
            onSelected: (val) async {
              if (val == 'logout') {
                await context.read<AuthProvider>().logout();
                if (mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                        (_) => false,
                  );
                }
              } else if (val == 'players') {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const PlayerListScreen()));
              }
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.pets_outlined),
            activeIcon: Icon(Icons.pets),
            label: 'Monsters',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.catching_pokemon),
            label: 'Catch',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.leaderboard_outlined),
            activeIcon: Icon(Icons.leaderboard),
            label: 'Leaders',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.map_outlined),
            activeIcon: Icon(Icons.map),
            label: 'Map',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.cloud_outlined),
            activeIcon: Icon(Icons.cloud),
            label: 'EC2',
          ),
        ],
      ),
    );
  }
}

class _DashboardPage extends StatelessWidget {
  const _DashboardPage();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    void navigateTo(int index) {
      final homeState = context.findAncestorStateOfType<_HomeScreenState>();
      homeState?._navigateTo(index);
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.primaryDark, AppTheme.primary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.accent.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.catching_pokemon, size: 48, color: AppTheme.accent),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome, ${auth.user?.playerName ?? 'Trainer'}!',
                        style: const TextStyle(
                          fontFamily: 'Rajdhani',
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.accent,
                        ),
                      ),
                      const Text(
                        'Start catching monsters!',
                        style: TextStyle(
                            color: AppTheme.textSecondary, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Quick Actions',
            style: TextStyle(
              fontFamily: 'Rajdhani',
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.3,
            children: [
              _QuickActionCard(
                icon: Icons.add_circle_outline,
                label: 'Add Monster',
                color: AppTheme.primary,
                onTap: () => navigateTo(1),
              ),
              _QuickActionCard(
                icon: Icons.catching_pokemon,
                label: 'Catch Monsters',
                color: AppTheme.info,
                onTap: () => navigateTo(2),
              ),
              _QuickActionCard(
                icon: Icons.leaderboard,
                label: 'Leaderboard',
                color: AppTheme.warning,
                onTap: () => navigateTo(3),
              ),
              _QuickActionCard(
                icon: Icons.map,
                label: 'Monster Map',
                color: AppTheme.success,
                onTap: () => navigateTo(4),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // Cloud Info Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Cloud Infrastructure',
                    style: TextStyle(
                      fontFamily: 'Rajdhani',
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.accent,
                    ),
                  ),
                  const Divider(color: AppTheme.primary),
                  _InfoRow(Icons.storage, 'Database', 'us-east-1 (N. Virginia)'),
                  _InfoRow(Icons.web, 'Web Server', 'eu-west-3 (Paris)'),
                  _InfoRow(Icons.vpn_lock, 'VPN', 'Tailscale (required)'),
                  _InfoRow(Icons.link, 'Peering', 'VPC us-east-1 ↔ eu-west-3'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 36, color: color),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontFamily: 'Rajdhani',
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.accent),
          const SizedBox(width: 10),
          Text(
            '$label: ',
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}