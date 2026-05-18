import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
class GlobalData {
  static List<Map<String, dynamic>> vehicles = [
    {"id": "01", "vId": "cdb08a", "number": "RJ14CA1234", "type": "Bus", "capacity": "45 seats", "status": "Active", "driver": "Rajesh Kumar"},
    {"id": "02", "vId": "cdb08b", "number": "RJ14CB5678", "type": "Bus", "capacity": "40 seats", "status": "Active", "driver": "Suresh Patel"},
    {"id": "03", "vId": "cdb08c", "number": "RJ14CC9012", "type": "Van", "capacity": "12 seats", "status": "Active", "driver": "Amit Sharma"},
    {"id": "04", "vId": "cdb08d", "number": "RJ14CD3456", "type": "Van", "capacity": "15 seats", "status": "Maintenance", "driver": "Unassigned"},
    {"id": "05", "vId": "cdb08e", "number": "RJ14CE7890", "type": "Truck", "capacity": "2 seats", "status": "Active", "driver": "Unassigned"},
    {"id": "06", "vId": "cdb08f", "number": "RJ14CF2345", "type": "Bus", "capacity": "50 seats", "status": "Active", "driver": "Unassigned"},
  ];

  static List<String> driversList = ["Unassigned", "Rajesh Kumar", "Suresh Patel", "Amit Sharma", "Vijay Singh", "Prakash Yadav", "Deepak Verma"];
}

class VehiclesPage extends StatefulWidget {
  const VehiclesPage({super.key});

  @override
  State<VehiclesPage> createState() => _VehiclesPageState();
}

class _VehiclesPageState extends State<VehiclesPage> {
  final TextEditingController _numberController = TextEditingController();
  final TextEditingController _capacityController = TextEditingController();
  String _selectedType = 'Bus';
  String _selectedStatus = 'Active';
  String _selectedDriver = 'Unassigned';

