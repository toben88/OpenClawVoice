import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

class AuthService {
  static const _tokenKey = 'bearer_token';
  static const _sessionKey = 'session_id';

  final FlutterSecureStorage _storage;

  AuthService() : _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<String?> getToken() => _storage.read(key: _tokenKey);

  Future<void> setToken(String token) => _storage.write(key: _tokenKey, value: token);

  Future<void> clearToken() => _storage.delete(key: _tokenKey);

  Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  Future<String> getSessionId() async {
    final existing = await _storage.read(key: _sessionKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final newId = const Uuid().v4();
    await _storage.write(key: _sessionKey, value: newId);
    return newId;
  }
}
