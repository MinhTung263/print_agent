import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../agent/agent_store.dart';

/// Kho bí mật (mật khẩu, token) — tách để test thay bằng bộ nhớ.
abstract interface class SecretStore {
  Future<String?> read(String key);

  /// `null` = xoá.
  Future<void> write(String key, String? value);
}

/// Kho bảo mật của hệ điều hành: macOS Keychain, Windows DPAPI, Linux
/// libsecret. Lỗi (máy không có kho) coi như không có dữ liệu.
class SecureSecretStore implements SecretStore {
  SecureSecretStore([FlutterSecureStorage? storage])
    : _storage = storage ?? defaultStorage;

  static const FlutterSecureStorage defaultStorage = FlutterSecureStorage(
    // Keychain thường: không cần ký app / quyền keychain-access-groups.
    mOptions: MacOsOptions(
      accountName: 'EasyPOS Agent',
      usesDataProtectionKeychain: false,
    ),
  );

  final FlutterSecureStorage _storage;

  /// Debug trên macOS: app ký tạm nên mỗi lần build Keychain lại hỏi mật khẩu
  /// máy. Chỉ khi chạy debug (không bao giờ ở bản phát hành) dùng tệp thay Keychain.
  static bool get _useDebugFile => kDebugMode && Platform.isMacOS;

  static File get _debugFile =>
      File('${AgentStore.directory.path}/debug_secrets.json');

  static Map<String, dynamic> _readDebugFile() {
    try {
      return jsonDecode(_debugFile.readAsStringSync()) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  @override
  Future<String?> read(String key) async {
    if (_useDebugFile) return _readDebugFile()[key] as String?;
    try {
      return await _storage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String key, String? value) async {
    if (_useDebugFile) {
      try {
        final m = _readDebugFile();
        value == null ? m.remove(key) : m[key] = value;
        AgentStore.directory.createSync(recursive: true);
        _debugFile.writeAsStringSync(jsonEncode(m));
      } catch (_) {}
      return;
    }
    try {
      value == null
          ? await _storage.delete(key: key)
          : await _storage.write(key: key, value: value);
    } catch (_) {}
  }
}

/// Kho trong bộ nhớ (test).
class MemorySecretStore implements SecretStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String? value) async =>
      value == null ? values.remove(key) : values[key] = value;
}
