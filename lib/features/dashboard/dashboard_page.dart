import 'dart:async';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:untitled12/features/drivers/drivers_page.dart';
import 'package:untitled12/features/duty_logs/duty_logs_page.dart';
import 'package:untitled12/features/vehicles/vehicles_page.dart';
import '../../core/constants/app_colors.dart';
import '../../api/api.dart';
import '../../api/api_constants.dart';

class DashboardPage extends StatefulWidget {
  final Function(int)? onNavigate;

  const DashboardPage({
    super.key,
    this.onNavigate,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late Timer _timer;
  DateTime _currentTime = DateTime.now();

  // --- DYNAMIC DATA VARIABLES ---
  bool _isLoading = true;
  Map<String, dynamic> _stats = {};
  List<dynamic> _recentLogs = [];

  @override
  void initState() {
    super.initState();
    // Start Live Clock
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) setState(() => _currentTime = DateTime.now());
    });

    // Fetch API Data
    _fetchDashboardData();
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  // --- FETCH DYNAMIC API DATA ---
  Future<void> _fetchDashboardData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    print("🚀 [DASHBOARD] Starting parallel data fetch...");

    // Force session init to ensure token is present
    await ApiClient.initSession();

    // 1. FETCH KPI STATS
    try {
      print("📡 Fetching stats from: ${ApiConstants.statsEndpoint}");
      final statsResponse = await ApiClient.getRequest(ApiConstants.statsEndpoint);
      if (mounted && statsResponse != null) {
        setState(() {
          if (statsResponse is Map<String, dynamic>) {
            _stats = statsResponse['stats'] ?? statsResponse['data'] ?? statsResponse;
          }
        });
      }
    } catch (e) {
      print("❌ [STATS ERROR]: $e");
    }

