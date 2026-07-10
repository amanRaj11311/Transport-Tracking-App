import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:untitled12/features/dashboard/dashboard_page.dart';

import '../../core/constants/app_colors.dart';
import '../../layout/main_layout.dart';
import '../drivers/driver_dashboard.dart';

import '../../api/api.dart';
import '../../api/api_constants.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  // --- MODERN SESSION EXPIRED ALERT ---
  static void showSessionExpiredAlert(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Theme.of(context).cardColor,
        child: Container(
          padding: const EdgeInsets.all(32),
          width: 350,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.redAccent.withOpacity(0.1), shape: BoxShape.circle),
                child: const Icon(Icons.timer_off_rounded, color: Colors.redAccent, size: 48),
              ),
              const SizedBox(height: 24),
              const Text("Oh no! Session Expired", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              const Text("Your security token has expired. Please log in again to continue accessing your dashboard.", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, height: 1.5, fontSize: 14)),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryOrange,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  onPressed: () async {
                    await ApiClient.clearSession();
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.clear();

                    if (!context.mounted) return;
                    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => const LoginPage()), (route) => false);
                  },
                  child: const Text("OK, Log In Again", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe = false;

  bool _isLoading = false;

  Future<void> _handleLogin() async {
    if (_emailController.text.trim().isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please enter both email and password"), backgroundColor: Colors.redAccent));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final Map<String, dynamic> body = {
        "email": _emailController.text.trim(),
        "password": _passwordController.text,
      };

      final response = await ApiClient.postRequest(ApiConstants.loginEndpoint, body);
      if (!mounted) return;

      // 1. SAVE TOKEN
      if (response['token'] != null) {
        await ApiClient.saveToken(response['token']);
      }

      // 2. STORE USER & DRIVER DETAILS
      final userData = response['user'];
      final driverData = response['driver'];

      if (userData != null) {
        final prefs = await SharedPreferences.getInstance();

        final role = (userData['role'] ?? '').toString().toLowerCase().trim();
        final name = (userData['name'] ?? 'Unknown User').toString();
        final email = (userData['email'] ?? '').toString();
        final id = (userData['_id'] ?? '').toString();

        await prefs.setString('userId', id);
        await prefs.setString('userName', name);
        await prefs.setString('userEmail', email);
        await prefs.setString('userRole', role);

        await prefs.setString('user_id', id);
        await prefs.setString('user_name', name);
        await prefs.setString('user_email', email);
        await prefs.setString('user_role', role);

        // SAVE EXACT DRIVER ID
        if (driverData != null && driverData['_id'] != null) {
          final driverId = driverData['_id'].toString();
          await prefs.setString('driverId', driverId);
          await prefs.setString('driver_id', driverId);
          print("✅ LOGIN SAVED DRIVER ID: $driverId");
        }

        print("✅ LOGIN SAVED ROLE: $role");
      }

      // 3. ROUTE BASED ON ROLE
      String role = (userData?['role'] ?? '').toString().toLowerCase().trim();

      if (role == 'admin' || role == 'driver' || role == 'super admin' || role == 'superadmin') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MainLayout()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Role '$role' not recognized. Contact Admin."),
            backgroundColor: Colors.orange,
          ),
        );
      }

    } catch (e) {
      if (!mounted) return;
      String errorMsg = e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMsg), backgroundColor: Colors.redAccent));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    bool isMobile = MediaQuery.of(context).size.width < 900;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF3F6FF),
      body: SafeArea(
        child: Center(
          child: isMobile ? _buildMobileLayout(isDark) : _buildDesktopLayout(isDark),
        ),
      ),
    );
  }

  // --- DESKTOP LAYOUT (Responsive Container) ---
  Widget _buildDesktopLayout(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Container(
          // 🔥 FIX: Replaced fixed width/height with responsive BoxConstraints
          constraints: const BoxConstraints(maxWidth: 1000, minHeight: 500, maxHeight: 650),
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
              Expanded(
                flex: 5,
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
              Expanded(
                flex: 6,
                child: SingleChildScrollView( // 🔥 FIX: Allows scroll if screen is too short vertically
                  padding: const EdgeInsets.all(40), // Adjusted from 60 to fit 900px screens better
                  child: _buildLoginForm(isDark),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- MOBILE / TABLET LAYOUT (Responsive Max Width) ---
  Widget _buildMobileLayout(bool isDark) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Center( // 🔥 FIX: Keeps the form centered on iPads/Tablets
          child: Container(
            constraints: const BoxConstraints(maxWidth: 450), // 🔥 FIX: Prevents stretching on tablets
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
      ),
    );
  }

  // --- THE LOGIN FORM (Unchanged Logic) ---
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
            hintText: "user@company.com",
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

        // --- SINGLE LOGIN BUTTON ---
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _handleLogin,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryOrange,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 2,
            ),
            child: _isLoading
                ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2))
                : const Text("Sign In",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }
}