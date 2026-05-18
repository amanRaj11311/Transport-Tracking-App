import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart'; // Make sure to run 'flutter pub add fl_chart'
import '../../core/constants/app_colors.dart';
import 'widgets/stat_card.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    double width = MediaQuery.of(context).size.width;
    int crossAxisCount = width < 600 ? 2 : 4;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Overview",
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const Text(
            "Monitor your fleet operations in real-time",
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 25),

          // --- STAT CARDS GRID ---
          GridView.count(
            crossAxisCount: crossAxisCount,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 15,
            crossAxisSpacing: 15,
            childAspectRatio: width < 600 ? 1.2 : 1.5,
            children: [
              StatCard(
                title: "Total Drivers",
                value: "6",
                subText: "↗ Fleet",
                icon: Icons.badge,
                gradient: AppColors.orangeGradiant,
              ),
              StatCard(
                title: "Total Vehicles",
                value: "6",
                subText: "↗ Active",
                icon: Icons.local_shipping,
                gradient: AppColors.blueGradiant,
              ),
              StatCard(
                title: "Active Routes",
                value: "5",
                subText: "Set up",
                icon: Icons.route,
                gradient: AppColors.greenGradiant,
              ),
              StatCard(
                title: "Duty Logs",
                value: "48",
                subText: "↗ All time",
                icon: Icons.history,
                gradient: AppColors.purpleGradiant,
              ),
            ],
          ),

          const SizedBox(height: 25),

          // --- CHARTS SECTION ---
          Flex(
            direction: width < 900 ? Axis.vertical : Axis.horizontal,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Weekly Trip Activity (Line Chart)
              Expanded(
                flex: width < 900 ? 0 : 2,
                child: _buildSectionCard(
                  "Weekly Trip Activity",
                  320,
                  child: _buildLineChart(),
                ),
              ),

              if (width < 900) const SizedBox(height: 20) else const SizedBox(width: 20),

              // Vehicle Status (Donut Chart)
              Expanded(
                flex: width < 900 ? 0 : 1,
                child: _buildSectionCard(
                  "Vehicle Status",
                  320,
                  child: _buildDonutChart(),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  // --- LINE CHART FOR WEEKLY ACTIVITY ---
  Widget _buildLineChart() {
    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => FlLine(
            color: Colors.grey.shade100,
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              getTitlesWidget: (value, meta) => Text(value.toInt().toString(),
                  style: const TextStyle(color: Colors.grey, fontSize: 10)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                if (value.toInt() >= 0 && value.toInt() < days.length) {
                  return Text(days[value.toInt()], style: const TextStyle(color: Colors.grey, fontSize: 10));
                }
                return const Text('');
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: [
              const FlSpot(0, 120),
              const FlSpot(1, 210),
              const FlSpot(2, 160),
              const FlSpot(3, 280),
              const FlSpot(4, 190),
              const FlSpot(5, 90),
              const FlSpot(6, 240),
            ],
            isCurved: true,
            color: AppColors.purpleGradiant[0],
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [AppColors.purpleGradiant[0].withOpacity(0.2), Colors.transparent],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- DONUT CHART FOR VEHICLE STATUS ---
  Widget _buildDonutChart() {
    return PieChart(
      PieChartData(
        sectionsSpace: 0,
        centerSpaceRadius: 50,
        sections: [
          PieChartSectionData(
            color: AppColors.blueGradiant[0],
            value: 5,
            title: '',
            radius: 20,
          ),
          PieChartSectionData(
            color: Colors.orange.shade400,
            value: 1,
            title: '',
            radius: 20,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard(String title, double height, {Widget? child}) {
    return Container(
      width: double.infinity,
      height: height,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          if (child != null)
            Expanded(
                child: Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: child
                )
            ),
        ],
      ),
    );
  }
}