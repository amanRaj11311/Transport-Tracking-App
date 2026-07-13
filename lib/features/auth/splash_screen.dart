import 'package:flutter/material.dart';
import 'dart:async';
import '../../api/api.dart';
import '../../core/constants/app_colors.dart';
import '../../layout/main_layout.dart';
import 'login_page.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    // Fade-in animation setup
    _animationController =
        AnimationController(vsync: this, duration: const Duration(seconds: 1));
    _fadeAnimation =
        Tween<double>(begin: 0.0, end: 1.0).animate(_animationController);
    _animationController.forward();

    _navigateToNext();
  }

  Future<void> _navigateToNext() async {
    // Wait for the animation and some extra time
    await Future.delayed(const Duration(milliseconds: 2000));

    if (!mounted) return;

    // 🔥 CHECK SESSION: If token exists, go straight to Dashboard
    if (ApiClient.isLoggedIn) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const MainLayout()),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
      );
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : Colors.white,
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo Container
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.primaryOrange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.local_shipping,
                    color: AppColors.primaryOrange, size: 80),
              ),
              const SizedBox(height: 24),
              // Brand Name
              const Text(
                "DCS Transport",
                style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2),
              ),
              const SizedBox(height: 8),
              const Text(
                "MANAGEMENT SYSTEM",
                style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                    letterSpacing: 2.0,
                    fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 40),
              // Loading Indicator
              const CircularProgressIndicator(color: AppColors.primaryOrange),
            ],
          ),
        ),
      ),
    );
  }
}
