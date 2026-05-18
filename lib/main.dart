import 'package:flutter/material.dart';
import 'layout/main_layout.dart';
import 'features/auth/login_page.dart';
import 'features/auth/splash_screen.dart';

void main() {
  runApp(const DCSApp());
}

class DCSApp extends StatelessWidget {
  const DCSApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'DCS Transport',
      theme: ThemeData(
        fontFamily: 'Inter',
        primarySwatch: Colors.orange,
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}