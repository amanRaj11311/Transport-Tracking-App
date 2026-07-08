import 'dart:async';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart'; // Add this to pubspec.yaml if not present: flutter pub add intl
import '../../core/constants/app_colors.dart';
import '../../api/api.dart';
import '../../api//api_constants.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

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
  // --- FETCH DYNAMIC API DATA (FIXED & ISOLATED) ---
  // --- FETCH DYNAMIC API DATA (FIXED & ISOLATED) ---
  Future<void> _fetchDashboardData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    print("🚀 [DASHBOARD] Starting parallel data fetch...");

    // 🔥 CRITICAL FAIL-SAFE: Force the app to read the token from the device's hard drive.
    // This perfectly bypasses the Dart memory/import bug!
    await ApiClient.initSession();

    // 1. FETCH KPI STATS INDEPENDENTLY
    try {
      print("📡 Fetching stats from: ${ApiConstants.statsEndpoint}");
      final statsResponse = await ApiClient.getRequest(ApiConstants.statsEndpoint);
      print("📊 [STATS RESPONSE DATA]: $statsResponse");

      if (mounted && statsResponse != null) {
        setState(() {
          // Flexible parsing: handles both nested response['stats'] or direct root response
          if (statsResponse is Map<String, dynamic>) {
            if (statsResponse.containsKey('stats') && statsResponse['stats'] != null) {
              _stats = statsResponse['stats'];
            } else {
              _stats = statsResponse;
            }
          }
        });
      }
    } catch (e) {
      print("❌ [STATS ERROR]: Failed to fetch KPI statistics. Error: $e");
    }

    // 2. FETCH RECENT DUTY LOGS INDEPENDENTLY
    try {
      print("📡 Fetching duty logs from: ${ApiConstants.dutyLogsEndpoint}");
      final logsResponse = await ApiClient.getRequest("${ApiConstants.dutyLogsEndpoint}?limit=5");
      print("📋 [LOGS RESPONSE DATA]: $logsResponse");

      if (mounted && logsResponse != null) {
        setState(() {
          if (logsResponse is Map<String, dynamic>) {
            _recentLogs = logsResponse['dutyLogs'] ?? logsResponse['data'] ?? [];
          } else if (logsResponse is List) {
            _recentLogs = logsResponse;
          }
        });
      }
    } catch (e) {
      print("❌ [LOGS ERROR]: Failed to fetch duty logs. Error: $e");
    }

    // Finalize loading state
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

  // Helper to format API ISO dates for the table
  String _formatApiDate(String? isoDateString) {
    if (isoDateString == null || isoDateString.isEmpty) return "--";
    try {
      DateTime dt = DateTime.parse(isoDateString).toLocal();
      return DateFormat('M/d/yyyy, h:mm a').format(dt); // Requires 'intl' package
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
        onRefresh: _fetchDashboardData, // Pull to refresh!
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

              // --- SHOW LOADER WHILE FETCHING API ---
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
        const Text("Quick Actions", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.blueGrey)),
        const SizedBox(height: 15),
        Row(
          children: [
            Expanded(child: _actionButton("Add Driver", Icons.person_add, Colors.orange)),
            const SizedBox(width: 15),
            Expanded(child: _actionButton("Add Vehicle", Icons.directions_car, Colors.blue)),
          ],
        )
      ],
    );
  }

  Widget _actionButton(String title, IconData icon, Color color) {
    return InkWell(
      onTap: () {},
      child: Container(
        height: 100,
        decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15, offset: const Offset(0, 5))]),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle), child: Icon(icon, color: color, size: 24)),
            const SizedBox(height: 10),
            Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  // --- DYNAMIC RECENT DUTY ACTIVITY WIDGET ---
  Widget _buildRecentDutyActivity() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15, offset: const Offset(0, 5))]),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.history_toggle_off, color: Colors.blueGrey),
              const SizedBox(width: 10),
              const Text("Recent Duty", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const Spacer(),
              TextButton(onPressed: () {}, child: const Text("View All", style: TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.bold))),
            ],
          ),
          const SizedBox(height: 20),
          _recentLogs.isEmpty
              ? const Padding(padding: EdgeInsets.all(20), child: Center(child: Text("No recent duty logs found", style: TextStyle(color: Colors.grey))))
              : SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingTextStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 12),
              columns: const [
                DataColumn(label: Text('DRIVER')),
                DataColumn(label: Text('CHECK IN')),
                DataColumn(label: Text('CHECK OUT')),
                DataColumn(label: Text('DURATION')),
                DataColumn(label: Text('STATUS')),
              ],
              // Generate rows dynamically from API response
              rows: _recentLogs.map((log) {
                String driver = log['driver']?['driverName'] ?? log['user']?['name'] ?? 'Unknown';
                String checkIn = _formatApiDate(log['checkIn']);
                String checkOut = _formatApiDate(log['checkOut']);
                String duration = log['duration'] ?? '--';
                String status = log['status'] ?? 'Unknown';

                Color statusColor = status.toLowerCase() == 'active' ? Colors.blue : Colors.green;

                return _buildDutyRow(driver, checkIn, checkOut, duration, status, statusColor);
              }).toList(),
            ),
          )
        ],
      ),
    );
  }

  DataRow _buildDutyRow(String driver, String checkIn, String checkOut, String duration, String status, Color statusColor) {
    return DataRow(
      cells: [
        DataCell(Row(children: [
          CircleAvatar(radius: 12, backgroundColor: Colors.grey.shade200, child: const Icon(Icons.person, size: 14, color: Colors.grey)),
          const SizedBox(width: 10),
          Text(driver, style: const TextStyle(fontWeight: FontWeight.bold)),
        ])),
        DataCell(Text(checkIn, style: const TextStyle(color: Colors.blueGrey, fontSize: 13))),
        DataCell(Text(checkOut, style: const TextStyle(color: Colors.blueGrey, fontSize: 13))),
        DataCell(Text(duration, style: const TextStyle(color: Colors.blueGrey, fontSize: 13))),
        DataCell(Text(status.toUpperCase(), style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 13))),
      ],
    );
  }

  // --- REUSABLE SECTION CARD ---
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

  // --- LINE CHART (Still static as backend charts usually require distinct endpoints, but colors match your UI) ---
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

  // --- DYNAMIC DONUT CHART ---
  Widget _buildDonutChart() {
    double active = double.tryParse(_stats['activeVehicles']?.toString() ?? "0") ?? 0;
    double total = double.tryParse(_stats['totalVehicles']?.toString() ?? "0") ?? 0;
    double inactive = total - active;

    // Fallback if data is 0 so chart doesn't break visually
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