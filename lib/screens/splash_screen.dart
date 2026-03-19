import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_provider.dart';
import '../services/vpn_service.dart';
import '../utils/app_theme.dart';
import 'auth/login_screen.dart';
import 'home/home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;
  String _statusText = 'Initializing...';
  bool _vpnConnected = false;
  bool _checking = false;
  bool _doneChecking = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200));
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(
            parent: _ctrl, curve: const Interval(0, 0.6, curve: Curves.easeOut)));
    _scaleAnim = Tween<double>(begin: 0.6, end: 1).animate(
        CurvedAnimation(
            parent: _ctrl,
            curve: const Interval(0, 0.6, curve: Curves.elasticOut)));
    _ctrl.forward();
    _init();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    await Future.delayed(const Duration(milliseconds: 800));
    setState(() => _statusText = 'Checking VPN connection...');

    final vpnOk = await VpnService().isConnectedToVpn();

    setState(() {
      _vpnConnected = vpnOk;
      _doneChecking = true;
    });

    if (!vpnOk) {
      // Stop here — show VPN required UI
      setState(() => _statusText = 'VPN not detected');
      return;
    }

    // VPN connected — continue to app
    setState(() => _statusText = 'VPN connected ✓');
    await Future.delayed(const Duration(milliseconds: 500));
    setState(() => _statusText = 'Loading account...');

    if (mounted) {
      final auth = context.read<AuthProvider>();
      await auth.tryAutoLogin();
      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, a, __) =>
          auth.isAuthenticated ? const HomeScreen() : const LoginScreen(),
          transitionsBuilder: (_, a, __, child) =>
              FadeTransition(opacity: a, child: child),
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );
    }
  }

  Future<void> _retry() async {
    setState(() {
      _checking = true;
      _doneChecking = false;
      _statusText = 'Checking VPN connection...';
    });

    final vpnOk = await VpnService().isConnectedToVpn();

    setState(() {
      _vpnConnected = vpnOk;
      _doneChecking = true;
      _checking = false;
    });

    if (!vpnOk) {
      setState(() => _statusText = 'VPN still not detected. Try again.');
      return;
    }

    // VPN now connected — continue
    setState(() => _statusText = 'VPN connected ✓');
    await Future.delayed(const Duration(milliseconds: 500));
    setState(() => _statusText = 'Loading account...');

    if (mounted) {
      final auth = context.read<AuthProvider>();
      await auth.tryAutoLogin();
      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, a, __) =>
          auth.isAuthenticated ? const HomeScreen() : const LoginScreen(),
          transitionsBuilder: (_, a, __, child) =>
              FadeTransition(opacity: a, child: child),
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // ── Logo ───────────────────────────────────────────────────
                AnimatedBuilder(
                  animation: _ctrl,
                  builder: (_, __) => Opacity(
                    opacity: _fadeAnim.value,
                    child: Transform.scale(
                      scale: _scaleAnim.value,
                      child: Column(
                        children: [
                          Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              color: AppTheme.primaryDark,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: _doneChecking && !_vpnConnected
                                      ? AppTheme.warning
                                      : AppTheme.accent,
                                  width: 3),
                              boxShadow: [
                                BoxShadow(
                                  color: (_doneChecking && !_vpnConnected
                                      ? AppTheme.warning
                                      : AppTheme.accent)
                                      .withOpacity(0.3),
                                  blurRadius: 24,
                                  spreadRadius: 4,
                                ),
                              ],
                            ),
                            child: Icon(
                              _doneChecking && !_vpnConnected
                                  ? Icons.vpn_lock_outlined
                                  : Icons.catching_pokemon,
                              size: 64,
                              color: _doneChecking && !_vpnConnected
                                  ? AppTheme.warning
                                  : AppTheme.accent,
                            ),
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'HAUPokemon',
                            style: TextStyle(
                              fontFamily: 'Rajdhani',
                              fontSize: 36,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.accent,
                              letterSpacing: 2,
                            ),
                          ),
                          const Text(
                            "Monster's App",
                            style: TextStyle(
                              fontSize: 16,
                              color: AppTheme.textSecondary,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Holy Angel University',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.primary,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 48),

                // ── VPN Not Connected UI ────────────────────────────────────
                if (_doneChecking && !_vpnConnected) ...[
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.warning.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppTheme.warning.withOpacity(0.4)),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.vpn_lock_outlined,
                            color: AppTheme.warning, size: 40),
                        const SizedBox(height: 12),
                        const Text(
                          'VPN Required',
                          style: TextStyle(
                            fontFamily: 'Rajdhani',
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.warning,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'You must be connected to Tailscale VPN to use this app.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: AppTheme.textSecondary, fontSize: 14),
                        ),
                        const SizedBox(height: 20),
                        // Steps
                        _VpnStep('1', 'Install Tailscale from Play Store'),
                        const SizedBox(height: 8),
                        _VpnStep('2', 'Sign in with the shared account'),
                        const SizedBox(height: 8),
                        _VpnStep('3', 'Turn ON the Tailscale toggle'),
                        const SizedBox(height: 8),
                        _VpnStep('4', 'Come back and tap Retry'),
                        const SizedBox(height: 24),
                        // Retry button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.warning,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onPressed: _checking ? null : _retry,
                            icon: _checking
                                ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.black))
                                : const Icon(Icons.refresh),
                            label: Text(
                              _checking
                                  ? 'Checking...'
                                  : 'I\'m Connected, Retry',
                              style: const TextStyle(
                                fontFamily: 'Rajdhani',
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ]

                // ── Loading UI ──────────────────────────────────────────────
                else ...[
                  const SizedBox(
                    width: 32,
                    height: 32,
                    child: CircularProgressIndicator(
                      valueColor:
                      AlwaysStoppedAnimation<Color>(AppTheme.accent),
                      strokeWidth: 2.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Text(
                      _statusText,
                      key: ValueKey(_statusText),
                      style: TextStyle(
                        color: _vpnConnected
                            ? AppTheme.success
                            : _statusText.contains('not')
                            ? AppTheme.warning
                            : AppTheme.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VpnStep extends StatelessWidget {
  final String step;
  final String text;
  const _VpnStep(this.step, this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: const BoxDecoration(
            color: AppTheme.warning,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              step,
              style: const TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
                color: AppTheme.textPrimary, fontSize: 13),
          ),
        ),
      ],
    );
  }
}