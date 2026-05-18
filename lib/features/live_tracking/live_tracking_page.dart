import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class LiveTrackingPage extends StatelessWidget {
  const LiveTrackingPage({super.key});

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    bool isMobile = MediaQuery.of(context).size.width < 900;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Live Tracking", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          const Text("Real-time vehicle and driver location monitoring", style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 30),

          // Top Stats Row
          isMobile ? _buildMobileStats(isDark, isMobile) : _buildDesktopStats(isDark, isMobile),
          const SizedBox(height: 24),

          // Active Driver Locations Card
          _buildEmptyStateCard(
            isDark: isDark,
            headerIcon: Icons.location_on,
            headerIconColor: AppColors.primaryOrange,
            headerTitle: "Active Driver Locations",
            headerBadgeText: "0 online",
            headerBadgeColor: Colors.green,
            centerIcon: Icons.location_on,
            centerIconColor: AppColors.primaryOrange,
            centerIconBg: AppColors.primaryOrange.withOpacity(0.1),
            title: "No active tracking data",
            subtitle: "Locations will appear when drivers start\nsharing their position",
          ),
          const SizedBox(height: 24),

          // Map View Card
          _buildEmptyStateCard(
            isDark: isDark,
            headerIcon: Icons.map,
            headerIconColor: AppColors.primaryOrange,
            headerTitle: "Map View",
            headerBadgeText: "Integration Ready",
            headerBadgeColor: AppColors.primaryOrange,
            centerIcon: Icons.map_outlined,
            centerIconColor: Colors.indigoAccent,
            centerIconBg: Colors.indigoAccent.withOpacity(0.1),
            title: "Google Maps / Leaflet.js",
            subtitle: "Plug in your map API key to render live driver positions",
          ),
        ],
      ),
    );
  }

  // --- STATS HEADER (DESKTOP) ---
  Widget _buildDesktopStats(bool isDark, bool isMobile) {
    return Row(
      children: [
        _buildStatCard("0", "Active Drivers", Icons.people, Colors.indigoAccent, isDark, isMobile),
        const SizedBox(width: 16),
        _buildStatCard("Live", "Socket Status", Icons.sensors, Colors.teal, isDark, isMobile),
        const Spacer(),
        _buildConnectionBadge(isDark),
      ],
    );
  }

  // --- STATS HEADER (MOBILE) ---
  Widget _buildMobileStats(bool isDark, bool isMobile) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _buildStatCard("0", "Active Drivers", Icons.people, Colors.indigoAccent, isDark, isMobile)),
            const SizedBox(width: 12), // Reduced spacing for mobile
            Expanded(child: _buildStatCard("Live", "Socket Status", Icons.sensors, Colors.teal, isDark, isMobile)),
          ],
        ),
        const SizedBox(height: 16),
        Align(alignment: Alignment.centerRight, child: _buildConnectionBadge(isDark)),
      ],
    );
  }

  // FIX: Added 'Expanded' to the Column inside so text truncates instead of overflowing
  Widget _buildStatCard(String value, String label, IconData icon, Color iconColor, bool isDark, bool isMobile) {
    return Container(
      // Reduced padding on mobile to give text more room
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 24, vertical: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10)],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: EdgeInsets.all(isMobile ? 8 : 12),
            decoration: BoxDecoration(color: iconColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: iconColor, size: isMobile ? 20 : 24),
          ),
          SizedBox(width: isMobile ? 8 : 16),
          Expanded( // <-- THIS FIXES THE OVERFLOW
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: TextStyle(fontSize: isMobile ? 18 : 20, fontWeight: FontWeight.bold, color: iconColor)),
                Text(
                  label,
                  style: TextStyle(fontSize: isMobile ? 10 : 12, color: Colors.grey, fontWeight: FontWeight.w500),
                  overflow: TextOverflow.ellipsis, // <-- Ensures long text gets "..." instead of crashing
                  maxLines: 1,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectionBadge(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 10, height: 10, decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          const Text("Socket Connected", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }

  // --- REUSABLE EMPTY STATE CARD ---
  Widget _buildEmptyStateCard({
    required bool isDark, required IconData headerIcon, required Color headerIconColor,
    required String headerTitle, required String headerBadgeText, required Color headerBadgeColor,
    required IconData centerIcon, required Color centerIconColor, required Color centerIconBg,
    required String title, required String subtitle,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15)],
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Icon(headerIcon, color: headerIconColor, size: 20),
                const SizedBox(width: 12),
                Text(headerTitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: headerBadgeColor.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                  child: Text(headerBadgeText, style: TextStyle(color: headerBadgeColor, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: isDark ? Colors.white10 : Colors.grey[100]),
          // Body (Empty State)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: centerIconBg, borderRadius: BorderRadius.circular(24)),
                  child: Icon(centerIcon, size: 36, color: centerIconColor),
                ),
                const SizedBox(height: 24),
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, fontSize: 13, height: 1.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}