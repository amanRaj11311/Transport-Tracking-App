import 'package:flutter/material.dart';
import 'package:untitled12/features/duty_logs/duty_logs_page.dart';
import 'package:untitled12/features/live_tracking/live_tracking_page.dart';
import '../core/constants/app_colors.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/drivers/driver_dashboard.dart';
import '../features/drivers/drivers_page.dart';
import '../features/vehicles/vehicles_page.dart';
import '../core/widget/sidebar_item.dart';
import '../features/routes/routes_page.dart';
import '../features/auth/login_page.dart';
import '../features/driver/driver_dashboard.dart';

class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _selectedIndex = 0;
  bool _isDarkMode = false;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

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
              scaffoldBackgroundColor: AppColors.scaffoldBg,
              cardColor: Colors.white,
            ),
      child: Scaffold(
        key: _scaffoldKey,
        drawer: isMobile ? Drawer(width: 280, child: _sidebarContent()) : null,
        body: SafeArea(
          child: Row(
            children: [
              if (!isMobile)
                Container(
                    width: 260,
                    decoration: const BoxDecoration(color: AppColors.sidebarBg),
                    child: _sidebarContent()),
              Expanded(
                child: Builder(builder: (context) {
                  return Column(
                    children: [
                      _buildHeader(isMobile, context),
                      Expanded(
                        child: IndexedStack(
                          index: _selectedIndex,
                          // REMOVED 'const' from children below to fix error
                          children: [
                            const DashboardPage(),
                            const DriversPage(),
                            const VehiclesPage(),
                            const RoutesPage(),
                            const LiveTrackingPage(),
                            const DutyLogsPage()
                          ],
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Sidebar, Logo, Header, and other helper methods remain the same...
  Widget _sidebarContent() {
    return Container(
      color: AppColors.sidebarBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 50),
          _buildSidebarLogo(),
          const SizedBox(height: 30),
          _menuLabel("OVERVIEW"),
          SidebarItem(
              icon: Icons.grid_view_rounded,
              title: "Dashboard",
              isActive: _selectedIndex == 0,
              onTap: () => _onItemTapped(0)),
          const SizedBox(height: 15),
          _menuLabel("MANAGEMENT"),
          SidebarItem(
              icon: Icons.people_alt_outlined,
              title: "Drivers",
              isActive: _selectedIndex == 1,
              onTap: () => _onItemTapped(1)),
          SidebarItem(
              icon: Icons.directions_bus_filled_outlined,
              title: "Vehicles",
              isActive: _selectedIndex == 2,
              onTap: () => _onItemTapped(2)),
          SidebarItem(
              icon: Icons.alt_route_outlined,
              title: "Routes",
              isActive: _selectedIndex == 3,
              onTap: () => _onItemTapped(3)),
          const SizedBox(height: 15),
          _menuLabel("OPERATIONS"),
          SidebarItem(
              icon: Icons.location_on_outlined,
              title: "Live Tracking",
              isActive: _selectedIndex == 4,
              onTap: () => _onItemTapped(4)),
          SidebarItem(
              icon: Icons.history_rounded,
              title: "Duty Logs",
              isActive: _selectedIndex == 5,
              onTap: () => _onItemTapped(5)),
          const Spacer(),
          Divider(
              color: Colors.white.withOpacity(0.1), indent: 20, endIndent: 20),
          SidebarItem(
            icon: Icons.logout_rounded,
            title: "Logout",
            isActive: false,
            onTap: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const LoginPage()),
                (Route<dynamic> route) => false,
              );
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSidebarLogo() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Image.asset(
        'src/assets/images/logo.png',
        width: 220,
        height: 60,
        fit: BoxFit.contain,
        alignment: Alignment.centerLeft,
        filterQuality: FilterQuality.high,
        errorBuilder: (context, error, stackTrace) => const Text(
          "DCS TRANSPORT",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false)
      Navigator.pop(context);
  }

  Widget _buildHeader(bool isMobile, BuildContext context) {
    return Container(
      height: 65,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(bottom: BorderSide(color: Colors.grey.withOpacity(0.1))),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          if (isMobile)
            IconButton(
                icon: const Icon(Icons.menu),
                onPressed: () => _scaffoldKey.currentState?.openDrawer()),
          if (!isMobile)
            Text(_getHeaderTitle(),
                style: const TextStyle(color: Colors.grey, fontSize: 13)),
          const Spacer(),
          IconButton(
            tooltip: "Switch Mode",
            icon: Icon(
                _isDarkMode
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_outlined,
                color: Colors.grey),
            onPressed: () => setState(() => _isDarkMode = !_isDarkMode),
          ),
          const SizedBox(width: 15),
          const Icon(Icons.notifications_none_rounded, color: Colors.grey),
          const SizedBox(width: 15),
          Row(
            children: [
              const CircleAvatar(
                  backgroundColor: AppColors.primaryOrange,
                  radius: 17,
                  child: Text("AU",
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold))),
              if (!isMobile) ...[
                const SizedBox(width: 10),
                const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Admin User",
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13)),
                    Text("Super Admin",
                        style: TextStyle(color: Colors.grey, fontSize: 11)),
                  ],
                ),
                const Icon(Icons.keyboard_arrow_down_rounded,
                    size: 18, color: Colors.grey),
              ]
            ],
          ),
        ],
      ),
    );
  }

  String _getHeaderTitle() {
    switch (_selectedIndex) {
      case 0:
        return "Home > Dashboard";
      case 1:
        return "Home > Drivers";
      case 2:
        return "Home > Vehicles";
      case 3:
        return "Home > Routes";
      case 4:
        return "Home > Live Tracking";
      case 5:
        return "Home > Duty Logs";
      default:
        return "Home";
    }
  }

  Widget _menuLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 24, bottom: 8, top: 10),
      child: Text(text,
          style: TextStyle(
              color: Colors.white.withOpacity(0.5),
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2)),
    );
  }
}
