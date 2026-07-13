import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../api/api.dart';
import '../../api/api_constants.dart';

class DutyLogsPage extends StatefulWidget {
  const DutyLogsPage({super.key});

  @override
  State<DutyLogsPage> createState() => _DutyLogsPageState();
}

class _DutyLogsPageState extends State<DutyLogsPage> {
  bool _isLoading = true;
  String _errorMessage = '';
  List<dynamic> _logs = [];

  // KPI Stats
  int _totalLogs = 0;
  int _activeDuty = 0;
  int _completedLogs = 0;
  int _incompleteLogs = 0;

  @override
  void initState() {
    super.initState();
    _fetchDutyLogs();
  }

  // --- 1. DYNAMIC API FETCH ---
  // --- 1. DYNAMIC API FETCH (ROLE BASED ENDPOINT) ---
  Future<void> _fetchDutyLogs() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    await ApiClient.initSession();

    try {
      // 🔥 MAGIC FIX: Automatically choose the endpoint based on user role!
      final prefs = await SharedPreferences.getInstance();

      String role = (
          prefs.getString('userRole') ??
              prefs.getString('role') ??
              prefs.getString('user_type') ??
              ''
      ).toLowerCase().trim();

      print("LOGIN ROLE FROM PREFS: $role");

      String endpoint;

      if (role == 'admin') {
        endpoint = "${ApiConstants.dutyLogsEndpoint}";
      } else {
        endpoint = "${ApiConstants.baseUrl}/duty/my-logs";
      }
      final response = await ApiClient.getRequest(endpoint);

      if (mounted && response != null && response['success'] == true) {
        setState(() {
          _logs = response['logs'] ?? response['data'] ?? [];
          _calculateStats();
        });
      }
    } catch (e) {
      print("❌ [DUTY LOGS PAGE ERROR]: $e");
      if (mounted) {
        setState(() => _errorMessage = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- 2. CALCULATE KPI STATS ---
  void _calculateStats() {
    _totalLogs = _logs.length;

    _activeDuty = _logs.where((log) {
      String s = log['status']?.toString().toLowerCase() ?? '';
      return s == 'active';
    }).length;

    _completedLogs = _logs.where((log) {
      String s = log['status']?.toString().toLowerCase() ?? '';
      return s == 'completed';
    }).length;

    _incompleteLogs = _totalLogs - (_activeDuty + _completedLogs);
    if (_incompleteLogs < 0) _incompleteLogs = 0;
  }

  // Helper to format API ISO dates for the UI
  String _formatApiDate(String? isoDateString) {
    if (isoDateString == null || isoDateString.isEmpty || isoDateString == 'null') {
      return "On Duty";
    }
    try {
      DateTime dt = DateTime.parse(isoDateString).toLocal();
      return DateFormat('M/d/yyyy, h:mm a').format(dt);
    } catch (e) {
      return "--";
    }
  }

  @override
  Widget build(BuildContext context) {
    double width = MediaQuery.of(context).size.width;
    bool isMobile = width < 900;
    bool isTablet = width >= 900 && width < 1200;

    // 🔥 THEME CHECK: Check current active theme
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0B0B0B) : const Color(0xFFF6F7FB), // Background handled by global theme
      body: RefreshIndicator(
        onRefresh: _fetchDutyLogs,
        color: AppColors.primaryOrange,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Duty Logs", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
              Text("Review check-ins, check-outs, and total hours worked.", style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey, fontSize: 14)),
              const SizedBox(height: 25),

              if (_errorMessage.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  margin: const EdgeInsets.only(bottom: 25),
                  decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.red.shade200)),
                  child: Column(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red, size: 40),
                      const SizedBox(height: 10),
                      Text("API Error: $_errorMessage", style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                ),

              if (_isLoading)
                const Center(child: Padding(padding: EdgeInsets.all(40.0), child: CircularProgressIndicator(color: AppColors.primaryOrange)))
              else ...[
                // --- KPI CARDS ---
                GridView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: isMobile ? 2 : (isTablet ? 2 : 4),
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    mainAxisExtent: 100,
                  ),
                  children: [
                    _buildStatCard("Total Logs", _totalLogs.toString(), Icons.history_rounded, const [Color(0xFF5E35B1), Color(0xFF3949AB)], isMobile),
                    _buildStatCard("Active Duty", _activeDuty.toString(), Icons.timer, const [Color(0xFF8E24AA), Color(0xFFD81B60)], isMobile),
                    _buildStatCard("Completed", _completedLogs.toString(), Icons.check_circle, const [Color(0xFF2ECC71), Color(0xFF27AE60)], isMobile),
                    _buildStatCard("Incompleted", _incompleteLogs.toString(), Icons.cancel, const [Color(0xFFE74C3C), Color(0xFFC0392B)], isMobile),
                  ],
                ),
                const SizedBox(height: 30),

                // --- LIST HEADER ---
                Row(
                  children: [
                    Icon(Icons.receipt_long, color: isDark ? Colors.grey.shade400 : Colors.blueGrey, size: 22),
                    const SizedBox(width: 10),
                    Text("All Duty Records", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: isDark ? Colors.grey.shade300 : Colors.blueGrey)),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                          color: Theme.of(context).cardColor, // 🔥 DYNAMIC COLOR
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isDark ? Colors.white12 : Colors.grey.shade300)
                      ),
                      child: Text(_totalLogs.toString(), style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.black54)),
                    )
                  ],
                ),
                const SizedBox(height: 20),

                // --- LOG CARDS GRID ---
                _logs.isEmpty
                    ? Center(child: Padding(padding: const EdgeInsets.all(40), child: Text("No duty records found.", style: TextStyle(color: isDark ? Colors.grey.shade500 : Colors.grey))))
                    : GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: isMobile ? 1 : (isTablet ? 2 : 3),
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    mainAxisExtent: 190,
                  ),
                  itemCount: _logs.length,
                  itemBuilder: (context, index) {
                    return _buildDutyLogCard(context, _logs[index]);
                  },
                ),
              ]
            ],
          ),
        ),
      ),
    );
  }

  // --- MODERN NATIVE DUTY LOG CARD ---
  Widget _buildDutyLogCard(BuildContext context, Map<String, dynamic> log) {
    bool isDark = Theme.of(context).brightness == Brightness.dark; // 🔥 THEME CHECK

    String driverName = 'Unknown Driver';
    String driverEmail = '--';

    var driverData = log['driver'];
    if (driverData is Map && driverData['user'] is Map) {
      driverName = driverData['user']['name']?.toString() ?? 'Unknown Driver';
      driverEmail = driverData['user']['email']?.toString() ?? '--';
    }

    String duration = log['totalHours']?.toString() ?? '0';
    if (duration != '0' && !duration.contains('hrs')) {
      duration = "$duration hrs 0 mins";
    } else if (duration == '0') {
      duration = "--";
    }

    String checkIn = _formatApiDate(log['checkIn']?.toString());
    String checkOut = _formatApiDate(log['checkOut']?.toString());
    String status = log['status']?.toString() ?? 'Unknown';

    Color statusColor = Colors.grey;
    if (status.toLowerCase() == 'active') {
      statusColor = Colors.blue;
    } else if (status.toLowerCase() == 'completed') {
      statusColor = Colors.green;
    } else if (status.toLowerCase() == 'incomplete') {
      statusColor = Colors.red;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor, // 🔥 DYNAMIC BACKGROUND
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.04), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Avatar, Name, Email, Status Pill
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: const Color(0xFF5E35B1).withOpacity(0.1),
                    child: Text(driverName.substring(0, 1).toUpperCase(), style: const TextStyle(color: Color(0xFF5E35B1), fontWeight: FontWeight.bold, fontSize: 18)),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 🔥 DYNAMIC TEXT COLOR
                      Text(driverName, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                      Text(driverEmail, style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade500, fontSize: 11, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: statusColor.withOpacity(0.3))),
                child: Text(status.toUpperCase(), style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 10)),
              ),
            ],
          ),

          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: isDark ? Colors.white10 : const Color(0xFFF0F0F0)),
          ),

          // Middle Row: Check In & Check Out Details
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("CHECK IN", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
                    const SizedBox(height: 4),
                    Text(checkIn, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isDark ? Colors.grey.shade300 : Colors.blueGrey)),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("CHECK OUT", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
                    const SizedBox(height: 4),
                    Text(checkOut, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: checkOut == "On Duty" ? Colors.orange : (isDark ? Colors.grey.shade300 : Colors.blueGrey))),
                  ],
                ),
              ),
            ],
          ),

          const Spacer(),

          // Bottom Row: Total Duration Bubble
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            decoration: BoxDecoration(
                color: isDark ? Colors.white10 : Colors.grey.shade50, // 🔥 DYNAMIC DURATION BUBBLE
                borderRadius: BorderRadius.circular(8)
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.access_time_filled, size: 14, color: isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                const SizedBox(width: 6),
                Text("Duration: $duration", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isDark ? Colors.grey.shade200 : Colors.grey.shade800)),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, List<Color> gradientColors, bool isMobile) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: gradientColors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: gradientColors[1].withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 6))],
      ),
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(isMobile ? 8 : 10),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white, size: isMobile ? 18 : 24),
          ),
          SizedBox(width: isMobile ? 8 : 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(value, style: TextStyle(color: Colors.white, fontSize: isMobile ? 20 : 26, fontWeight: FontWeight.bold, height: 1.1)),
                const SizedBox(height: 2),
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: isMobile ? 10 : 12, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}