  // --- ADD / EDIT DIALOG (FIXED STATE ISSUE) ---
  void _showAddVehicleDialog({int? index}) {
    if (index != null) {
      _numberController.text = GlobalData.vehicles[index]['number'];
      _capacityController.text = GlobalData.vehicles[index]['capacity'].split(' ')[0];
      _selectedType = GlobalData.vehicles[index]['type'];
      _selectedStatus = GlobalData.vehicles[index]['status'];
      _selectedDriver = GlobalData.vehicles[index]['driver'];
    } else {
      _numberController.clear(); _capacityController.clear();
      _selectedType = 'Bus'; _selectedStatus = 'Active'; _selectedDriver = 'Unassigned';
    }

    showDialog(
      context: context,
      builder: (context) {
        bool isDark = Theme.of(context).brightness == Brightness.dark;
        return StatefulBuilder(builder: (context, setDialogState) {
          return Dialog(
            backgroundColor: Theme.of(context).cardColor,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            child: Container(
              width: 450,
              padding: const EdgeInsets.all(32),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(children: [
                      Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: AppColors.primaryOrange, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.local_shipping, color: Colors.white, size: 24)),
                      const SizedBox(width: 16),
                      Text(index == null ? "Add New Vehicle" : "Edit Vehicle", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      const Spacer(),
                      IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                    ]),
                    const Divider(height: 40),

                    _buildDialogLabel("VEHICLE NUMBER"),
                    _buildDialogField(_numberController, "MH12AB1234", isDark),

                    _buildDialogLabel("VEHICLE TYPE"),
                    _buildDialogDropdown(['Bus', 'Van', 'Truck'], _selectedType, (v) => setDialogState(() => _selectedType = v!), isDark),

                    _buildDialogLabel("SEATING CAPACITY"),
                    _buildDialogField(_capacityController, "40", isDark, isNum: true),

                    _buildDialogLabel("STATUS"),
                    _buildDialogDropdown(['Active', 'Maintenance'], _selectedStatus, (v) => setDialogState(() => _selectedStatus = v!), isDark),

                    _buildDialogLabel("ASSIGN DRIVER"),
                    _buildDialogDropdown(GlobalData.driversList, _selectedDriver, (v) => setDialogState(() => _selectedDriver = v!), isDark),

                    const SizedBox(height: 32),
                    Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                      TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel", style: TextStyle(color: Colors.grey))),
                      const SizedBox(width: 16),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context); // Close Dialog First
                          // FIX: Call the PAGE's setState to actually update the UI
                          this.setState(() {
                            final data = {
                              "id": index == null ? "0${GlobalData.vehicles.length + 1}" : GlobalData.vehicles[index]['id'],
                              "vId": index == null ? "cdb08x" : GlobalData.vehicles[index]['vId'],
                              "number": _numberController.text,
                              "type": _selectedType,
                              "capacity": "${_capacityController.text} seats",
                              "status": _selectedStatus,
                              "driver": _selectedDriver,
                            };
                            if (index == null) {
                              GlobalData.vehicles.add(data);
                            } else {
                              GlobalData.vehicles[index] = data;
                            }
                          });
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryOrange, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                        child: Text(index == null ? "+ Add Vehicle" : "Save Changes", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ])
                  ],
                ),
              ),
            ),
          );
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    bool isMobile = MediaQuery.of(context).size.width < 1000;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text("Vehicle Management", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
        const Text("Track and manage your entire vehicle fleet", style: TextStyle(color: Colors.grey)),
        const SizedBox(height: 30),
        Container(
          decoration: BoxDecoration(color: isDark ? const Color(0xFF1E1E1E) : Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20)]),
          child: Column(children: [
            _buildTopBar(),
            isMobile ? _buildMobileList() : _buildDesktopTable()
          ]),
        ),
      ]),
    );
  }

  // --- DESKTOP TABLE VIEW ---
  Widget _buildDesktopTable() {
    return Table(
      columnWidths: const {0: FixedColumnWidth(60), 1: FlexColumnWidth(2.5), 2: FlexColumnWidth(1.2), 3: FlexColumnWidth(1.5), 4: FlexColumnWidth(1.5), 5: FlexColumnWidth(1.8), 6: FixedColumnWidth(120)},
      children: [ _tableHeader(), ...List.generate(GlobalData.vehicles.length, (index) => _tableRow(index)) ],
    );
  }

  TableRow _tableHeader() => TableRow(
      decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Colors.white.withOpacity(0.03) : const Color(0xFFF8F9FB)),
      children: ['#', 'VEHICLE', 'TYPE', 'CAPACITY', 'STATUS', 'ASSIGNED DRIVER', 'ACTIONS'].map((t) => Padding(padding: const EdgeInsets.all(20), child: Text(t, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.blueGrey)))).toList());

  TableRow _tableRow(int index) {
    final v = GlobalData.vehicles[index];
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    IconData typeIcon = v['type'] == 'Bus' ? Icons.directions_bus : (v['type'] == 'Van' ? Icons.airport_shuttle : Icons.local_shipping);

    return TableRow(children: [
      Padding(padding: const EdgeInsets.all(20), child: Text(v['id'], style: const TextStyle(color: Colors.grey))),
      Padding(padding: const EdgeInsets.all(12), child: Row(children: [
        Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.deepPurple.withOpacity(0.08), borderRadius: BorderRadius.circular(10)), child: Icon(typeIcon, color: Colors.deepPurpleAccent, size: 20)),
        const SizedBox(width: 12),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(v['number'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)), Text("ID: ${v['vId']}", style: const TextStyle(color: Colors.grey, fontSize: 11))]),
      ])),
      Padding(padding: const EdgeInsets.all(20), child: Text(v['type'])),
      Padding(padding: const EdgeInsets.all(20), child: Row(children: [const Icon(Icons.groups_outlined, size: 16, color: Colors.cyan), const SizedBox(width: 6), Text(v['capacity'], style: const TextStyle(color: Colors.cyan, fontWeight: FontWeight.bold, fontSize: 12))])),
      Padding(padding: const EdgeInsets.all(15), child: _statusBadge(v['status'])),

      // INLINE DRIVER DROPDOWN FOR SYNC
      Padding(
        padding: const EdgeInsets.all(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(color: isDark ? const Color(0xFF2C2C2C) : Colors.grey.withOpacity(0.05), borderRadius: BorderRadius.circular(20)),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: v['driver'], isExpanded: true,
              dropdownColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              style: const TextStyle(fontSize: 10, color: Colors.blueGrey, fontWeight: FontWeight.bold),
              items: GlobalData.driversList.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
              onChanged: (val) => setState(() => GlobalData.vehicles[index]['driver'] = val!),
            ),
          ),
        ),
      ),
      Padding(padding: const EdgeInsets.all(12), child: Row(children: [
        _actionBtn(Icons.edit_note_outlined, () => _showAddVehicleDialog(index: index)),
        const SizedBox(width: 8),
        _actionBtn(Icons.delete_outline, () => setState(() => GlobalData.vehicles.removeAt(index))),
      ])),
    ]);
  }

  // --- MOBILE LIST VIEW (EXACTLY LIKE WEB BUT CARD FORMAT) ---
  Widget _buildMobileList() {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: GlobalData.vehicles.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final v = GlobalData.vehicles[index];
        IconData typeIcon = v['type'] == 'Bus' ? Icons.directions_bus : (v['type'] == 'Van' ? Icons.airport_shuttle : Icons.local_shipping);

        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // TOP ROW: Icon + Number + Edit/Delete
              Row(
                children: [
                  Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.deepPurple.withOpacity(0.08), borderRadius: BorderRadius.circular(10)), child: Icon(typeIcon, color: Colors.deepPurpleAccent, size: 20)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(v['number'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)), Text("ID: ${v['vId']}", style: const TextStyle(color: Colors.grey, fontSize: 12))])),
                  _actionBtn(Icons.edit_note_outlined, () => _showAddVehicleDialog(index: index)),
                  const SizedBox(width: 8),
                  _actionBtn(Icons.delete_outline, () => setState(() => GlobalData.vehicles.removeAt(index))),
                ],
              ),
              const SizedBox(height: 15),
              // MIDDLE ROW: Type, Capacity, Status
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text("TYPE", style: TextStyle(fontSize: 10, color: Colors.grey)),
                    Text(v['type'], style: const TextStyle(fontWeight: FontWeight.bold)),
                  ]),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text("CAPACITY", style: TextStyle(fontSize: 10, color: Colors.grey)),
                    Row(children: [const Icon(Icons.groups_outlined, size: 14, color: Colors.cyan), const SizedBox(width: 5), Text(v['capacity'], style: const TextStyle(color: Colors.cyan, fontWeight: FontWeight.bold, fontSize: 12))]),
                  ]),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text("STATUS", style: TextStyle(fontSize: 10, color: Colors.grey)),
                    const SizedBox(height: 4),
                    _statusBadge(v['status']),
                  ]),
                ],
              ),
              const SizedBox(height: 15),
              // BOTTOM ROW: Assigned Driver Dropdown
              const Text("ASSIGNED DRIVER", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
              const SizedBox(height: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(color: isDark ? const Color(0xFF2C2C2C) : Colors.grey.withOpacity(0.05), borderRadius: BorderRadius.circular(10)),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: v['driver'], isExpanded: true,
                    dropdownColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                    style: const TextStyle(fontSize: 12, color: Colors.blueGrey, fontWeight: FontWeight.bold),
                    items: GlobalData.driversList.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                    onChanged: (val) => setState(() => GlobalData.vehicles[index]['driver'] = val!),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- REUSABLE WIDGETS ---
  Widget _actionBtn(IconData icon, VoidCallback onTap) => Container(decoration: BoxDecoration(color: Colors.grey.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: IconButton(icon: Icon(icon, size: 20, color: Colors.blueGrey), onPressed: onTap));

  Widget _statusBadge(String s) {
    bool isM = s == 'Maintenance';
    return Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: (isM ? Colors.orange : Colors.green).withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(isM ? Icons.build_circle : Icons.check_circle, size: 14, color: isM ? Colors.orange : Colors.green), const SizedBox(width: 5), Text(s, style: TextStyle(color: isM ? Colors.orange : Colors.green, fontSize: 11, fontWeight: FontWeight.bold))]));
  }

  Widget _buildTopBar() => Padding(padding: const EdgeInsets.all(20), child: Row(children: [const Icon(Icons.local_shipping, color: AppColors.primaryOrange), const SizedBox(width: 10), const Text("All Vehicles", style: TextStyle(fontWeight: FontWeight.bold)), const Spacer(), ElevatedButton.icon(onPressed: () => _showAddVehicleDialog(), icon: const Icon(Icons.add, color: Colors.white), label: const Text("Add Vehicle", style: TextStyle(color: Colors.white)), style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryOrange, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))))]));

  Widget _buildDialogLabel(String t) => Padding(padding: const EdgeInsets.only(top: 16, bottom: 8), child: Align(alignment: Alignment.centerLeft, child: Text(t, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.blueGrey))));
  Widget _buildDialogField(TextEditingController c, String h, bool d, {bool isNum = false}) => TextField(controller: c, keyboardType: isNum ? TextInputType.number : TextInputType.text, style: TextStyle(color: d ? Colors.white : Colors.black), decoration: InputDecoration(hintText: h, filled: true, fillColor: d ? Colors.white.withOpacity(0.05) : const Color(0xFFF3F6FF), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none), contentPadding: const EdgeInsets.all(16)));
  Widget _buildDialogDropdown(List<String> items, String val, Function(String?) onC, bool d) => Container(padding: const EdgeInsets.symmetric(horizontal: 16), decoration: BoxDecoration(color: d ? Colors.white.withOpacity(0.05) : const Color(0xFFF3F6FF), borderRadius: BorderRadius.circular(12)), child: DropdownButtonHideUnderline(child: DropdownButton<String>(value: val, isExpanded: true, dropdownColor: d ? const Color(0xFF1E1E1E) : Colors.white, items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, style: TextStyle(color: d ? Colors.white : Colors.black)))).toList(), onChanged: onC)));
}