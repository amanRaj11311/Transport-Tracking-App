import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class RoutesPage extends StatefulWidget {
  const RoutesPage({super.key});

  @override
  State<RoutesPage> createState() => _RoutesPageState();
}

class _RoutesPageState extends State<RoutesPage> {
  final List<Map<String, dynamic>> _routes = [
    {"id": "01", "name": "Route A — City Center to Airport", "pickups": "5 stops", "drops": "3 stops", "vehicle": "RJ14CA1234", "driver": "Rajesh Kumar"},
    {"id": "02", "name": "Route B — Industrial Area Loop", "pickups": "4 stops", "drops": "2 stops", "vehicle": "RJ14CB5678", "driver": "Suresh Patel"},
    {"id": "03", "name": "Route C — University Circuit", "pickups": "6 stops", "drops": "4 stops", "vehicle": "RJ14CC9012", "driver": "Amit Sharma"},
    {"id": "04", "name": "Route D — Hospital & Medical District", "pickups": "3 stops", "drops": "2 stops", "vehicle": "RJ14CD3456", "driver": "Vijay Singh"},
    {"id": "05", "name": "Route E — Railway Station Express", "pickups": "2 stops", "drops": "1 stops", "vehicle": "RJ14CE7890", "driver": "Prakash Yadav"},
  ];

  final List<String> _availableVehicles = ["Unassigned", "RJ14CA1234", "RJ14CB5678", "RJ14CC9012", "RJ14CD3456", "RJ14CE7890"];

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _pickupController = TextEditingController();
  final TextEditingController _dropController = TextEditingController();

  void _showAddRouteDialog({int? index}) {
    if (index != null) {
      _nameController.text = _routes[index]['name'];
      _pickupController.text = "Stop A, Stop B, Stop C";
      _dropController.text = "Drop X, Drop Y, Drop Z";
    } else {
      _nameController.clear(); _pickupController.clear(); _dropController.clear();
    }

    showDialog(
      context: context,
      builder: (context) {
        bool isDark = Theme.of(context).brightness == Brightness.dark;
        return Dialog(
          backgroundColor: Theme.of(context).cardColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Container(
            width: 480,
            padding: const EdgeInsets.all(32),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Colors.purpleAccent, Colors.deepPurpleAccent]),
                            borderRadius: BorderRadius.circular(12)
                        ),
                        child: const Icon(Icons.alt_route_rounded, color: Colors.white, size: 24)
                    ),
                    const SizedBox(width: 16),
                    Text(index == null ? "Add New Route" : "Edit Route", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const Spacer(),
                    IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                  ]),
                  const Divider(height: 40),

                  _buildDialogLabel("ROUTE NAME"),
                  _buildDialogField(_nameController, "Route A — City Center", isDark, maxLines: 1),

