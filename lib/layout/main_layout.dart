import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/drivers/drivers_page.dart';
import '../features/vehicles/vehicles_page.dart';
import '../features/routes/routes_page.dart';
import '../features/duty_logs/duty_logs_page.dart';

// import '../features/live_tracking/live_tracking_page.dart';

import '../core/constants/app_colors.dart';
import '../features/auth/login_page.dart';
import '../api/api.dart';

class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _selectedIndex = 0;
  bool _isDarkMode = false;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // --- DYNAMIC USER VARIABLES ---
  String _userName = "Loading...";
  String _userRole = "Admin";
  String _userInitials = "U";

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  // --- FETCH USER DATA FROM LOGIN SESSION ---
  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();

    String name = prefs.getString('userName') ?? "Admin User";
    String role = prefs.getString('userRole') ?? "Super Admin";

    // Extract Initials dynamically
    String initials = "U";
    if (name.isNotEmpty) {
      List<String> nameParts = name.trim().split(" ");
      if (nameParts.length > 1) {
        initials = "${nameParts[0][0]}${nameParts[1][0]}".toUpperCase();
      } else {
        initials = name.substring(0, 1).toUpperCase();
      }
    }

    setState(() {
      _userName = name;
      _userRole = role;
      _userInitials = initials;
    });
  }

  @override
  Widget build(BuildContext context) {
    bool isMobile = MediaQuery.of(context).size.width < 1000;

    return Theme(
      data: _isDarkMode
          ? ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF121212),
        cardColor: const Color(0xFF1E1E1E),
      )
          : ThemeData.light().copyWith(
        scaffoldBackgroundColor: const Color(0xFFF4F7FE),
        cardColor: Colors.white,
      ),
      child: Scaffold(
        key: _scaffoldKey,
        drawer: isMobile ? Drawer(width: 280, child: _sidebarContent(context)) : null,
        body: SafeArea(
          child: Row(
            children: [
              if (!isMobile)
                Container(
                  width: 260,
                  decoration: BoxDecoration(
                    border: Border(
                      right: BorderSide(
                        color: _isDarkMode ? Colors.white10 : Colors.grey.shade200,
                        width: 1,
                      ),
                    ),
                  ),
                  child: _sidebarContent(context),
                ),
              Expanded(
                child: Column(
                  children: [
                    _buildHeader(isMobile, context),
                    Expanded(
                      child: IndexedStack(
                        index: _selectedIndex,
                        children: const [
                          DashboardPage(),
                          DriversPage(),
                          VehiclesPage(),
                          RoutesPage(),
                          Center(child: Text("Live Tracking Coming Soon")),
                          DutyLogsPage(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- MODERNIZED SIDEBAR CONTENT (WITH FADE BACKGROUND) ---
  Widget _sidebarContent(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        // Soft Orange Fade Gradient
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _isDarkMode
              ? [AppColors.primaryOrange.withOpacity(0.1), const Color(0xFF1E1E1E)]
              : [AppColors.primaryOrange.withOpacity(0.08), Colors.white],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 40),
          _buildProfileHeader(context), // New Side-by-Side Profile Header
          const SizedBox(height: 30),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _menuLabel("OVERVIEW", context),
                  _buildModernSidebarItem(Icons.grid_view_rounded, "Dashboard", 0, context),

                  const SizedBox(height: 15),
                  _menuLabel("MANAGEMENT", context),
                  _buildModernSidebarItem(Icons.people_alt_outlined, "Drivers", 1, context),
                  _buildModernSidebarItem(Icons.directions_bus_filled_outlined, "Vehicles", 2, context),
                  _buildModernSidebarItem(Icons.alt_route_outlined, "Routes", 3, context),

                  const SizedBox(height: 15),
                  _menuLabel("OPERATIONS", context),
                  _buildModernSidebarItem(Icons.location_on_outlined, "Live Tracking", 4, context),
                  _buildModernSidebarItem(Icons.history_rounded, "Duty Logs", 5, context),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),

          Divider(color: _isDarkMode ? Colors.white10 : Colors.grey.shade200, indent: 20, endIndent: 20),

          Padding(
            padding: const EdgeInsets.only(bottom: 20, top: 10),
            child: _buildModernSidebarItem(
              Icons.logout_rounded,
              "Logout",
              -1,
              context,
              isLogout: true,
            ),
          ),
        ],
      ),
    );
  }

  // --- DYNAMIC USER PROFILE HEADER (SIDE-BY-SIDE) ---
  Widget _buildProfileHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Avatar
          Container(
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: AppColors.primaryOrange.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3))
                ]
            ),
            child: CircleAvatar(
              radius: 26,
              backgroundColor: AppColors.primaryOrange,
              child: Text(_userInitials, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(width: 14),

          // Name and Role Column
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                    _userName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis, // Prevents long names from breaking UI
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: _isDarkMode ? Colors.white : Colors.black87
                    )
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                      color: AppColors.primaryOrange.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6)
                  ),
                  child: Text(
                      _userRole,
                      style: const TextStyle(color: AppColors.primaryOrange, fontSize: 10, fontWeight: FontWeight.bold)
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernSidebarItem(IconData icon, String title, int index, BuildContext context, {bool isLogout = false}) {
    bool isActive = _selectedIndex == index;
    Color iconAndTextColor = _isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600;

    if (isActive) {
      iconAndTextColor = AppColors.primaryOrange;
    } else if (isLogout) {
      iconAndTextColor = Colors.redAccent;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        onTap: () {
          if (isLogout) {
            _showLogoutConfirmation(context);
          } else {
            _onItemTapped(index);
          }
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: isActive ? AppColors.primaryOrange.withOpacity(0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(icon, size: 22, color: iconAndTextColor),
              const SizedBox(width: 16),
              Text(
                title,
                style: TextStyle(
                  color: isActive ? AppColors.primaryOrange : (_isDarkMode ? Colors.grey.shade300 : Colors.grey.shade800),
                  fontWeight: isActive ? FontWeight.bold : FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- LOGOUT ALERT DIALOG ---
  void _showLogoutConfirmation(BuildContext context) {
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.pop(context);
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: Colors.redAccent),
            SizedBox(width: 10),
            Text("Logout", style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text("Are you sure you want to log out of your session?", style: TextStyle(fontSize: 15)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel", style: TextStyle(color: Colors.blueGrey, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await ApiClient.clearSession();
              if (!mounted) return;
              Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => const LoginPage()), (Route<dynamic> route) => false);
            },
            child: const Text("Logout", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.pop(context);
    }
  }

  // --- DYNAMIC HEADER ---
  // --- DYNAMIC HEADER (DARK MODE FIXED) ---
  Widget _buildHeader(bool isMobile, BuildContext context) {
    return Container(
      height: 70,
      decoration: BoxDecoration(
        // 🔥 FIX: Directly applying dark/light color based on state
        color: _isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          if (isMobile)
            IconButton(icon: Icon(Icons.menu, color: _isDarkMode ? Colors.white : Colors.black), onPressed: () => _scaffoldKey.currentState?.openDrawer()),
          if (!isMobile)
            Text(_getHeaderTitle(), style: TextStyle(color: _isDarkMode ? Colors.grey.shade400 : Colors.grey, fontSize: 13, fontWeight: FontWeight.bold)),
          const Spacer(),
          IconButton(
            tooltip: "Switch Mode",
            icon: Icon(_isDarkMode ? Icons.light_mode_rounded : Icons.dark_mode_outlined, color: _isDarkMode ? Colors.amber : Colors.grey),
            onPressed: () => setState(() => _isDarkMode = !_isDarkMode),
          ),
          const SizedBox(width: 15),
          Icon(Icons.notifications_none_rounded, color: _isDarkMode ? Colors.grey.shade400 : Colors.grey),
          const SizedBox(width: 15),
          Row(
            children: [
              CircleAvatar(
                  backgroundColor: AppColors.primaryOrange,
                  radius: 18,
                  child: Text(_userInitials, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))
              ),
              if (!isMobile) ...[
                const SizedBox(width: 12),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_userName, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: _isDarkMode ? Colors.white : Colors.black87)),
                    Text(_userRole, style: TextStyle(color: _isDarkMode ? Colors.grey.shade400 : Colors.grey, fontSize: 11)),
                  ],
                ),
                const SizedBox(width: 8),
                Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _isDarkMode ? Colors.grey.shade400 : Colors.grey),
              ]
            ],
          ),
        ],
      ),
    );
  }

  String _getHeaderTitle() {
    switch (_selectedIndex) {
      case 0: return "Home > Dashboard";
      case 1: return "Home > Drivers";
      case 2: return "Home > Vehicles";
      case 3: return "Home > Routes";
      case 4: return "Home > Live Tracking";
      case 5: return "Home > Duty Logs";
      default: return "Home";
    }
  }

  Widget _menuLabel(String text, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 30, bottom: 8, top: 10),
      child: Text(
          text,
          style: TextStyle(
              color: _isDarkMode ? Colors.grey.shade500 : Colors.grey.shade400,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2
          )
      ),
    );
  }
}