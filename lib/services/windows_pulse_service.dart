import 'dart:io';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:win32/win32.dart';
import 'dart:ffi';
import 'package:ffi/ffi.dart';

class WindowsPulseService {
  static final WindowsPulseService _instance = WindowsPulseService._internal();
  factory WindowsPulseService() => _instance;
  WindowsPulseService._internal();

  Process? _pulseProcess;
  bool _isActive = false;
  bool _isBackoffActive = false;
  Timer? _backoffTimer;

  bool get isActive => _isActive;
  bool get isBackoffActive => _isBackoffActive;

  static const String appName = "NetPulseVibe";

  Future<bool> startPulse(String apiKey) async {
    if (_isActive || _isBackoffActive) return true;

    try {
      final exePath = await _getExecutablePath();
      if (!await File(exePath).exists()) {
        debugPrint('Windows Pulse: Binary missing at $exePath');
        return false;
      }

      // Start the process detached so it stays alive if the app window is closed
      _pulseProcess = await Process.start(
        exePath,
        ['-api-key=$apiKey', '-device-name=NetPulse_Win'],
        mode: ProcessStartMode.detachedWithStdio,
      );

      _isActive = true;
      _monitorProcess();
      
      debugPrint('Windows Pulse: Engine Initialized');
      return true;
    } catch (e) {
      debugPrint('Windows Pulse Error: $e');
      return false;
    }
  }

  void _monitorProcess() {
    _pulseProcess?.exitCode.then((code) {
      if (_isActive) {
        debugPrint('Windows Pulse: Process exited unexpectedly with code $code');
        _isActive = false;
        // Logic: Usually code 1 or specific error codes from Pawns mean IP busy
        _triggerBackoff("Network busy or connection rejected.");
      }
    });
  }

  void _triggerBackoff(String reason) {
    debugPrint('Windows Pulse: BACKOFF TRIGGERED - $reason');
    _isBackoffActive = true;
    stopPulse();

    // Schedule retry in 15 minutes
    _backoffTimer = Timer(const Duration(minutes: 15), () {
      _isBackoffActive = false;
      debugPrint('Windows Pulse: Backoff expired. Ready for manual/auto restart.');
    });
  }

  Future<void> stopPulse() async {
    _isActive = false;
    _backoffTimer?.cancel();
    _backoffTimer = null;
    if (_pulseProcess != null) {
      _pulseProcess!.kill();
      _pulseProcess = null;
      debugPrint('Windows Pulse: Engine Terminated');
    }
  }

  /// Sets the app to run automatically when Windows starts
  Future<void> setRunOnStartup(bool enabled) async {
    final executablePath = Platform.resolvedExecutable;
    final lpSubKey = 'Software\\Microsoft\\Windows\\CurrentVersion\\Run'.toNativeUtf16();
    final lpValueName = appName.toNativeUtf16();
    final lpData = executablePath.toNativeUtf16();

    final phkResult = calloc<HKEY>();
    
    try {
      if (RegOpenKeyEx(HKEY_CURRENT_USER, lpSubKey, 0, KEY_SET_VALUE, phkResult) == ERROR_SUCCESS) {
        if (enabled) {
          RegSetValueEx(phkResult.value, lpValueName, 0, REG_SZ, lpData.cast<Uint8>(), lpData.length * 2 + 2);
          debugPrint('Windows: Startup enabled');
        } else {
          RegDeleteValue(phkResult.value, lpValueName);
          debugPrint('Windows: Startup disabled');
        }
        RegCloseKey(phkResult.value);
      }
    } finally {
      free(lpSubKey);
      free(lpValueName);
      free(lpData);
      free(phkResult);
    }
  }

  Future<String> _getExecutablePath() async {
    final directory = await getApplicationSupportDirectory();
    return p.join(directory.path, 'pulse-engine.exe');
  }
}
