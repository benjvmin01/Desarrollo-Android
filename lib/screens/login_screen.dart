import 'package:flutter/material.dart';
import 'package:myapp/services/user_session.dart';
import 'package:myapp/services/api_service.dart';
import 'listado_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  bool _loading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _login() async {
    if (!_formKey.currentState!.validate()) return;

    final inputEmail = _emailCtrl.text.trim();
    final inputPass = _passCtrl.text.trim();

    setState(() => _loading = true);

    try {
      final token = await ApiService.login(email: inputEmail, password: inputPass);
      await UserSession.saveSession(token: token, email: inputEmail);

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ListaDenunciasScreen()),
      );
    } catch (e) {
      String mensaje = "Error al iniciar sesión";
      final errStr = e.toString();

      if (errStr.contains("401") || errStr.toLowerCase().contains("credencial")) {
        mensaje = "Correo o contraseña incorrectos.";
      } else if (errStr.toLowerCase().contains("422") || errStr.toLowerCase().contains("requerid")) {
        mensaje = "Completa los campos requeridos.";
      } else {
        mensaje = "Error: $errStr";
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(mensaje), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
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

                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: "Correo Institucional",
                      hintText: "ejemplo@duocuc.cl",
                      prefixIcon: Icon(Icons.email),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "El correo es obligatorio";
                      }
                      if (!value.toLowerCase().endsWith('@duocuc.cl')) {
                        return "Debe ser un correo @duocuc.cl";
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 15),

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
                      onPressed: _loading ? null : _login,
                      child: _loading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text("INGRESAR"),
                    ),
                  ),

                  // ✔ BOTÓN •ELIMINADO•
                  // No crear cuenta 👍
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
