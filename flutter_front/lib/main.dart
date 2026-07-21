import 'package:flutter/material.dart';
import 'config/theme.dart';
import 'screens/app_shell.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AuthService().init();
  runApp(const PitchSenseApp());
}

class PitchSenseApp extends StatelessWidget {
  const PitchSenseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pitch Sense',
      debugShowCheckedModeBanner: false,
      theme: KineticNoirTheme.darkTheme,
      home: AuthService().isAuthenticated ? const AppShell() : const LoginScreen(),
    );
  }
}
