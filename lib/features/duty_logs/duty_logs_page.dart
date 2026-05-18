import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class DutyLogsPage extends StatefulWidget {
  const DutyLogsPage({super.key});

  @override
  State<DutyLogsPage> createState() => _DutyLogsPageState();
}

class _DutyLogsPageState extends State<DutyLogsPage> {
  // Exact mock data matching your image_f072c3.png
  final List<Map<String, dynamic>> _logs = [
    {"id": "1", "name": "Deepak Verma", "email": "deepak@tms.com", "checkIn": "10/03/2026, 08:24:00", "checkOut": "10/03/2026, 18:00:34", "hours": "9.50 hrs", "status": "Completed", "color": Colors.deepPurpleAccent},
    {"id": "2", "name": "Deepak Verma", "email": "deepak@tms.com", "checkIn": "09/03/2026, 08:15:00", "checkOut": "09/03/2026, 17:14:24", "hours": "8.00 hrs", "status": "Completed", "color": Colors.deepPurpleAccent},
    {"id": "3", "name": "Deepak Verma", "email": "deepak@tms.com", "checkIn": "12/03/2026, 07:03:00", "checkOut": "12/03/2026, 11:49:19", "hours": "4.75 hrs", "status": "Completed", "color": Colors.deepPurpleAccent},
    {"id": "4", "name": "Deepak Verma", "email": "deepak@tms.com", "checkIn": "11/03/2026, 08:46:00", "checkOut": "11/03/2026, 18:43:21", "hours": "10.00 hrs", "status": "Completed", "color": Colors.deepPurpleAccent},
    {"id": "5", "name": "Deepak Verma", "email": "deepak@tms.com", "checkIn": "07/03/2026, 07:43:00", "checkOut": "07/03/2026, 14:48:25", "hours": "7.00 hrs", "status": "Completed", "color": Colors.deepPurpleAccent},
    {"id": "6", "name": "Deepak Verma", "email": "deepak@tms.com", "checkIn": "08/03/2026, 07:47:00", "checkOut": "08/03/2026, 16:22:22", "hours": "8.50 hrs", "status": "Completed", "color": Colors.deepPurpleAccent},
    {"id": "7", "name": "Deepak Verma", "email": "deepak@tms.com", "checkIn": "06/03/2026, 07:33:00", "checkOut": "06/03/2026, 14:25:29", "hours": "6.80 hrs", "status": "Completed", "color": Colors.deepPurpleAccent},
  ];

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    bool isMobile = MediaQuery.of(context).size.width < 1000;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Duty Logs", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          const Text("48 total records", style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 30),
          Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20)],
            ),
            child: Column(
              children: [
                _buildTopBar(),
                isMobile ? _buildMobileList() : _buildDesktopTable(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- HEADER ROW ---
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          const Icon(Icons.history, color: AppColors.primaryOrange),
          const SizedBox(width: 10),
          const Text("All Duty Records", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const Spacer(),
          // Custom Date Filter (Optional UI element to make it look pro)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: Colors.grey.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
            child: const Row(
              children: [
                Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                SizedBox(width: 8),
                Text("This Month", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                SizedBox(width: 8),
                Icon(Icons.arrow_drop_down, size: 16, color: Colors.grey),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- DESKTOP TABLE VIEW ---
  Widget _buildDesktopTable() {
    return Table(
      columnWidths: const {
        0: FixedColumnWidth(60),
        1: FlexColumnWidth(2.5),
        2: FlexColumnWidth(2),
        3: FlexColumnWidth(2),
        4: FlexColumnWidth(1.2),
        5: FixedColumnWidth(120),
      },
      children: [
        _tableHeader(),
        ...List.generate(_logs.length, (index) => _tableRow(index)),
      ],
    );
  }

  TableRow _tableHeader() {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    return TableRow(
      decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.03) : const Color(0xFFF8F9FB)),
      children: ['#', 'DRIVER', 'CHECK IN', 'CHECK OUT', 'TOTAL HOURS', 'STATUS']
          .map((t) => Padding(
        padding: const EdgeInsets.all(20),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.blueGrey)),
      ))
          .toList(),
    );
  }

  TableRow _tableRow(int index) {
    final log = _logs[index];

    return TableRow(
      children: [
        // ID
        Padding(padding: const EdgeInsets.all(20), child: Text(log['id'], style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold))),

        // DRIVER PROFILE
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: log['color'],
                radius: 18,
                child: Text(log['name'][0], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(log['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  Text(log['email'], style: const TextStyle(color: Colors.grey, fontSize: 11)),
                ],
              ),
            ],
          ),
        ),

        // CHECK IN (Green)
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              const Icon(Icons.login, size: 14, color: Colors.green),
              const SizedBox(width: 6),
              Text(log['checkIn'], style: const TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
        ),

        // CHECK OUT (Red)
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              const Icon(Icons.logout, size: 14, color: Colors.redAccent),
              const SizedBox(width: 6),
              Text(log['checkOut'], style: const TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
        ),

        // TOTAL HOURS
        Padding(
          padding: const EdgeInsets.all(20),
          child: Text(log['hours'], style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold)),
        ),

        // STATUS BADGE
        Padding(
          padding: const EdgeInsets.all(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle, size: 14, color: Colors.green),
                const SizedBox(width: 5),
                Text(log['status'], style: const TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // --- MOBILE LIST VIEW (CARD FORMAT) ---
  Widget _buildMobileList() {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _logs.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final log = _logs[index];
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Driver & Status
              Row(
                children: [
                  CircleAvatar(backgroundColor: log['color'], radius: 16, child: Text(log['name'][0], style: const TextStyle(color: Colors.white, fontSize: 12))),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(log['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        Text(log['email'], style: const TextStyle(color: Colors.grey, fontSize: 11)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                    child: Text(log['status'], style: const TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Check In & Check Out
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("CHECK IN", style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.login, size: 12, color: Colors.green),
                          const SizedBox(width: 4),
                          Text(log['checkIn'], style: const TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text("CHECK OUT", style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.logout, size: 12, color: Colors.redAccent),
                          const SizedBox(width: 4),
                          Text(log['checkOut'], style: const TextStyle(color: Colors.redAccent, fontSize: 11, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Total Hours
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Text("TOTAL HOURS: ", style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
                  Text(log['hours'], style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}