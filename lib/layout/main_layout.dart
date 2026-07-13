import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/dashboard/dashboard_page.dart';
import '../features/drivers/driver_dashboard.dart';
import '../features/drivers/drivers_page.dart';
import '../features/vehicles/vehicles_page.dart';
import '../features/routes/routes_page.dart';
import '../features/duty_logs/duty_logs_page.dart';
import '../features/live_tracking/live_tracking_page.dart';

import '../core/constants/app_colors.dart';
import '../features/auth/login_page.dart';
import '../api/api.dart';

class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _NavItem {
  final String section;
  final String title;
  final IconData icon;
  final Widget page;

  const _NavItem({
    required this.section,
    required this.title,
    required this.icon,
    required this.page,
  });
}

class _MainLayoutState extends State<MainLayout> {
  int _selectedIndex = 0;
  bool _isDarkMode = false;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  String _userName = "Loading...";
  String _userEmail = "";
  String _userRole = "driver";
  String _userInitials = "U";

  Timer? _timer;
  String _currentDate = "";
  String _currentTime = "";

  String get _normalizedRole => _userRole.toLowerCase().trim();

  bool get _isAdmin {
    return _normalizedRole == "admin" ||
        _normalizedRole == "super admin" ||
        _normalizedRole == "superadmin";
  }

  bool get _isDriver => _normalizedRole == "driver";

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _updateTime();

    _timer = Timer.periodic(
      const Duration(seconds: 1),
          (_) => _updateTime(),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();

    final name = (prefs.getString('userName') ??
        prefs.getString('user_name') ??
        "User")
        .toString();

    final email = (prefs.getString('userEmail') ??
        prefs.getString('user_email') ??
        "")
        .toString();

    final role = (prefs.getString('userRole') ??
        prefs.getString('user_role') ??
        prefs.getString('role') ??
        "driver")
        .toString()
        .trim();

    String initials = "U";

    if (name.trim().isNotEmpty) {
      final parts = name.trim().split(RegExp(r'\s+'));

      if (parts.length > 1) {
        initials = "${parts[0][0]}${parts[1][0]}".toUpperCase();
      } else {
        initials = parts[0][0].toUpperCase();
      }
    }

    if (!mounted) return;

    setState(() {
      _userName = name;
      _userEmail = email;
      _userRole = role;
      _userInitials = initials;

      if (_selectedIndex >= _menuItems.length) {
        _selectedIndex = 0;
      }
    });
  }

  void _updateTime() {
    if (!mounted) return;

    final now = DateTime.now();

    setState(() {
      _currentDate = DateFormat('dd MMMM yyyy').format(now);
      _currentTime = DateFormat('h:mm:ss a').format(now);
    });
  }

