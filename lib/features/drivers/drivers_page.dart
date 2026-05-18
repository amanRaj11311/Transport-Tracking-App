import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class DriversPage extends StatefulWidget {
  const DriversPage({super.key});

  @override
  State<DriversPage> createState() => _DriversPageState();
}

class _DriversPageState extends State<DriversPage> {
  final List<Map<String, dynamic>> _drivers = [
    {"id": "01", "name": "Rajesh Kumar", "email": "rajesh@tms.com", "phone": "+91 9876543210", "license": "DL-RJ-2019-001234", "vehicle": "RJ14CA1234", "color": Colors.indigo},
    {"id": "02", "name": "Suresh Patel", "email": "suresh@tms.com", "phone": "+91 9876543211", "license": "DL-GJ-2020-005646", "vehicle": "RJ14CB5678", "color": Colors.pink},
    {"id": "03", "name": "Amit Sharma", "email": "amit@tms.com", "phone": "+91 9876543212", "license": "DL-MH-2018-009111", "vehicle": "RJ14CC9012", "color": Colors.lightBlue},
  ];

  final List<String> _availableVehicles = ["Unassigned", "RJ14CA1234", "RJ14CB5678", "RJ14CC9012", "RJ14CD3456"];

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _licenseController = TextEditingController();

  void _onVehicleAssign(int index, String? newVal) {
    if (newVal == "Unassigned") {
      setState(() => _drivers[index]['vehicle'] = newVal!);
      return;
    }
    // Check if vehicle is already assigned to someone else
    bool alreadyTaken = _drivers.any((d) => d['vehicle'] == newVal);
    String takenBy = _drivers.firstWhere((d) => d['vehicle'] == newVal, orElse: () => {"name": ""})['name'];

    if (alreadyTaken && takenBy != _drivers[index]['name']) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("🚨 Alert: Vehicle $newVal is already assigned to $takenBy"),
          backgroundColor: Colors.redAccent,
        ),
      );
    } else {
      setState(() => _drivers[index]['vehicle'] = newVal!);
    }
  }

  void _showDriverDialog({int? index}) {
    if (index != null) {
      _nameController.text = _drivers[index]['name'];
      _emailController.text = _drivers[index]['email'];
      _phoneController.text = _drivers[index]['phone'];
      _licenseController.text = _drivers[index]['license'];
    } else {
      _nameController.clear(); _emailController.clear(); _phoneController.clear(); _licenseController.clear();
    }

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          width: 450,
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(children: [
                  Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: AppColors.primaryOrange, borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.badge, color: Colors.white)),
                  const SizedBox(width: 15),
                  Text(index == null ? "Add New Driver" : "Edit Driver", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ]),
                const Divider(height: 30),
                _buildField("FULL NAME", "John Doe", _nameController),
                _buildField("EMAIL ADDRESS", "admin@tms.com", _emailController),
                _buildField("PHONE NUMBER", "+91 9999999999", _phoneController),
                _buildField("LICENSE NUMBER", "DL-1234567890", _licenseController),
                const SizedBox(height: 25),
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        if (index == null) {
                          _drivers.add({
                            "id": "0${_drivers.length + 1}",
                            "name": _nameController.text,
                            "email": _emailController.text,
                            "phone": _phoneController.text,
                            "license": _licenseController.text,
                            "vehicle": "Unassigned",
                            "color": Colors.orange
                          });
                        } else {
                          _drivers[index]['name'] = _nameController.text;
                          _drivers[index]['email'] = _emailController.text;
                          _drivers[index]['phone'] = _phoneController.text;
                          _drivers[index]['license'] = _licenseController.text;
                        }
                      });
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryOrange),
                    child: const Text("Save Driver", style: TextStyle(color: Colors.white)),
                  ),
                ])
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isMobile = MediaQuery.of(context).size.width < 900;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Driver Management", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  _buildHeader(),
                  isMobile ? _buildMobileView() : _buildDesktopTable(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const Text("All Drivers", style: TextStyle(fontWeight: FontWeight.bold)),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: () => _showDriverDialog(),
            icon: const Icon(Icons.add, color: Colors.white, size: 18),
            label: const Text("Add Driver", style: TextStyle(color: Colors.white)),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryOrange),
          ),
        ],
      ),
    );
  }

  // --- MOBILE UI (HIGH FIDELITY) ---
  Widget _buildMobileView() {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _drivers.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final d = _drivers[index];
        bool isDark = Theme.of(context).brightness == Brightness.dark;
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(backgroundColor: d['color'], radius: 20, child: Text(d['name'][0], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(d['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      Text(d['email'], style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    ]),
                  ),
                  _actionIcon(Icons.edit_note, Colors.blueGrey, () => _showDriverDialog(index: index)),
                  _actionIcon(Icons.delete_outline, Colors.blueGrey, () => setState(() => _drivers.removeAt(index))),
                ],
              ),
              const SizedBox(height: 12),
              Row(children: [
                const Icon(Icons.phone_outlined, size: 14, color: Colors.grey),
                const SizedBox(width: 5),
                Text(d['phone'], style: const TextStyle(fontSize: 12)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.deepPurple.withOpacity(0.05), borderRadius: BorderRadius.circular(6)),
                  child: Text(d['license'], style: const TextStyle(color: Colors.deepPurple, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
              ]),
              const SizedBox(height: 12),
              const Text("ASSIGNED VEHICLE", style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF2C2C2C) : const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: d['vehicle'],
                    isExpanded: true,
                    icon: const Icon(Icons.arrow_drop_down, color: Colors.green),
                    items: _availableVehicles.map((v) => DropdownMenuItem(value: v, child: Text(v, style: const TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold)))).toList(),
                    onChanged: (val) => _onVehicleAssign(index, val),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- DESKTOP VIEW ---
  Widget _buildDesktopTable() {
    return Table(
      columnWidths: const {0: FixedColumnWidth(50), 1: FlexColumnWidth(2.5), 5: FixedColumnWidth(120)},
      children: [
        _tableHeader(),
        ...List.generate(_drivers.length, (index) => _tableRow(index)),
      ],
    );
  }

  TableRow _tableHeader() => TableRow(
      decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Colors.white.withOpacity(0.05) : const Color(0xFFF8F9FB)),
      children: ['#', 'DRIVER', 'PHONE', 'LICENSE NO.', 'ASSIGNED VEHICLE', 'ACTIONS'].map((t) => Padding(padding: const EdgeInsets.all(15), child: Text(t, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.blueGrey)))).toList());

  TableRow _tableRow(int index) {
    final d = _drivers[index];
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    return TableRow(children: [
      Padding(padding: const EdgeInsets.all(20), child: Text(d['id'])),
      Padding(padding: const EdgeInsets.all(10), child: Row(children: [CircleAvatar(backgroundColor: d['color'], radius: 16, child: Text(d['name'][0], style: const TextStyle(color: Colors.white, fontSize: 12))), const SizedBox(width: 10), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(d['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)), Text(d['email'], style: const TextStyle(color: Colors.grey, fontSize: 10))])])),
      Padding(padding: const EdgeInsets.all(20), child: Text(d['phone'], style: const TextStyle(fontSize: 12))),
      Padding(padding: const EdgeInsets.all(15), child: Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: Colors.deepPurple.withOpacity(0.05), borderRadius: BorderRadius.circular(6)), child: Text(d['license'], style: const TextStyle(color: Colors.deepPurple, fontSize: 10, fontWeight: FontWeight.bold)))),
      Padding(padding: const EdgeInsets.all(12), child: Container(padding: const EdgeInsets.symmetric(horizontal: 8), decoration: BoxDecoration(color: isDark ? const Color(0xFF2C2C2C) : const Color(0xFFE8F5E9), borderRadius: BorderRadius.circular(20)), child: DropdownButtonHideUnderline(child: DropdownButton<String>(value: d['vehicle'], isExpanded: true, items: _availableVehicles.map((v) => DropdownMenuItem(value: v, child: Text(v, style: const TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.bold)))).toList(), onChanged: (val) => _onVehicleAssign(index, val))))),
      Padding(padding: const EdgeInsets.all(10), child: Row(children: [_actionIcon(Icons.edit_note, Colors.blueGrey, () => _showDriverDialog(index: index)), _actionIcon(Icons.delete_outline, Colors.blueGrey, () => setState(() => _drivers.removeAt(index)))]))
    ]);
  }

  Widget _actionIcon(IconData icon, Color color, VoidCallback onTap) => Container(margin: const EdgeInsets.only(right: 4), decoration: BoxDecoration(color: Colors.grey.withOpacity(0.1), borderRadius: BorderRadius.circular(6)), child: IconButton(icon: Icon(icon, color: color, size: 18), onPressed: onTap));

  Widget _buildField(String label, String hint, TextEditingController ctrl) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(padding: const EdgeInsets.only(top: 15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
      const SizedBox(height: 8),
      TextField(controller: ctrl, style: TextStyle(color: isDark ? Colors.white : Colors.black), decoration: InputDecoration(hintText: hint, filled: true, fillColor: isDark ? const Color(0xFF2C2C2C) : const Color(0xFFF3F6FF), border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none))),
    ]));
  }
}