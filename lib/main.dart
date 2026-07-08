import 'package:flutter/material.dart';
import 'layout/main_layout.dart';
import 'features/auth/login_page.dart';
import 'features/auth/splash_screen.dart';
import 'Api/api.dart'; // Import the ApiClient

// 🔥 GLOBAL THEME NOTIFIER: Ise app mein kahin se bhi access kiya ja sakta hai
final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.light);

Future<void> main() async {
  // Required step when executing asynchronous code before runApp()
  WidgetsFlutterBinding.ensureInitialized();

  // Load the saved cookie from local storage into memory
  await ApiClient.initSession();

  runApp(const DCSApp());
}

class DCSApp extends StatelessWidget {
  const DCSApp({super.key});

  @override
  Widget build(BuildContext context) {
    // 🔥 ValueListenableBuilder automatically UI ko update karega jab theme change hoga
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (_, ThemeMode currentMode, __) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'DCS Transport',

          // ☀️ GLOBAL LIGHT THEME
          theme: ThemeData(
            fontFamily: 'Inter',
            brightness: Brightness.light,
            primaryColor: Colors.orange,
            scaffoldBackgroundColor: const Color(0xFFF4F7FE),
            cardColor: Colors.white,
            useMaterial3: true,
          ),

          // 🌙 GLOBAL DARK THEME
          darkTheme: ThemeData(
            fontFamily: 'Inter',
            brightness: Brightness.dark,
            primaryColor: Colors.orange,
            scaffoldBackgroundColor: const Color(0xFF121212),
            cardColor: const Color(0xFF1E1E1E),
            useMaterial3: true,
          ),


          themeMode: currentMode,

          home: const SplashScreen(), // Starts with the splash screen
        );
      },
    );
  }
}