import 'package:flutter/material.dart';
import 'package:myapp/services/user_session.dart';
import 'register_screen.dart';
import 'listado_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // 1. Agregamos una llave global para identificar el Formulario
  final _formKey = GlobalKey<FormState>();

  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  void _login() {
    // 1. Primero validamos el FORMATO (que sea @duocuc.cl y no esté vacío)
    if (_formKey.currentState!.validate()) {
      // Obtenemos lo que escribió el usuario
      String inputEmail = _emailCtrl.text.trim();
      String inputPass = _passCtrl.text.trim();

      // 2. Preguntamos a la memoria si este usuario existe y la clave es correcta
      bool isValid = UserSession.login(inputEmail, inputPass);

      if (isValid) {
        // SI coincide, entra
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const ListaDenunciasScreen()),
        );
      } else {
        // NO coincide
        String mensajeError;

        if (UserSession.registeredEmail == null) {
          mensajeError =
              "No hay usuarios registrados. Cree una cuenta primero.";
        } else {
          mensajeError = "Correo o contraseña incorrectos.";
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(mensajeError), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: SingleChildScrollView(
            // 3. Envolvemos la columna principal en un FORM
            child: Form(
              key: _formKey, // Asignamos la llave
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    height: 100,
                    width: 100,
                    color: Colors.black,
                    child: const Icon(
                      Icons.school,
                      color: Colors.white,
                      size: 50,
                    ),
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    "Iniciar Sesión",
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 30),

                  // 4. Cambiamos TextField por TextFormField y agregamos validator
                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress, // Teclado con @
                    decoration: const InputDecoration(
                      labelText: "Correo Institucional",
                      hintText: "ejemplo@duocuc.cl",
                      prefixIcon: Icon(Icons.email),
                      border: OutlineInputBorder(),
                    ),
                    // AQUÍ ESTÁ LA MAGIA DE LA VALIDACIÓN
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "El correo es obligatorio";
                      }
                      // Validamos que termine EXACTAMENTE en @duocuc.cl
                      if (!value.toLowerCase().endsWith('@duocuc.cl')) {
                        return "Debe ser un correo @duocuc.cl";
                      }
                      return null; // null significa que está correcto
                    },
                  ),

                  const SizedBox(height: 15),

                  // También cambiamos el de contraseña para validar que no esté vacío
                  TextFormField(
                    controller: _passCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: "Contraseña",
                      prefixIcon: Icon(Icons.lock),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "La contraseña es obligatoria";
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0033A0),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _login,
                      child: const Text("INGRESAR"),
                    ),
                  ),
                  const SizedBox(height: 20),
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const RegisterScreen()),
                    ),
                    child: const Text(
                      "¿No tienes cuenta? Crear una",
                      style: TextStyle(color: Colors.blue),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
