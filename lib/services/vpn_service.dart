import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';

class VpnService {
  static final VpnService _instance = VpnService._internal();
  factory VpnService() => _instance;
  VpnService._internal();

  /// Returns true if the device has a Tailscale VPN IP (100.x.x.x range)
  Future<bool> isConnectedToVpn() async {
    try {
      final interfaces = await NetworkInterface.list();
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          // Tailscale assigns IPs in the 100.64.0.0/10 range
          if (addr.address.startsWith('100.')) {
            return true;
          }
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Check general internet connectivity
  Future<bool> hasInternetConnection() async {
    final results = await Connectivity().checkConnectivity();
    return results != ConnectivityResult.none;
  }

  Stream<bool> get vpnStatusStream async* {
    while (true) {
      yield await isConnectedToVpn();
      await Future.delayed(const Duration(seconds: 10));
    }
  }
}