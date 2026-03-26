import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../services/api_service.dart';
import '../../utils/app_theme.dart';

class EC2ManagementScreen extends StatefulWidget {
  const EC2ManagementScreen({super.key});

  @override
  State<EC2ManagementScreen> createState() => _EC2ManagementScreenState();
}

class _EC2ManagementScreenState extends State<EC2ManagementScreen>
    with SingleTickerProviderStateMixin {
  final _api = ApiService();
  List<EC2Status> _instances = [];
  bool _loading = true;
  String? _error;
  Timer? _pollTimer;
  int _countdown = 15;
  DateTime? _lastUpdated;

  // Lambda URL for direct calls
  static const String _lambdaUrl =
      'https://67qvsvcwj3xansdg3u4nu2ohra0rewti.lambda-url.eu-west-3.on.aws/';

  late AnimationController _pulseCtrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 1))
      ..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.4, end: 1.0).animate(
        CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    _load();

    _pollTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() {
        _countdown--;
        if (_countdown <= 0) {
          _countdown = 15;
          _load(silent: true);
        }
      });
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _pulseCtrl.dispose();
    super.dispose();
  }

  // ── Direct Lambda call ──────────────────────────────────────────────────────
  Future<Map<String, dynamic>?> _callLambda(
      String action, String instanceId, String region) async {
    try {
      final res = await http
          .post(
        Uri.parse(_lambdaUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'action': action,
          'instance_id': instanceId,
          'region': region,
        }),
      )
          .timeout(const Duration(seconds: 30));

      final decoded = jsonDecode(res.body);
      if (decoded['body'] is String) {
        return jsonDecode(decoded['body']);
      }
      return decoded;
    } catch (e) {
      return null;
    }
  }

  // ── Get status of both instances directly from Lambda ───────────────────────
  Future<List<EC2Status>> _getStatusDirect() async {
    final results = await Future.wait([
      _callLambda('status', AppConstants.webServerInstanceId, AppConstants.webServerRegion),
      _callLambda('status', AppConstants.dbServerInstanceId, AppConstants.dbServerRegion),
    ]);

    final List<EC2Status> instances = [];

    if (results[0] != null && results[0]!.containsKey('instance_id')) {
      instances.add(EC2Status(
        instanceId: results[0]!['instance_id'] ?? AppConstants.webServerInstanceId,
        name: 'Web Server (Paris)',
        region: AppConstants.webServerRegion,
        state: results[0]!['state'] ?? 'unknown',
        publicIp: results[0]!['public_ip'],
      ));
    }

    if (results[1] != null && results[1]!.containsKey('instance_id')) {
      instances.add(EC2Status(
        instanceId: results[1]!['instance_id'] ?? AppConstants.dbServerInstanceId,
        name: 'Database Server (N. Virginia)',
        region: AppConstants.dbServerRegion,
        state: results[1]!['state'] ?? 'unknown',
        publicIp: results[1]!['public_ip'],
      ));
    }

    return instances;
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() { _loading = true; _error = null; });
    try {
      // Try via API first
      final instances = await _api.getEC2Status()
          .timeout(const Duration(seconds: 10));
      if (mounted) {
        setState(() {
          _instances = instances;
          _loading = false;
          _lastUpdated = DateTime.now();
        });
      }
    } catch (_) {
      // API failed — use direct Lambda
      try {
        final instances = await _getStatusDirect();
        if (mounted) {
          setState(() {
            _instances = instances;
            _loading = false;
            _lastUpdated = DateTime.now();
          });
        }
      } catch (e) {
        if (mounted && !silent) {
          setState(() {
            _error = 'Cannot reach server: $e';
            _loading = false;
          });
        }
      }
    }
  }

  Future<void> _toggle(EC2Status instance) async {
    final isRunning = instance.isRunning;
    final action = isRunning ? 'STOP' : 'START';
    final actionColor = isRunning ? AppTheme.danger : AppTheme.success;
    final isDb = instance.instanceId == AppConstants.dbServerInstanceId;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: actionColor.withOpacity(0.5)),
        ),
        title: Row(
          children: [
            Icon(isRunning ? Icons.stop_circle : Icons.play_circle,
                color: actionColor, size: 28),
            const SizedBox(width: 10),
            Text('$action Instance?',
                style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontFamily: 'Rajdhani',
                    fontWeight: FontWeight.w700)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(instance.name,
                style: const TextStyle(
                    color: AppTheme.accent,
                    fontSize: 16,
                    fontWeight: FontWeight.w600)),
            Text(instance.instanceId,
                style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                    fontFamily: 'monospace')),
            const SizedBox(height: 8),
            // Warning message
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: (isRunning && isDb
                    ? AppTheme.danger
                    : actionColor)
                    .withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: (isRunning && isDb
                      ? AppTheme.danger
                      : actionColor)
                      .withOpacity(0.3),
                ),
              ),
              child: Text(
                isRunning
                    ? isDb
                    ? '⚠ WARNING: Stopping the database will make the entire app unavailable for all users!'
                    : '⚠ Stopping the web server will disconnect all users from the app.'
                    : isDb
                    ? 'Starting the database server. The app will be available again shortly.'
                    : 'Starting the web server. It may take a few minutes to come online.',
                style: TextStyle(
                  color: isRunning && isDb
                      ? AppTheme.danger
                      : AppTheme.textSecondary,
                  fontSize: 13,
                  fontWeight: isRunning && isDb
                      ? FontWeight.w600
                      : FontWeight.normal,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: actionColor),
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      // Always use direct Lambda — works even when web server is off
      final result = await _callLambda(
        isRunning ? 'stop' : 'start',
        instance.instanceId,
        instance.region,
      );

      if (mounted) {
        if (result != null) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Row(children: [
              Icon(isRunning ? Icons.stop_circle : Icons.play_circle,
                  color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text('${instance.name}: $action command sent'),
            ]),
            backgroundColor: actionColor,
          ));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Command failed. Check your connection.'),
              backgroundColor: AppTheme.danger,
            ),
          );
        }
        _countdown = 15;
        await _load();
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Command failed: $e'),
              backgroundColor: AppTheme.danger));
    }
  }

  Color _stateColor(String state) {
    switch (state) {
      case 'running': return AppTheme.success;
      case 'stopped': return AppTheme.danger;
      case 'pending': return AppTheme.warning;
      case 'stopping': return AppTheme.warning;
      default: return AppTheme.textSecondary;
    }
  }

  IconData _stateIcon(String state) {
    switch (state) {
      case 'running': return Icons.play_circle;
      case 'stopped': return Icons.stop_circle;
      case 'pending': return Icons.hourglass_top;
      case 'stopping': return Icons.hourglass_bottom;
      default: return Icons.help_outline;
    }
  }

  String _stateLabel(String state) {
    switch (state) {
      case 'running': return 'ONLINE';
      case 'stopped': return 'OFFLINE';
      case 'pending': return 'STARTING...';
      case 'stopping': return 'STOPPING...';
      default: return state.toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('EC2 MANAGEMENT'),
        automaticallyImplyLeading: false,
        actions: [
          AnimatedBuilder(
            animation: _pulse,
            builder: (_, __) => Container(
              margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.success.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.success.withOpacity(0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppTheme.success.withOpacity(_pulse.value),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'LIVE · ${_countdown}s',
                    style: const TextStyle(
                      color: AppTheme.success,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.accent),
            onPressed: () {
              _countdown = 15;
              _load();
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(
          child: CircularProgressIndicator(color: AppTheme.accent))
          : _error != null
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off,
                color: AppTheme.danger, size: 56),
            const SizedBox(height: 16),
            Text(_error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: AppTheme.textSecondary)),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              onPressed: _load,
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: () async {
          _countdown = 15;
          await _load();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_lastUpdated != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      const Icon(Icons.access_time,
                          size: 14,
                          color: AppTheme.textSecondary),
                      const SizedBox(width: 4),
                      Text(
                        'Last updated: ${_lastUpdated!.hour.toString().padLeft(2, '0')}:${_lastUpdated!.minute.toString().padLeft(2, '0')}:${_lastUpdated!.second.toString().padLeft(2, '0')}',
                        style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12),
                      ),
                    ],
                  ),
                ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Cloud Architecture',
                          style: TextStyle(
                            fontFamily: 'Rajdhani',
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.accent,
                          )),
                      const Divider(color: AppTheme.primary),
                      _ArchRow(Icons.storage, 'Database',
                          'us-east-1', 'N. Virginia'),
                      const Padding(
                        padding: EdgeInsets.only(left: 14),
                        child: Icon(Icons.swap_vert,
                            color: AppTheme.primary, size: 18),
                      ),
                      _ArchRow(Icons.web, 'Web Server',
                          'eu-west-3', 'Paris'),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.info.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color:
                              AppTheme.info.withOpacity(0.3)),
                        ),
                        child: const Row(children: [
                          Icon(Icons.link,
                              size: 14, color: AppTheme.info),
                          SizedBox(width: 6),
                          Text(
                              'VPC Peering: us-east-1 ↔ eu-west-3',
                              style: TextStyle(
                                  color: AppTheme.info,
                                  fontSize: 12)),
                        ]),
                      ),
                      const SizedBox(height: 8),
                      // Lambda badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color:
                          AppTheme.success.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: AppTheme.success
                                  .withOpacity(0.3)),
                        ),
                        child: const Row(children: [
                          Icon(Icons.bolt,
                              size: 14,
                              color: AppTheme.success),
                          SizedBox(width: 6),
                          Text(
                              'EC2 Control via AWS Lambda',
                              style: TextStyle(
                                  color: AppTheme.success,
                                  fontSize: 12)),
                        ]),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Text('EC2 Instances',
                      style: TextStyle(
                        fontFamily: 'Rajdhani',
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      )),
                  const Spacer(),
                  Text(
                    '${_instances.where((i) => i.isRunning).length}/${_instances.length} Running',
                    style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_instances.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text('No instances found.',
                        style: TextStyle(
                            color: AppTheme.textSecondary)),
                  ),
                )
              else
                ..._instances.map((inst) => _EC2Card(
                  instance: inst,
                  stateColor: _stateColor(inst.state),
                  stateIcon: _stateIcon(inst.state),
                  stateLabel: _stateLabel(inst.state),
                  onToggle: inst.isPending
                      ? null
                      : () => _toggle(inst),
                )),
            ],
          ),
        ),
      ),
    );
  }
}