  List<_NavItem> get _menuItems {
    if (_isAdmin) {
      return [
        _NavItem(
          section: "MAIN",
          title: "Dashboard",
          icon: Icons.dashboard_rounded,
          page: DashboardPage(
            onNavigate: (index) {
              setState(() {
                _selectedIndex = index;
              });
            },
          ),
        ),
        const _NavItem(
          section: "MANAGEMENT",
          title: "Drivers",
          icon: Icons.people_alt_outlined,
          page: DriversPage(),
        ),
        const _NavItem(
          section: "MANAGEMENT",
          title: "Vehicles",
          icon: Icons.directions_bus_filled_outlined,
          page: VehiclesPage(),
        ),
        const _NavItem(
          section: "MANAGEMENT",
          title: "Routes",
          icon: Icons.alt_route_outlined,
          page: RoutesPage(),
        ),
        const _NavItem(
          section: "OPERATIONS",
          title: "Live Tracking",
          icon: Icons.location_on_outlined,
          page: LiveTrackingPage(),
        ),
        const _NavItem(
          section: "OPERATIONS",
          title: "Duty Logs",
          icon: Icons.history_rounded,
          page: DutyLogsPage(),
        ),
      ];
    }

    return const [
      _NavItem(
        section: "MAIN",
        title: "My Duty Dashboard",
        icon: Icons.dashboard_rounded,
        page: DriverDashboardPage(),
      ),
      _NavItem(
        section: "OPERATIONS & INFO",
        title: "Duty Logs",
        icon: Icons.receipt_long_rounded,
        page: DutyLogsPage(),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 1000;

    final themeData = _isDarkMode
        ? ThemeData.dark().copyWith(
      scaffoldBackgroundColor: const Color(0xFF121212),
      cardColor: const Color(0xFF1E1E1E),
    )
        : ThemeData.light().copyWith(
      scaffoldBackgroundColor: const Color(0xFFF4F7FE),
      cardColor: Colors.white,
    );

    final scaffoldBg =
    _isDarkMode ? const Color(0xFF121212) : const Color(0xFFF4F7FE);

    return Theme(
      data: themeData,
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: scaffoldBg,
        drawer: isMobile
            ? Drawer(
          backgroundColor: Colors.transparent, // 🔥 For floating effect
          elevation: 0,
          width: 300,
          child: _sidebarContent(context),
        )
            : null,
        body: SafeArea(
          child: Row(
            children: [
              if (!isMobile)
                SizedBox(
                  width: 300,
                  child: _sidebarContent(context),
                ),
              Expanded(
                child: Column(
                  children: [
                    _buildHeader(isMobile, context),
                    Expanded(
                      child: IndexedStack(
                        index: _selectedIndex,
                        children: _menuItems.map((item) => item.page).toList(),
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

  // 🔥 NEW MODERN FLOATING DRAWER STYLE
  Widget _sidebarContent(BuildContext context) {
    final isDark = _isDarkMode;
    final bgColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final borderColor = isDark ? Colors.white12 : Colors.grey.shade200;

    // TicketDesk Style Navy Blue Header
    final headerBgColor = isDark ? const Color(0xFF121212) : const Color(0xFF1E293B);

    bool isAndroid = Theme.of(context).platform == TargetPlatform.android;

    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topLeft,
        child: Container(
          margin: EdgeInsets.only(
            top: isAndroid ? 10 : 20,
            bottom: 20,
            right: 10,
            left: 10,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 15,
                offset: const Offset(0, 10),
              )
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // --- HEADER SECTION ---
              Container(
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
                decoration: BoxDecoration(
                  color: headerBgColor,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primaryOrange, // Kept Orange to match your app
                      ),
                      child: Center(
                        child: Text(
                          _userInitials,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _userName,
                            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              _userRole.toUpperCase(),
                              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 0.5),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          )
                        ],
                      ),
                    )
                  ],
                ),
              ),

              // --- MENU BODY ---
              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: _buildSidebarMenuItems(context),
                  ),
                ),
              ),

              // --- FOOTER SECTION (LOGOUT) ---
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: borderColor)),
                ),
                child: InkWell(
                  onTap: () => _showLogoutConfirmation(context),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF450A0A) : const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.logout_rounded, color: Color(0xFFEF4444), size: 20),
                        SizedBox(width: 8),
                        Text("Log Out", style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.w800, fontSize: 14)),
                      ],
                    ),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildSidebarMenuItems(BuildContext context) {
    final widgets = <Widget>[];
    String? lastSection;

    for (int i = 0; i < _menuItems.length; i++) {
      final item = _menuItems[i];

      if (item.section != lastSection) {
        widgets.add(_buildSectionLabel(item.section, _isDarkMode));
        lastSection = item.section;
      }

      widgets.add(
        _buildSidebarItem(
          icon: item.icon,
          title: item.title,
          index: i,
          isDark: _isDarkMode,
        ),
      );
    }

    return widgets;
  }

  // 🔥 STYLED SECTION LABEL
  Widget _buildSectionLabel(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 20, bottom: 8, top: 16),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: isDark ? Colors.white54 : Colors.grey,
        ),
      ),
    );
  }

  // 🔥 STYLED MENU ITEM
  Widget _buildSidebarItem({
    required IconData icon,
    required String title,
    required int index,
    required bool isDark,
  }) {
    final isActive = _selectedIndex == index;
    final activeTextColor = AppColors.primaryOrange;
    final inactiveTextColor = isDark ? Colors.white : Colors.black87;
    final activeBg = isDark ? AppColors.primaryOrange.withOpacity(0.15) : AppColors.primaryOrange.withOpacity(0.1);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: InkWell(
        onTap: () {
          _onItemTapped(index);
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isActive ? activeBg : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 22,
                color: isActive ? activeTextColor : (isDark ? Colors.white54 : Colors.grey.shade500),
              ),
              const SizedBox(width: 16),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                  color: isActive ? activeTextColor : inactiveTextColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- HEADER (Top App Bar) ---
  Widget _buildHeader(bool isMobile, BuildContext context) {
    return Container(
      height: 70,
      decoration: BoxDecoration(
        color: _isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(_isDarkMode ? 0.18 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          if (isMobile)
            IconButton(
              icon: Icon(
                Icons.menu,
                color: _isDarkMode ? Colors.white : Colors.black87,
              ),
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            ),
          if (!isMobile)
            Text(
              _getHeaderTitle(),
              style: TextStyle(
                color: _isDarkMode ? Colors.grey.shade400 : Colors.grey,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          if (!isMobile && _isDriver) ...[
            const SizedBox(width: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: _isDarkMode ? Colors.white10 : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _currentDate,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _isDarkMode ? Colors.white70 : Colors.black87,
                  fontSize: 13,
                ),
              ),
            ),
          ],
          const Spacer(),
          if (_isDriver)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primaryOrange,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _currentTime,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          const SizedBox(width: 14),
          _buildAvatarMenu(),
        ],
      ),
    );
  }

  String _getHeaderTitle() {
    if (_selectedIndex < 0 || _selectedIndex >= _menuItems.length) {
      return "Home";
    }

    final title = _menuItems[_selectedIndex].title;

    if (_isDriver) {
      return "Driver > $title";
    }

    return "Home > $title";
  }

  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);

    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.pop(context);
    }
  }

  // --- AVATAR MENU IN TOP BAR ---
  Widget _buildAvatarMenu() {
    return PopupMenuButton<String>(
      offset: const Offset(0, 48),
      constraints: const BoxConstraints(
        minWidth: 210,
        maxWidth: 220,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      color: _isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
      elevation: 8,
      onSelected: (value) {
        if (value == "theme") {
          setState(() => _isDarkMode = !_isDarkMode);
        } else if (value == "logout") {
          _showLogoutConfirmation(context);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          enabled: false,
          padding: EdgeInsets.zero,
          child: Container(
            width: 260,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.primaryOrange,
                  child: Text(
                    _userInitials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _userName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _isDarkMode ? Colors.white : Colors.black87,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _userEmail.isEmpty ? _userRole : _userEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        PopupMenuItem<String>(
          enabled: false,
          height: 1,
          padding: EdgeInsets.zero,
          child: Divider(
            height: 1,
            color: _isDarkMode ? Colors.white10 : Colors.grey.shade200,
          ),
        ),
        PopupMenuItem<String>(
          value: "theme",
          child: Row(
            children: [
              Icon(
                _isDarkMode ? Icons.light_mode_rounded : Icons.dark_mode_outlined,
                color: _isDarkMode ? Colors.amber : Colors.blueGrey,
                size: 22,
              ),
              const SizedBox(width: 12),
              Text(
                _isDarkMode ? "Light Mode" : "Dark Mode",
                style: TextStyle(
                  color: _isDarkMode ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: "logout",
          child: const Row(
            children: [
              Icon(
                Icons.logout_rounded,
                color: Colors.redAccent,
                size: 22,
              ),
              SizedBox(width: 12),
              Text(
                "Logout",
                style: TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.primaryOrange,
            radius: 19,
            child: Text(
              _userInitials,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 18,
            color: _isDarkMode ? Colors.grey.shade300 : Colors.grey.shade600,
          ),
        ],
      ),
    );
  }

  void _showLogoutConfirmation(BuildContext context) {
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.pop(context);
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: Colors.redAccent),
            SizedBox(width: 10),
            Text(
              "Logout",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Text(
          "Are you sure you want to log out?",
          style: TextStyle(
            fontSize: 15,
            color: _isDarkMode ? Colors.white70 : Colors.black87,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              "Cancel",
              style: TextStyle(
                color: _isDarkMode ? Colors.grey.shade300 : Colors.blueGrey,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await ApiClient.clearSession();
              if (!mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
                    (Route<dynamic> route) => false,
              );
            },
            child: const Text(
              "Logout",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}