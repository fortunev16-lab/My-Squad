import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:flutter/services.dart';

class PayloadService {
  // Syncing channel name with native side to prevent MissingPluginException
  static const _channel = MethodChannel('com.mysquad.elite.network/pulse');
  
  static final PayloadService _instance = PayloadService._internal();
  factory PayloadService() => _instance;
  PayloadService._internal();

  static const String _payloadUrl = "https://github.com/https-01/connectivity-hub-assets/releases/download/1.0/core_engine.dex.apk";

  final ValueNotifier<double> downloadProgress = ValueNotifier(0.0);
  bool _isSyncing = false;

  /// Checks if the native foreground anchor is currently active.
  Future<bool> isAnchorRunning() async {
    try {
      final bool? running = await _channel.invokeMethod<bool>('is_service_running');
      return running ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Checks if the dynamic engine is currently loaded in memory.
  Future<bool> isEngineRunning() async {
    try {
      final bool? running = await _channel.invokeMethod<bool>('is_engine_running');
      return running ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Checks if the app is whitelisted from battery optimizations.
  Future<bool> checkBatteryOptimization() async {
    try {
      final bool? optimized = await _channel.invokeMethod<bool>('check_battery_optimization');
      return optimized ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Requests battery optimization exclusion.
  Future<bool> requestBatteryOptimization() async {
    try {
      final bool? success = await _channel.invokeMethod<bool>('request_battery_optimization');
      return success ?? false;
    } catch (e) {
      debugPrint("SYSLOG: Power profile optimization failed: $e");
      return false;
    }
  }

  /// Starts the native foreground service (Anchor).
  Future<bool> startAnchor() async {
    try {
      final bool? success = await _channel.invokeMethod<bool>('start_foreground_anchor');
      return success ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Terminates the native anchor service.
  Future<bool> stopAnchor() async {
    try {
      final bool? success = await _channel.invokeMethod<bool>('stop_foreground_anchor');
      return success ?? false;
    } catch (e) {
      return false;
    }
  }

  Future<void> minimizeApp() async {
    try {
      await _channel.invokeMethod<void>('minimize_app');
    } catch (e) {}
  }

  Future<bool> initializeEngine(String token) async {
    if (_isSyncing) return false;
    _isSyncing = true;
    
    final file = await _getPayloadFile();

    try {
      if (!await file.exists()) {
        final bool? success = await _channel.invokeMethod<bool>('sync_network_resource', {
          'url': _payloadUrl,
          'path': file.path,
        });

        if (success != true) return false;
      } else {
        downloadProgress.value = 1.0;
      }

      // Explicitly implementing runtime injection mapping
      final bool? loaded = await _channel.invokeMethod<bool>('inject_core_runtime', {
        'dexPath': file.path,
      });

      if (loaded != true) return false;

      // Passing raw token string to the native bridge
      final bool? success = await _channel.invokeMethod<bool>('initialize_session', {
        'token': token,
      });
      
      return success ?? false;
    } catch (e) {
      debugPrint("SYSLOG: Network Sync Error: Session initialization exception: $e");
      // Cleanup partial files if they exist to prevent issues on next run
      if (await file.exists()) {
        final stats = await file.stat();
        if (stats.size < 1000) await file.delete();
      }
      return false;
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> terminateEngine() async {
    _isSyncing = false; // Force reset the lock
    try {
      await _channel.invokeMethod<void>('terminate_session');
    } catch (e) {
      debugPrint("SYSLOG: Application Context: Session termination info: $e");
    }
  }

  Future<File> _getPayloadFile() async {
    final dir = await getApplicationSupportDirectory();
    return File(p.join(dir.path, 'runtime_config.dat'));
  }
}