class _EC2Card extends StatelessWidget {
  final EC2Status instance;
  final Color stateColor;
  final IconData stateIcon;
  final String stateLabel;
  final VoidCallback? onToggle;

  const _EC2Card({
    required this.instance,
    required this.stateColor,
    required this.stateIcon,
    required this.stateLabel,
    this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final isRunning = instance.isRunning;
    final isPending = instance.isPending;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: stateColor.withOpacity(0.4), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: stateColor.withOpacity(0.15),
                    shape: BoxShape.circle,
                    border: Border.all(color: stateColor, width: 1.5),
                  ),
                  child: Icon(stateIcon, color: stateColor, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(instance.name,
                          style: const TextStyle(
                            fontFamily: 'Rajdhani',
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          )),
                      Text(instance.instanceId,
                          style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 11,
                              fontFamily: 'monospace')),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: stateColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: stateColor),
                  ),
                  child: Text(
                    stateLabel,
                    style: TextStyle(
                      color: stateColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(color: AppTheme.surface),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.location_on_outlined,
                    size: 15, color: AppTheme.textSecondary),
                const SizedBox(width: 4),
                Text(instance.region,
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 13)),
                const SizedBox(width: 16),
                const Icon(Icons.lan_outlined,
                    size: 15, color: AppTheme.textSecondary),
                const SizedBox(width: 4),
                Text(
                  instance.publicIp ?? 'No public IP',
                  style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                      fontFamily: 'monospace'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: stateColor.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Instance Power',
                          style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 15)),
                      Text(
                        isPending
                            ? 'Please wait...'
                            : isRunning
                            ? 'Tap to turn OFF'
                            : 'Tap to turn ON',
                        style: const TextStyle(
                            color: AppTheme.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: onToggle,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: 64,
                      height: 34,
                      decoration: BoxDecoration(
                        color: isPending
                            ? AppTheme.warning.withOpacity(0.3)
                            : isRunning
                            ? AppTheme.success
                            : AppTheme.danger.withOpacity(0.4),
                        borderRadius: BorderRadius.circular(17),
                        border: Border.all(
                          color: isPending
                              ? AppTheme.warning
                              : isRunning
                              ? AppTheme.success
                              : AppTheme.danger,
                          width: 1.5,
                        ),
                      ),
                      child: Stack(
                        children: [
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                            left: isRunning ? 32 : 2,
                            top: 2,
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: isPending
                                    ? AppTheme.warning
                                    : Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: isPending
                                  ? const Padding(
                                padding: EdgeInsets.all(6),
                                child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white),
                              )
                                  : Icon(
                                isRunning
                                    ? Icons.power_settings_new
                                    : Icons.power_off,
                                size: 16,
                                color: isRunning
                                    ? AppTheme.success
                                    : AppTheme.danger,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isPending
                      ? AppTheme.warning
                      : isRunning
                      ? AppTheme.danger
                      : AppTheme.success,
                  disabledBackgroundColor:
                  AppTheme.textSecondary.withOpacity(0.3),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: onToggle,
                icon: isPending
                    ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                    : Icon(isRunning ? Icons.stop : Icons.play_arrow),
                label: Text(
                  isPending
                      ? stateLabel
                      : isRunning
                      ? 'STOP INSTANCE'
                      : 'START INSTANCE',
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
    );
  }
}

class _ArchRow extends StatelessWidget {
  final IconData icon;
  final String role;
  final String region;
  final String location;

  const _ArchRow(this.icon, this.role, this.region, this.location);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppTheme.accent),
          const SizedBox(width: 8),
          Text('$role: ',
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 13)),
          Text('$region ($location)',
              style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

extension EC2StatusX on EC2Status {
  bool get isPending => state == 'pending' || state == 'stopping';
}