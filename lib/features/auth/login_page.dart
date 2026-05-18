import 'package:flutter/material.dart';
import 'package:untitled12/features/drivers/driver_dashboard.dart';
import '../../core/constants/app_colors.dart';
import '../../layout/main_layout.dart';
import '../driver/driver_dashboard.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe = false;

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    bool isMobile = MediaQuery.of(context).size.width < 900;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF121212) : const Color(0xFFF3F6FF),
      body: Center(
        child:
            isMobile ? _buildMobileLayout(isDark) : _buildDesktopLayout(isDark),
      ),
    );
  }

  // --- DESKTOP LAYOUT (Split Screen) ---
  Widget _buildDesktopLayout(bool isDark) {
    return Container(
      width: 1000,
      height: 600,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 30,
              offset: const Offset(0, 10))
        ],
      ),
      child: Row(
        children: [
          // Left Side - Branding / Image panel
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(24),
                    bottomLeft: Radius.circular(24)),
                gradient: LinearGradient(
                  colors: [AppColors.primaryOrange, Colors.deepOrangeAccent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(16)),
                      child: const Icon(Icons.local_shipping,
                          color: Colors.white, size: 48),
                    ),
                    const SizedBox(height: 30),
                    const Text("DCS Transport",
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    const Text(
                        "Streamline your fleet operations, track vehicles in real-time, and manage drivers efficiently from one powerful dashboard.",
                        style: TextStyle(
                            color: Colors.white70, fontSize: 16, height: 1.5)),
                  ],
                ),
              ),
            ),
          ),

          // Right Side - Login Form
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(60),
              child: _buildLoginForm(isDark),
            ),
          ),
        ],
      ),
    );
  }

  // --- MOBILE LAYOUT (Stacked) ---
  Widget _buildMobileLayout(bool isDark) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20)
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: AppColors.primaryOrange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16)),
                child: const Icon(Icons.local_shipping,
                    color: AppColors.primaryOrange, size: 40),
              ),
              const SizedBox(height: 20),
              const Text("DCS Transport",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text("Welcome back! Please login to your account.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 40),
              _buildLoginForm(isDark),
            ],
          ),
        ),
      ),
    );
  }

  // --- THE LOGIN FORM ---
  Widget _buildLoginForm(bool isDark) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Sign In",
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text("Enter your credentials to access the portal.",
            style: TextStyle(color: Colors.grey, fontSize: 13)),
        const SizedBox(height: 32),

        // Email Field
        const Text("EMAIL ADDRESS",
            style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Colors.blueGrey)),
        const SizedBox(height: 8),
        TextField(
          controller: _emailController,
          style: TextStyle(color: isDark ? Colors.white : Colors.black),
          decoration: InputDecoration(
            hintText: "user@dcstransport.com",
            prefixIcon:
                const Icon(Icons.email_outlined, color: Colors.grey, size: 20),
            filled: true,
            fillColor: isDark
                ? Colors.white.withOpacity(0.05)
                : const Color(0xFFF8F9FB),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none),
          ),
        ),

        const SizedBox(height: 20),

        // Password Field
        const Text("PASSWORD",
            style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Colors.blueGrey)),
        const SizedBox(height: 8),
        TextField(
          controller: _passwordController,
          obscureText: _obscurePassword,
          style: TextStyle(color: isDark ? Colors.white : Colors.black),
          decoration: InputDecoration(
            hintText: "••••••••",
            prefixIcon:
                const Icon(Icons.lock_outline, color: Colors.grey, size: 20),
            suffixIcon: IconButton(
              icon: Icon(
                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                  color: Colors.grey,
                  size: 20),
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
            filled: true,
            fillColor: isDark
                ? Colors.white.withOpacity(0.05)
                : const Color(0xFFF8F9FB),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none),
          ),
        ),

        const SizedBox(height: 16),

        // Remember Me & Forgot Password
        Row(
          children: [
            SizedBox(
              height: 24,
              width: 24,
              child: Checkbox(
                value: _rememberMe,
                activeColor: AppColors.primaryOrange,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4)),
                onChanged: (val) => setState(() => _rememberMe = val!),
              ),
            ),
            const SizedBox(width: 8),
            const Text("Remember me",
                style: TextStyle(fontSize: 13, color: Colors.grey)),
            const Spacer(),
            TextButton(
              onPressed: () {},
              child: const Text("Forgot Password?",
                  style: TextStyle(
                      fontSize: 13,
                      color: AppColors.primaryOrange,
                      fontWeight: FontWeight.bold)),
            ),
          ],
        ),

        const SizedBox(height: 32),

        // ADMIN Login Button
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                    builder: (context) => const MainLayout()), // Admin Layout
              );
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text("Logged in as Admin"),
                  backgroundColor: Colors.green,
                  duration: Duration(seconds: 1)));
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryOrange,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 2,
            ),
            child: const Text("Sign In as Admin",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
          ),
        ),

        const SizedBox(height: 16),

        // DRIVER Login Button
        SizedBox(
          width: double.infinity,
          height: 50,
          child: OutlinedButton(
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                    builder: (context) => const DriverDashboard()), // Driver UI
              );
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text("Logged in as Driver"),
                  backgroundColor: Colors.green,
                  duration: Duration(seconds: 1)));
            },
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.primaryOrange, width: 2),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text("Sign In as Driver",
                style: TextStyle(
                    color: AppColors.primaryOrange,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }
}
