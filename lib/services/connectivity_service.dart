import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Tells the app if the phone is online or offline (Wi-Fi / mobile data).
/// Screens get it with Provider: context.watch<ConnectivityService>().isOnline
class ConnectivityService extends ChangeNotifier {
  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _sub;

  bool _online = true;
  bool get isOnline => _online;

  ConnectivityService() {
    // Current state when the app starts
    _connectivity.checkConnectivity().then(_update);
    // Every change after that
    _sub = _connectivity.onConnectivityChanged.listen(_update);
  }

  void _update(List<ConnectivityResult> results) {
    final online = results.isNotEmpty &&
        !(results.length == 1 && results.first == ConnectivityResult.none);
    if (online != _online) {
      _online = online;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
