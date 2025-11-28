class UserSession {
  static String? registeredEmail;
  static String? registeredPassword;
  static String? registeredName;

  // Guardar usuario
  static void register(String name, String email, String password) {
    registeredName = name;
    registeredEmail = email;
    registeredPassword = password;
  }

  // Verificar credenciales
  static bool login(String email, String password) {
    // Si no hay nadie registrado, retorna falso inmediatamente
    if (registeredEmail == null || registeredPassword == null) {
      return false;
    }

    // Retorna 'true' SOLO si el correo Y la contraseña coinciden
    return email == registeredEmail && password == registeredPassword;
  }
}
