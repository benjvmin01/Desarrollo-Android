import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class UserSession {
  static const _keyToken = 'jwt_token';
  static const _keyEmail = 'user_email';
  static const _keyName = 'user_name';

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  /// Guarda el token y datos del usuario
  static Future<void> saveSession({
    required String token,
    String? email,
    String? name,
  }) async {
    await _storage.write(key: _keyToken, value: token);
    if (email != null) await _storage.write(key: _keyEmail, value: email);
    if (name != null) await _storage.write(key: _keyName, value: name);
  }

  /// Obtener token
  static Future<String?> getToken() async {
    return await _storage.read(key: _keyToken);
  }

  /// Verificar si hay sesión activa
  static Future<bool> hasToken() async {
    final t = await getToken();
    return t != null && t.isNotEmpty;
  }

  /// Limpiar sesión
  static Future<void> clearSession() async {
    await _storage.delete(key: _keyToken);
    await _storage.delete(key: _keyEmail);
    await _storage.delete(key: _keyName);
  }

  /// Obtener email opcional
  static Future<String?> getEmail() async => await _storage.read(key: _keyEmail);

  /// Obtener nombre opcional
  static Future<String?> getName() async => await _storage.read(key: _keyName);
}
