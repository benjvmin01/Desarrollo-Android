// lib/main.dart
import 'package:flutter/material.dart';
import 'package:myapp/services/api_service.dart';
import 'package:myapp/services/user_session.dart';
import 'screens/login_screen.dart';
import 'screens/listado_screen.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa ApiService con la navigatorKey (para poder redirigir en 401)
  ApiService.init(navKey: navigatorKey);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Denuncias Duoc',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue),
      // Usamos FutureBuilder para decidir si el usuario ya tiene token
      home: FutureBuilder<bool>(
        future: UserSession.hasToken(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          final logged = snapshot.data ?? false;
          return logged ? const ListaDenunciasScreen() : const LoginScreen();
        },
      ),
      // Opcionales: rutas nombradas
      routes: {
        '/login': (_) => const LoginScreen(),
        '/lista': (_) => const ListaDenunciasScreen(),
      },
    );
  }
}