                  const SizedBox(height: 20),
                  Row(children: [
                    const Icon(Icons.push_pin, size: 14, color: Colors.blueAccent),
                    const SizedBox(width: 6),
                    _buildDialogLabel("PICKUP POINTS", padding: EdgeInsets.zero),
                  ]),
                  const SizedBox(height: 8),
                  _buildDialogField(_pickupController, "Stop A, Stop B, Stop C", isDark, maxLines: 3),
                  const Padding(
                    padding: EdgeInsets.only(top: 6, left: 4),
                    child: Text("Comma separated values", style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.w500)),
                  ),

                  const SizedBox(height: 20),
                  Row(children: [
                    const Icon(Icons.flag, size: 14, color: Colors.pinkAccent),
                    const SizedBox(width: 6),
                    _buildDialogLabel("DROP POINTS", padding: EdgeInsets.zero),
                  ]),
                  const SizedBox(height: 8),
                  _buildDialogField(_dropController, "Drop X, Drop Y, Drop Z", isDark, maxLines: 3),
                  const Padding(
                    padding: EdgeInsets.only(top: 6, left: 4),
                    child: Text("Comma separated values", style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.w500)),
                  ),

                  const SizedBox(height: 32),
                  Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold))),
                    const SizedBox(width: 16),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context); // Dialog pehle close karo
                        // FIX: parent state ko force update karo
                        this.setState(() {
                          if (index == null) {
                            _routes.add({
                              "id": "0${_routes.length+1}",
                              "name": _nameController.text.isEmpty ? "New Route" : _nameController.text,
                              "pickups": "0 stops", "drops": "0 stops",
                              "vehicle": "Unassigned", "driver": "Unassigned"
                            });
                          } else {
                            _routes[index]['name'] = _nameController.text;
                          }
                        });
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryOrange, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      child: Text(index == null ? "+ Create Route" : "Save Changes", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ])
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    bool isMobile = MediaQuery.of(context).size.width < 1100;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text("Route Management", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
        const Text("Define pickup & drop points and assign resources", style: TextStyle(color: Colors.grey)),
        const SizedBox(height: 30),
        Container(
          decoration: BoxDecoration(color: isDark ? const Color(0xFF1E1E1E) : Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20)]),
          child: Column(children: [
            _buildTopBar(isMobile),
            isMobile ? _buildMobileList() : _buildDesktopTable()
          ]),
        ),
      ]),
    );
  }

  Widget _buildTopBar(bool isMobile) {
    if (isMobile) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.route_outlined, color: AppColors.primaryOrange),
                const SizedBox(width: 10),
                const Text("All Routes", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: () => _showAddRouteDialog(),
                  icon: const Icon(Icons.add, color: Colors.white, size: 16),
                  label: const Text("Add", style: TextStyle(color: Colors.white)),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryOrange, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Container(
              width: double.infinity,
              height: 40,
              decoration: BoxDecoration(color: Colors.grey.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
              child: const TextField(
                decoration: InputDecoration(hintText: "Search routes...", prefixIcon: Icon(Icons.search, size: 18), border: InputBorder.none, contentPadding: EdgeInsets.only(top: 5)),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
            children: [
              const Icon(Icons.route_outlined, color: AppColors.primaryOrange),
              const SizedBox(width: 10),
              const Text("All Routes", style: TextStyle(fontWeight: FontWeight.bold)),
              const Spacer(),
              Container(width: 250, height: 40, decoration: BoxDecoration(color: Colors.grey.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: const TextField(decoration: InputDecoration(hintText: "Search routes...", prefixIcon: Icon(Icons.search, size: 18), border: InputBorder.none, contentPadding: EdgeInsets.only(top: 5)))),
              const SizedBox(width: 16),
              ElevatedButton.icon(onPressed: () => _showAddRouteDialog(), icon: const Icon(Icons.add, color: Colors.white), label: const Text("Add Route", style: TextStyle(color: Colors.white)), style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryOrange, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))))
            ]
        )
    );
  }

  // --- DESKTOP TABLE VIEW ---
  Widget _buildDesktopTable() {
    return Table(
      columnWidths: const {0: FixedColumnWidth(60), 1: FlexColumnWidth(2.5), 2: FlexColumnWidth(1.2), 3: FlexColumnWidth(1.2), 4: FlexColumnWidth(1.5), 5: FlexColumnWidth(1.5), 6: FixedColumnWidth(120)},
      children: [ _tableHeader(), ...List.generate(_routes.length, (index) => _tableRow(index)) ],
    );
  }

  TableRow _tableHeader() => TableRow(
      decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Colors.white.withOpacity(0.03) : const Color(0xFFF8F9FB)),
      children: ['#', 'ROUTE NAME', 'PICKUP STOPS', 'DROP STOPS', 'VEHICLE', 'DRIVER', 'ACTIONS'].map((t) => Padding(padding: const EdgeInsets.all(20), child: Text(t, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.blueGrey)))).toList());

  TableRow _tableRow(int index) {
    final r = _routes[index];
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    return TableRow(children: [
      Padding(padding: const EdgeInsets.all(20), child: Text(r['id'], style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold))),
      Padding(padding: const EdgeInsets.all(12), child: Row(children: [
        Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.pinkAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.alt_route, color: Colors.pinkAccent, size: 20)),
        const SizedBox(width: 12),
        Expanded(child: Text(r['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), overflow: TextOverflow.ellipsis)),
      ])),
      Padding(padding: const EdgeInsets.all(20), child: Row(children: [const Icon(Icons.push_pin, size: 14, color: Colors.grey), const SizedBox(width: 6), Text(r['pickups'], style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w500))])),
      Padding(padding: const EdgeInsets.all(20), child: Row(children: [const Icon(Icons.flag, size: 14, color: Colors.grey), const SizedBox(width: 6), Text(r['drops'], style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w500))])),
      Padding(
        padding: const EdgeInsets.all(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(color: isDark ? const Color(0xFF2C2C2C) : const Color(0xFFE8F5E9), borderRadius: BorderRadius.circular(20)),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: r['vehicle'], isExpanded: true,
              icon: const Icon(Icons.arrow_drop_down, color: Colors.green, size: 16),
              dropdownColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              style: const TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.bold),
              items: _availableVehicles.map((v) => DropdownMenuItem(value: v, child: Row(children: [const Icon(Icons.local_shipping, size: 12, color: Colors.green), const SizedBox(width: 4), Text(v)]))).toList(),
              onChanged: (val) => setState(() => _routes[index]['vehicle'] = val!),
            ),
          ),
        ),
      ),
      Padding(padding: const EdgeInsets.all(20), child: Text(r['driver'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),

      // FIX: Eye Icon Removed from Actions
      Padding(padding: const EdgeInsets.all(12), child: Row(children: [
        _actionBtn(Icons.edit_note_outlined, () => _showAddRouteDialog(index: index)), const SizedBox(width: 8),
        _actionBtn(Icons.delete_outline, () => setState(() => _routes.removeAt(index))),
      ])),
    ]);
  }

  // --- MOBILE LIST VIEW ---
  Widget _buildMobileList() {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    return ListView.separated(
      shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: _routes.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final r = _routes[index];
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.pinkAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.alt_route, color: Colors.pinkAccent, size: 20)),
                const SizedBox(width: 12),
                Expanded(child: Text(r['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
              ]),
              const SizedBox(height: 15),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Row(children: [const Icon(Icons.push_pin, size: 14, color: Colors.grey), const SizedBox(width: 6), Text("Pickups: ${r['pickups']}", style: const TextStyle(color: Colors.grey, fontSize: 12))]),
                Row(children: [const Icon(Icons.flag, size: 14, color: Colors.grey), const SizedBox(width: 6), Text("Drops: ${r['drops']}", style: const TextStyle(color: Colors.grey, fontSize: 12))]),
              ]),
              const SizedBox(height: 15),

              // FIX: Mobile View Assigned Vehicle Dropdown
              Row(children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(color: isDark ? const Color(0xFF2C2C2C) : const Color(0xFFE8F5E9), borderRadius: BorderRadius.circular(12)),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: r['vehicle'],
                        isExpanded: true,
                        icon: const Icon(Icons.arrow_drop_down, color: Colors.green, size: 18),
                        dropdownColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                        style: const TextStyle(fontSize: 12, color: Colors.green, fontWeight: FontWeight.bold),
                        items: _availableVehicles.map((v) => DropdownMenuItem(value: v, child: Row(children: [const Icon(Icons.local_shipping, size: 14, color: Colors.green), const SizedBox(width: 6), Text(v)]))).toList(),
                        onChanged: (val) => setState(() => _routes[index]['vehicle'] = val!),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(r['driver'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), textAlign: TextAlign.right)),
              ]),

              const SizedBox(height: 15),

              // FIX: Eye Icon Removed from Mobile Actions
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                _actionBtn(Icons.edit_note_outlined, () => _showAddRouteDialog(index: index)), const SizedBox(width: 8),
                _actionBtn(Icons.delete_outline, () => setState(() => _routes.removeAt(index))),
              ]),
            ],
          ),
        );
      },
    );
  }

  Widget _actionBtn(IconData icon, VoidCallback onTap) => Container(decoration: BoxDecoration(color: Colors.grey.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: IconButton(icon: Icon(icon, size: 18, color: Colors.blueGrey), padding: const EdgeInsets.all(8), constraints: const BoxConstraints(), onPressed: onTap));

  Widget _buildDialogLabel(String t, {EdgeInsetsGeometry? padding}) => Padding(padding: padding ?? const EdgeInsets.only(bottom: 8), child: Text(t, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.blueGrey)));

  Widget _buildDialogField(TextEditingController c, String h, bool d, {int maxLines = 1}) => TextField(controller: c, maxLines: maxLines, style: TextStyle(color: d ? Colors.white : Colors.black), decoration: InputDecoration(hintText: h, filled: true, fillColor: d ? Colors.white.withOpacity(0.05) : const Color(0xFFF3F6FF), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none), contentPadding: const EdgeInsets.all(16)));
}