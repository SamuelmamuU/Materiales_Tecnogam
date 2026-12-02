import 'package:flutter/material.dart';
import 'data/sources/api_config.dart';
import 'presentation/screens/dashboard_screen.dart';
import 'presentation/screens/login_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final hasSession = await ApiConfig.instance.hasActiveSession();
  runApp(MyApp(isAuthenticated: hasSession));
}

class MyApp extends StatelessWidget {
  final bool isAuthenticated;

  const MyApp({super.key, this.isAuthenticated = false});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Control de Materiales Tecnogam',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0C447C),
          primary: const Color(0xFF1C1C1A),
        ),
        useMaterial3: true,
      ),
      home: isAuthenticated ? const DashboardScreen() : const LoginScreen(),
    );
  }
}