    // 2. FETCH RECENT DUTY LOGS (ROLE BASED)
    try {
      final prefs = await SharedPreferences.getInstance();
      String role = (
          prefs.getString('userRole') ??
              prefs.getString('role') ??
              prefs.getString('user_type') ??
              ''
      ).toLowerCase().trim();

      String endpoint;
      if (role == 'admin') {
        endpoint = ApiConstants.dutyLogsEndpoint;
      } else {
        endpoint = "${ApiConstants.baseUrl}/duty/my-logs";
      }

      print("📡 Fetching duty logs for $role from: $endpoint");
      // Request with limit=5 just in case backend supports it
      final logsResponse = await ApiClient.getRequest("$endpoint?limit=5");

      if (mounted && logsResponse != null) {
        setState(() {
          List<dynamic> allFetchedLogs = [];
          if (logsResponse is Map<String, dynamic>) {
            allFetchedLogs = logsResponse['logs'] ?? logsResponse['data'] ?? logsResponse['dutyLogs'] ?? [];
          } else if (logsResponse is List) {
            allFetchedLogs = logsResponse;
          }
          // 🔥 CRITICAL: Strictly ensure only the latest 5 are shown on the dashboard
          _recentLogs = allFetchedLogs.take(5).toList();
        });
      }
    } catch (e) {
      print("❌ [LOGS ERROR]: $e");
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  // Helper to format Live Date
  String _getFormattedDate() {
    const months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
    String day = _currentTime.day.toString().padLeft(2, '0');
    String month = months[_currentTime.month - 1];
    return "$day $month ${_currentTime.year}";
  }

  // Helper to format Live Time
  String _getFormattedTime() {
    int hour = _currentTime.hour;
    String amPm = hour >= 12 ? "PM" : "AM";
    hour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    String min = _currentTime.minute.toString().padLeft(2, '0');
    String sec = _currentTime.second.toString().padLeft(2, '0');
    return "$hour:$min:$sec $amPm";
  }

  // Helper to format API dates (Matched with DutyLogsPage)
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

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        onRefresh: _fetchDashboardData,
        color: AppColors.primaryOrange,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- TOP HEADER ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]),
                    child: Text(_getFormattedDate(), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(color: AppColors.primaryOrange, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: AppColors.primaryOrange.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))]),
                    child: Text(_getFormattedTime(), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                  ),
                ],
              ),
              const SizedBox(height: 25),

              const Text("Overview", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const Text("Monitor your fleet operations in real-time", style: TextStyle(color: Colors.grey, fontSize: 14)),
              const SizedBox(height: 25),

              if (_isLoading)
                const Center(child: Padding(padding: EdgeInsets.all(40.0), child: CircularProgressIndicator(color: AppColors.primaryOrange)))
              else
                Column(
                  children: [
                    // --- DYNAMIC KPI CARDS ---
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
                        _buildStatCard("Total Drivers", _stats['totalDrivers']?.toString() ?? "0", Icons.people, const [Color(0xFF4A90E2), Color(0xFF3F51B5)], isMobile),
                        _buildStatCard("Total Vehicles", _stats['totalVehicles']?.toString() ?? "0", Icons.local_shipping, const [Color(0xFF2ECC71), Color(0xFF27AE60)], isMobile),
                        _buildStatCard("Active Routes", _stats['activeRoutes']?.toString() ?? "0", Icons.alt_route, const [Color(0xFF9B59B6), Color(0xFF8E44AD)], isMobile),
                        _buildStatCard("On Duty", _stats['activeDuty']?.toString() ?? "0", Icons.timer, const [Color(0xFFFF7E5F), Color(0xFFFEB47B)], isMobile),
                      ],
                    ),
                    const SizedBox(height: 25),

                    // --- BENTO BOX LAYOUT ---
                    if (isMobile)
                      Column(
                        children: [
                          _buildSectionCard("Weekly Trip Activity", 350, child: _buildLineChart()),
                          const SizedBox(height: 25),
                          _buildSectionCard("Vehicle Status", 350, child: _buildDonutChart()),
                          const SizedBox(height: 25),
                          _buildQuickActions(),
                          const SizedBox(height: 25),
                          _buildRecentDutyActivity(),
                        ],
                      )
                    else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 2,
                            child: Column(
                              children: [
                                _buildSectionCard("Weekly Trip Activity", 350, child: _buildLineChart(), icon: Icons.trending_up),
                                const SizedBox(height: 25),
                                _buildRecentDutyActivity(),
                              ],
                            ),
                          ),
                          const SizedBox(width: 25),
                          Expanded(
                            flex: 1,
                            child: Column(
                              children: [
                                _buildSectionCard("Vehicle Status", 350, child: _buildDonutChart(), icon: Icons.donut_large),
                                const SizedBox(height: 25),
                                _buildQuickActions(),
                              ],
                            ),
                          ),
                        ],
                      )
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  // --- PREMIUM APP-STYLE STAT CARD WIDGET ---
  Widget _buildStatCard(String title, String value, IconData icon, List<Color> gradientColors, bool isMobile) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: gradientColors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: gradientColors[1].withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 6))
        ],
      ),
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(isMobile ? 8 : 12),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white, size: isMobile ? 20 : 28),
          ),
          SizedBox(width: isMobile ? 10 : 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(value, style: TextStyle(color: Colors.white, fontSize: isMobile ? 22 : 26, fontWeight: FontWeight.bold, height: 1.1)),
                const SizedBox(height: 2),
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: isMobile ? 11 : 13, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- QUICK ACTIONS WIDGET ---
  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Quick Actions",
            style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Colors.blueGrey)),
        const SizedBox(height: 15),
        Row(
          children: [
            Expanded(
              child: _actionButton(
                "Add Driver",
                Icons.person_add,
                Colors.orange,
                () {
                  widget.onNavigate?.call(1);
                },
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: _actionButton(
                "Add Vehicle",
                Icons.directions_car,
                Colors.blue,
                () {
                  widget.onNavigate?.call(2);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _actionButton(
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 100,
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- DYNAMIC RECENT DUTY ACTIVITY (UI Matched with DutyLogsPage) ---
  Widget _buildRecentDutyActivity() {
    double width = MediaQuery.of(context).size.width;
    bool isMobile = width < 900;
    bool isTablet = width >= 900 && width < 1200;
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.history_toggle_off, color: isDark ? Colors.grey.shade400 : Colors.blueGrey, size: 22),
            const SizedBox(width: 10),
            Text("Recent Duty", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: isDark ? Colors.grey.shade300 : Colors.blueGrey)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isDark ? Colors.white12 : Colors.grey.shade300)
              ),
              child: Text(_recentLogs.length.toString(), style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.black54)),
            ),
            const Spacer(),
            TextButton(
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const DutyLogsPage()));
                },
                child: const Text("View All", style: TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.bold))),
          ],
        ),
        const SizedBox(height: 20),
        _recentLogs.isEmpty
            ? Center(child: Padding(padding: const EdgeInsets.all(40), child: Text("No recent duty logs found", style: TextStyle(color: isDark ? Colors.grey.shade500 : Colors.grey))))
            : GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: isMobile ? 1 : 2, // Dashboard uses 2 columns in its layout
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  mainAxisExtent: 190,
                ),
                itemCount: _recentLogs.length,
                itemBuilder: (context, index) {
                  return _buildDutyLogCard(context, _recentLogs[index]);
                },
              ),
      ],
    );
  }

  // --- MODERN NATIVE DUTY LOG CARD (Matched exactly with DutyLogsPage) ---
  Widget _buildDutyLogCard(BuildContext context, Map<String, dynamic> log) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    String driverName = 'Unknown Driver';
    String driverEmail = '--';

    var driverData = log['driver'];
    if (driverData is Map && driverData['user'] is Map) {
      driverName = driverData['user']['name']?.toString() ?? 'Unknown Driver';
      driverEmail = driverData['user']['email']?.toString() ?? '--';
    } else if (log['user'] is Map) {
      driverName = log['user']['name']?.toString() ?? 'Unknown Driver';
      driverEmail = log['user']['email']?.toString() ?? '--';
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
        color: Theme.of(context).cardColor,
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
                    child: Text(driverName.isNotEmpty ? driverName.substring(0, 1).toUpperCase() : 'U', style: const TextStyle(color: Color(0xFF5E35B1), fontWeight: FontWeight.bold, fontSize: 18)),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                color: isDark ? Colors.white10 : Colors.grey.shade50,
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

  Widget _buildSectionCard(String title, double height, {required Widget child, IconData? icon}) {
    return Container(
      width: double.infinity,
      height: height,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15, offset: const Offset(0, 5))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[Icon(icon, color: Colors.orange, size: 20), const SizedBox(width: 8)],
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(child: child),
        ],
      ),
    );
  }

  Widget _buildLineChart() {
    return LineChart(
      LineChartData(
        gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey.shade100, strokeWidth: 1)),
        titlesData: FlTitlesData(
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40, getTitlesWidget: (value, meta) => Text(value.toInt().toString(), style: const TextStyle(color: Colors.grey, fontSize: 11)))),
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (value, meta) {
            const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
            if (value.toInt() >= 0 && value.toInt() < days.length) return Text(days[value.toInt()], style: const TextStyle(color: Colors.grey, fontSize: 11));
            return const Text('');
          })),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: const [FlSpot(0, 140), FlSpot(1, 210), FlSpot(2, 160), FlSpot(3, 280), FlSpot(4, 190), FlSpot(5, 90), FlSpot(6, 240)],
            isCurved: true,
            color: Colors.orange.shade700,
            barWidth: 3,
            dotData: FlDotData(show: true, getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(radius: 4, color: Colors.orange.shade700, strokeWidth: 2, strokeColor: Colors.white)),
            belowBarData: BarAreaData(show: true, gradient: LinearGradient(colors: [Colors.orange.withOpacity(0.2), Colors.transparent], begin: Alignment.topCenter, end: Alignment.bottomCenter)),
          ),
        ],
      ),
    );
  }

  Widget _buildDonutChart() {
    double active = double.tryParse(_stats['activeVehicles']?.toString() ?? "0") ?? 0;
    double total = double.tryParse(_stats['totalVehicles']?.toString() ?? "0") ?? 0;
    double inactive = total - active;

    if (total == 0) inactive = 1;

    return Stack(
      alignment: Alignment.center,
      children: [
        PieChart(
          PieChartData(
            sectionsSpace: 4,
            centerSpaceRadius: 70,
            startDegreeOffset: 270,
            sections: [
              PieChartSectionData(color: Colors.orange.shade400, value: active, title: '', radius: 15),
              PieChartSectionData(color: Colors.grey.shade200, value: inactive, title: '', radius: 15),
            ],
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.circle, color: Colors.orange, size: 12),
            const SizedBox(height: 5),
            RichText(text: TextSpan(children: [
              const TextSpan(text: 'Active  ', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 14)),
              TextSpan(text: active.toInt().toString(), style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 16)),
            ])),
          ],
        )
      ],
    );
  }
}
