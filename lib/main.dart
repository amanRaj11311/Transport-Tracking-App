import 'package:flutter/material.dart';
import 'layout/main_layout.dart';
import 'features/auth/login_page.dart';
import 'features/auth/splash_screen.dart';
import 'api/api.dart'; // Import the ApiClient

// 🔥 GLOBAL NAVIGATOR KEY: Used for showing dialogs from anywhere (like Session Expired)
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// 🔥 GLOBAL THEME NOTIFIER
final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.light);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load the saved token from local storage into memory
  await ApiClient.initSession();

  // Setup Global 401 Handler
  ApiClient.onUnauthorized = () {
    if (navigatorKey.currentContext != null) {
      LoginPage.showSessionExpiredAlert(navigatorKey.currentContext!);
    }
  };

  runApp(const DCSApp());
}

class DCSApp extends StatelessWidget {
  const DCSApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (_, ThemeMode currentMode, __) {
        return MaterialApp(
          navigatorKey: navigatorKey, // 🔥 Attach the key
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
          home: const SplashScreen(),
        );
      },
    );
  }
}
