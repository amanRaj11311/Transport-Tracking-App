import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../auth/login_page.dart'; // Logout ke liye import

class DriverDashboard extends StatefulWidget {
  const DriverDashboard({super.key});

  @override
  State<DriverDashboard> createState() => _DriverDashboardState();
}

class _DriverDashboardState extends State<DriverDashboard> {
  bool isCheckedIn = false;
  bool isLocationSharing = false;

  final List<Map<String, dynamic>> _history = [
    {"id": "01", "checkIn": "Today, 08:30 AM", "checkOut": "Active", "duration": "3.5 hrs", "status": "In Progress"},
    {"id": "02", "checkIn": "Yesterday, 07:23 AM", "checkOut": "Yesterday, 11:26 AM", "duration": "4.0 hrs", "status": "Completed"},
  ];

  // Dynamic Date Function
  String getFormattedDate() {
    final now = DateTime.now();
    final weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return "${weekdays[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}, ${now.year}";
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF4F7FC),
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black87),
        title: Text("Driver Portal", style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.notifications_none), onPressed: () {}),
          const SizedBox(width: 8),
        ],
      ),
      // --- DRIVER SPECIFIC DRAWER ---
      drawer: Drawer(
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        child: Column(
          children: [
            UserAccountsDrawerHeader(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [AppColors.primaryOrange, Colors.deepOrangeAccent]),
              ),
              currentAccountPicture: const CircleAvatar(
                backgroundColor: Colors.white,
                child: Text("RK", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.primaryOrange)),
              ),
              accountName: const Text("Rajesh Kumar", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              accountEmail: const Text("Vehicle: RJ14 CA 1234"),
            ),
            ListTile(
              leading: const Icon(Icons.dashboard_outlined),
              title: const Text("Dashboard"),
              onTap: () => Navigator.pop(context),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.redAccent),
              title: const Text("Logout", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
              onTap: () {
                // Logout Logic
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginPage()),
                      (Route<dynamic> route) => false,
                );
              },
            ),
          ],
        ),
      ),
      // --- MAIN BODY ---
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Welcome back, Rajesh", style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(getFormattedDate(), style: const TextStyle(color: Colors.grey, fontSize: 14)),
            const SizedBox(height: 30),

            // Premium Cards (Mobile View)
            _buildDutyCard(isDark),
            const SizedBox(height: 20),
            _buildLocationCard(isDark),
            const SizedBox(height: 20),
            _buildHoursCard(isDark),

            const SizedBox(height: 30),

            // Duty History
            const Text("Recent Duty History", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 16),
            _buildMobileList(isDark),
          ],
        ),
      ),
    );
  }

  // --- PREMIUM DUTY CARD ---
  Widget _buildDutyCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF252525) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: isCheckedIn ? Colors.green.withOpacity(0.1) : Colors.black.withOpacity(0.05), blurRadius: 20, spreadRadius: 5)],
        border: Border.all(color: isCheckedIn ? Colors.green.withOpacity(0.3) : Colors.transparent, width: 2),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isCheckedIn ? Colors.green.withOpacity(0.15) : Colors.grey.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(isCheckedIn ? Icons.check_circle : Icons.power_settings_new, color: isCheckedIn ? Colors.green : Colors.grey, size: 40),
          ),
          const SizedBox(height: 16),
          Text("Duty Status", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(color: isCheckedIn ? Colors.green.withOpacity(0.1) : Colors.redAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
            child: Text(isCheckedIn ? "ON DUTY" : "OFF DUTY", style: TextStyle(color: isCheckedIn ? Colors.green : Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 24),
          InkWell(
            onTap: () {
              setState(() {
                isCheckedIn = !isCheckedIn;
                if (!isCheckedIn) isLocationSharing = false;
              });
            },
            child: Container(
              width: double.infinity,
              height: 55,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: isCheckedIn ? [Colors.redAccent, Colors.red] : [AppColors.primaryOrange, Colors.deepOrangeAccent]),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: (isCheckedIn ? Colors.red : AppColors.primaryOrange).withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(isCheckedIn ? Icons.logout : Icons.login, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(isCheckedIn ? "Swipe to Check Out" : "Check In for Duty", style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- LIVE LOCATION CARD ---
  Widget _buildLocationCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: isDark ? const Color(0xFF252525) : Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15)]),
      child: Column(
        children: [
          Icon(Icons.share_location, color: isLocationSharing ? Colors.blueAccent : Colors.grey, size: 36),
          const SizedBox(height: 12),
          const Text("Live Location Tracking", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          Text(isLocationSharing ? "Your location is being shared with Admin" : (isCheckedIn ? "Ready to share location" : "Check in to share location"), textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: isCheckedIn ? () => setState(() => isLocationSharing = !isLocationSharing) : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: isLocationSharing ? Colors.grey[300] : Colors.blueAccent,
              foregroundColor: isLocationSharing ? Colors.black87 : Colors.white,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: Text(isLocationSharing ? "Stop Sharing" : "Start Sharing Location", style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // --- HOURS CARD ---
  Widget _buildHoursCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: isDark ? const Color(0xFF252525) : Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15)]),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Today's Hours", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 4),
              const Text("You are doing great!", style: TextStyle(color: Colors.grey, fontSize: 12)),
            ],
          ),
          const Text("3.5h", style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.cyan)),
        ],
      ),
    );
  }

  // --- HISTORY LIST ---
  Widget _buildMobileList(bool isDark) {
    return ListView.builder(
      shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: _history.length,
      itemBuilder: (context, index) {
        final log = _history[index];
        bool isActive = log['status'] == "In Progress";
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: isDark ? const Color(0xFF252525) : Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: isActive ? Colors.green.withOpacity(0.3) : Colors.transparent)),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(children: [const Icon(Icons.login, size: 14, color: Colors.green), const SizedBox(width: 6), Text(log['checkIn'], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold))]),
                  Text(log['duration'], style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.cyan)),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(children: [const Icon(Icons.logout, size: 14, color: Colors.redAccent), const SizedBox(width: 6), Text(log['checkOut'], style: const TextStyle(fontSize: 13, color: Colors.grey))]),
                  Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: isActive ? Colors.green.withOpacity(0.1) : Colors.grey.withOpacity(0.1), borderRadius: BorderRadius.circular(6)), child: Text(log['status'], style: TextStyle(color: isActive ? Colors.green : Colors.grey, fontSize: 10, fontWeight: FontWeight.bold))),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}