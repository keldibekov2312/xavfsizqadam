import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class DeviceService {
  static const _keyDeviceHash       = 'device_hash';
  static const _keyUserId           = 'user_id';
  static const _keyRecoveryCode     = 'recovery_code';
  static const _keyUndoSnapshotId   = 'undo_snapshot_id';
  static const _keyUndoAvailable    = 'undo_available_until';

  static Completer<String>? _completer;

  static Future<String> getDeviceHash() async {
    if (_completer != null) return _completer!.future;

    _completer = Completer<String>();
    try {
      final prefs = await SharedPreferences.getInstance();
      var hash = prefs.getString(_keyDeviceHash);
      if (hash == null || hash.isEmpty) {
        hash = const Uuid().v4().replaceAll('-', '');
        await prefs.setString(_keyDeviceHash, hash);
      }
      _completer!.complete(hash);
    } catch (e) {
      _completer!.completeError(e);
      _completer = null;
      rethrow;
    }
    return _completer!.future;
  }

  static Future<void> saveUserId(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyUserId, userId);
  }

  static Future<int?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyUserId);
  }

  static Future<void> saveRecoveryCode(String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyRecoveryCode, code);
  }

  static Future<String?> getRecoveryCode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyRecoveryCode);
  }

  static Future<void> clearUserCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUserId);
    await prefs.remove(_keyRecoveryCode);
  }

  static Future<void> saveUndoInfo(int snapshotId, String availableUntilIso) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyUndoSnapshotId, snapshotId);
    await prefs.setString(_keyUndoAvailable, availableUntilIso);
  }

  /// Returns non-null only when an undo snapshot exists and its deadline is in the future.
  static Future<({int snapshotId, DateTime availableUntil})?> getUndoInfo() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt(_keyUndoSnapshotId);
    final untilStr = prefs.getString(_keyUndoAvailable);
    if (id == null || untilStr == null) return null;
    final until = DateTime.tryParse(untilStr);
    if (until == null || until.isBefore(DateTime.now())) {
      await clearUndoInfo();
      return null;
    }
    return (snapshotId: id, availableUntil: until);
  }

  static Future<void> clearUndoInfo() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUndoSnapshotId);
    await prefs.remove(_keyUndoAvailable);
  }
}
