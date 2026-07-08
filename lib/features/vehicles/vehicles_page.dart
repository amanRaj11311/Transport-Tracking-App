import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../api/api.dart';
import 'package:flutter/services.dart';
import '../../api/api_constants.dart';

class VehiclesPage extends StatefulWidget {
  const VehiclesPage({super.key});

  @override
  State<VehiclesPage> createState() => _VehiclesPageState();
}

class _VehiclesPageState extends State<VehiclesPage> {
  bool _isLoading = true;
  String _errorMessage = '';
  List<dynamic> _vehicles = [];
  Map<String, String> _driverMap = {};

  int _totalVehicles = 0;
  int _activeVehicles = 0;
  int _maintenanceVehicles = 0;
  int _availableVehicles = 0;

  @override
  void initState() {
    super.initState();
    _fetchVehicles();
  }

  Future<void> _fetchVehicles() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    await ApiClient.initSession();

    try {
      try {
        final driverRes = await ApiClient.getRequest("${ApiConstants.baseUrl}/drivers");
        if (driverRes != null && driverRes['drivers'] != null) {
          _driverMap.clear();
          for (var d in driverRes['drivers']) {
            if (d['user'] is Map && d['user']['name'] != null) {
              _driverMap[d['user']['name']] = d['_id'];
            }
          }
        }
      } catch (e) {
        print("Warning: Could not fetch dedicated drivers list: $e");
      }

      final response = await ApiClient.getRequest("${ApiConstants.baseUrl}/vehicles");

      if (mounted && response != null && response['success'] == true) {
        setState(() {
          _vehicles = response['vehicles'] ?? [];
          if (_driverMap.isEmpty) {
            for (var v in _vehicles) {
              if (v['assignedDriverId'] is Map && v['assignedDriverId']['user'] is Map) {
                _driverMap[v['assignedDriverId']['user']['name']] = v['assignedDriverId']['_id'];
              }
            }
          }
          _calculateStats();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _calculateStats() {
    _totalVehicles = _vehicles.length;
    _activeVehicles = _vehicles.where((v) => v['status']?.toString().toLowerCase() == 'active').length;
    _maintenanceVehicles = _vehicles.where((v) => v['status']?.toString().toLowerCase() == 'maintenance').length;
    _availableVehicles = _totalVehicles - (_activeVehicles + _maintenanceVehicles);
  }

  @override
  Widget build(BuildContext context) {
    double width = MediaQuery.of(context).size.width;
    bool isMobile = width < 900;
    bool isTablet = width >= 900 && width < 1200;
    bool isDark = Theme.of(context).brightness == Brightness.dark; // 🔥 THEME CHECK

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        onRefresh: _fetchVehicles,
        color: AppColors.primaryOrange,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Vehicles Management", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
              Text("Monitor and manage your fleet operations in real-time.", style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey, fontSize: 14)),
              const SizedBox(height: 25),

              if (_errorMessage.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.red.shade200)),
                  child: Column(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red, size: 40),
                      const SizedBox(height: 10),
                      Text("API Error: $_errorMessage", style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 5),
                      const Text("If the token expired, please log out and log in again.", style: TextStyle(color: Colors.redAccent)),
                    ],
                  ),
                )
              else if (_isLoading)
                const Center(child: Padding(padding: EdgeInsets.all(40.0), child: CircularProgressIndicator(color: AppColors.primaryOrange)))
              else ...[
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
                      _buildStatCard("Total Vehicles", _totalVehicles.toString(), Icons.local_shipping, const [Color(0xFF4A90E2), Color(0xFF3F51B5)], isMobile),
                      _buildStatCard("Active", _activeVehicles.toString(), Icons.check_circle_outline, const [Color(0xFF2ECC71), Color(0xFF27AE60)], isMobile),
                      _buildStatCard("Maintenance", _maintenanceVehicles.toString(), Icons.build_circle_outlined, const [Color(0xFFE74C3C), Color(0xFFC0392B)], isMobile),
                      _buildStatCard("Available", _availableVehicles.toString(), Icons.directions_car, const [Color(0xFF9B59B6), Color(0xFF8E44AD)], isMobile),
                    ],
                  ),
                  const SizedBox(height: 30),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.directions_bus_filled_outlined, color: isDark ? Colors.grey.shade400 : Colors.blueGrey, size: 22),
                          const SizedBox(width: 10),
                          Text("All Vehicles", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: isDark ? Colors.grey.shade300 : Colors.blueGrey)),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(12), border: Border.all(color: isDark ? Colors.white12 : Colors.grey.shade300)),
                            child: Text(_totalVehicles.toString(), style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.black54)),
                          )
                        ],
                      ),
                      ElevatedButton.icon(
                        onPressed: () => _showAddVehicleModal(context),
                        icon: const Icon(Icons.add, color: Colors.white, size: 18),
                        label: const Text("Add Vehicle", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4A90E2),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          elevation: 0,
                        ),
                      )
                    ],
                  ),
                  const SizedBox(height: 20),

                  _vehicles.isEmpty
                      ? Center(child: Padding(padding: const EdgeInsets.all(40), child: Text("No vehicles found.", style: TextStyle(color: isDark ? Colors.grey.shade500 : Colors.grey))))
                      : GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: isMobile ? 1 : (isTablet ? 2 : 3),
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      mainAxisExtent: 175,
                    ),
                    itemCount: _vehicles.length,
                    itemBuilder: (context, index) {
                      return _buildVehicleCard(context, _vehicles[index]);
                    },
                  ),
                ]
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVehicleCard(BuildContext context, Map<String, dynamic> vehicle) {
    bool isDark = Theme.of(context).brightness == Brightness.dark; // 🔥 THEME CHECK

    String vNumber = vehicle['vehicleNumber'] ?? 'Unknown';
    String vId = vehicle['_id']?.toString().substring(0, 5) ?? 'N/A';
    String type = vehicle['type'] ?? '--';
    String capacity = vehicle['seatingCapacity']?.toString() ?? '--';
    String status = vehicle['status'] ?? 'Unknown';

    String driverName = 'Unassigned';

    if (vehicle['assignedDriverId'] is Map &&
        vehicle['assignedDriverId']['user'] is Map &&
        vehicle['assignedDriverId']['user']['name'] != null) {
      driverName = vehicle['assignedDriverId']['user']['name'];
    }

    Color statusColor = status.toLowerCase() == 'active' ? Colors.green : (status.toLowerCase() == 'maintenance' ? Colors.red : Colors.grey);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor, // 🔥 DYNAMIC BG
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.04), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: const Color(0xFF4A90E2).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                    child: Icon(type.toLowerCase() == 'bus' ? Icons.directions_bus : Icons.local_shipping, color: const Color(0xFF4A90E2), size: 24),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(vNumber, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                      Text("ID: $vId", style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade500, fontSize: 12, fontWeight: FontWeight.w600)),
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
          const SizedBox(height: 16),
          Row(
            children: [
              _buildInfoChip(context, Icons.category, type),
              const SizedBox(width: 10),
              _buildInfoChip(context, Icons.people, "$capacity Seats"),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: isDark ? Colors.white10 : const Color(0xFFF0F0F0)),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  CircleAvatar(radius: 14, backgroundColor: Colors.orange.withOpacity(0.2), child: const Icon(Icons.person, size: 16, color: Colors.orange)),
                  const SizedBox(width: 8),
                  Text(driverName, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: isDark ? Colors.grey.shade300 : Colors.blueGrey)),
                ],
              ),
              Row(
                children: [
                  _actionIcon(Icons.edit, Colors.blue, () {
                    _showEditVehicleModal(context, vehicle);
                  }),
                  const SizedBox(width: 8),
                  _actionIcon(Icons.delete_outline, Colors.redAccent, () {
                    _confirmDeleteVehicle(context, vehicle);
                  }),
                ],
              )
            ],
          )
        ],
      ),
    );
  }

  Widget _buildInfoChip(BuildContext context, IconData icon, String text) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: isDark ? Colors.white10 : Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: [
          Icon(icon, size: 14, color: isDark ? Colors.grey.shade400 : Colors.grey.shade600),
          const SizedBox(width: 4),
          Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isDark ? Colors.grey.shade300 : Colors.grey.shade700)),
        ],
      ),
    );
  }

  Widget _actionIcon(IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, size: 16, color: color),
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

  void _confirmDeleteVehicle(BuildContext context, Map<String, dynamic> vehicle) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Delete Vehicle?"),
        content: Text("Are you sure you want to delete ${vehicle['vehicleNumber']}? This action cannot be undone.", style: TextStyle(color: isDark ? Colors.white70 : Colors.black87)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              Navigator.pop(ctx);
              setState(() => _isLoading = true);
              try {
                final String deleteEndpoint = "${ApiConstants.baseUrl}/vehicles/${vehicle['_id']}";
                await ApiClient.deleteRequest(deleteEndpoint);
                _fetchVehicles();
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vehicle deleted successfully"), backgroundColor: Colors.green));
              } catch (e) {
                setState(() => _isLoading = false);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to delete: $e"), backgroundColor: Colors.redAccent));
              }
            },
            child: const Text("Delete", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // --- ADD VEHICLE MODAL ---
  void _showAddVehicleModal(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark; // 🔥 THEME CHECK

    final numberController = TextEditingController();
    final capacityController = TextEditingController();

    String selectedType = "Select Type";
    String selectedStatus = "Active";
    String selectedDriver = "Select Driver";
    bool isSubmitting = false;

    List<String> driverOptions = ["Select Driver", ..._driverMap.keys].toSet().toList();

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
            builder: (context, setModalState) {
              return Dialog(
                backgroundColor: Theme.of(context).cardColor, // 🔥 DYNAMIC MODAL BG
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                child: Container(
                  width: 400,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Add Vehicle", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                          IconButton(icon: Icon(Icons.close, color: isDark ? Colors.white70 : Colors.black54), onPressed: () => Navigator.pop(context)),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _buildModalTextField(context, "VEHICLE NUMBER", "e.g. RJ14AB1234", numberController),
                      const SizedBox(height: 15),
                      Row(
                        children: [
                          Expanded(
                              child: _buildModalDropdown(
                                context, "VEHICLE TYPE", ["Select Type", "Van", "Bus", "Truck"], selectedType,
                                    (val) => setModalState(() => selectedType = val!),
                              )
                          ),
                          const SizedBox(width: 15),
                          Expanded(child: _buildModalTextField(context, "SEATING CAPACITY", "e.g. 18", capacityController,keyboardType: TextInputType.number,
                              inputFormatters: [FilteringTextInputFormatter.digitsOnly])),
                        ],
                      ),
                      const SizedBox(height: 15),
                      _buildModalDropdown(
                        context, "ASSIGN DRIVER", driverOptions, selectedDriver,
                            (val) => setModalState(() => selectedDriver = val!),
                      ),
                      const SizedBox(height: 15),
                      _buildModalDropdown(
                        context, "STATUS", ["Active", "Maintenance", "Inactive"], selectedStatus,
                            (val) => setModalState(() => selectedStatus = val!),
                      ),
                      const SizedBox(height: 30),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            style: TextButton.styleFrom(
                              backgroundColor: isDark ? Colors.white10 : Colors.grey.shade100,
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () => Navigator.pop(context),
                            child: Text("Cancel", style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: 48,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF3F51B5),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: isSubmitting ? null : () async {
                                  if (numberController.text.trim().isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vehicle Number is required!"), backgroundColor: Colors.redAccent));
                                    return;
                                  }
                                  setModalState(() => isSubmitting = true);

                                  try {
                                    Map<String, dynamic> body = {
                                      "vehicleNumber": numberController.text.trim(),
                                      "type": selectedType == "Select Type" ? "Van" : selectedType,
                                      "seatingCapacity": int.tryParse(capacityController.text.trim()) ?? 4,
                                      "status": selectedStatus,
                                    };

                                    if (selectedDriver != "Select Driver" && _driverMap.containsKey(selectedDriver)) {
                                      body["assignedDriverId"] = _driverMap[selectedDriver];
                                    }

                                    await ApiClient.postRequest("${ApiConstants.baseUrl}/vehicles", body);

                                    if (!context.mounted) return;
                                    Navigator.pop(context);
                                    _fetchVehicles();
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vehicle added successfully!"), backgroundColor: Colors.green));
                                  } catch (e) {
                                    setModalState(() => isSubmitting = false);
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')), backgroundColor: Colors.redAccent));
                                  }
                                },
                                child: isSubmitting
                                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                    : const Text("Add Vehicle", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ),
                        ],
                      )
                    ],
                  ),
                ),
              );
            }
        );
      },
    );
  }

  // --- EDIT VEHICLE MODAL ---
  void _showEditVehicleModal(BuildContext context, Map<String, dynamic> vehicle) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    final numberController = TextEditingController(text: vehicle['vehicleNumber'] ?? '');
    final capacityController = TextEditingController(text: vehicle['seatingCapacity']?.toString() ?? '');

    String selectedType = vehicle['type'] ?? 'Select Type';
    String selectedStatus = vehicle['status'] ?? 'Active';

    String selectedDriver = 'Select Driver';
    if (vehicle['assignedDriverId'] is Map && vehicle['assignedDriverId']['user'] is Map) {
      selectedDriver = vehicle['assignedDriverId']['user']['name'] ?? 'Select Driver';
    }

    bool isSubmitting = false;

    List<String> typeOptions = [selectedType, "Select Type", "Van", "Bus", "Truck"].toSet().toList();
    List<String> statusOptions = [selectedStatus, "Active", "Maintenance", "Inactive"].toSet().toList();

    List<String> driverOptions = ["Select Driver", ..._driverMap.keys].toSet().toList();
    if (!driverOptions.contains(selectedDriver)) driverOptions.add(selectedDriver);
    driverOptions = driverOptions.toSet().toList();

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
            builder: (context, setModalState) {
              return Dialog(
                backgroundColor: Theme.of(context).cardColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                child: Container(
                  width: 400,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Edit Vehicle", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                          IconButton(icon: Icon(Icons.close, color: isDark ? Colors.white70 : Colors.black54), onPressed: () => Navigator.pop(context)),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _buildModalTextField(context, "VEHICLE NUMBER", "", numberController),
                      const SizedBox(height: 15),
                      Row(
                        children: [
                          Expanded(
                              child: _buildModalDropdown(
                                  context, "VEHICLE TYPE", typeOptions, selectedType,
                                      (val) => setModalState(() => selectedType = val!)
                              )
                          ),
                          const SizedBox(width: 15),
                          Expanded(child: _buildModalTextField(context, "SEATING CAPACITY", "", capacityController)),
                        ],
                      ),
                      const SizedBox(height: 15),
                      _buildModalDropdown(
                          context, "ASSIGN DRIVER", driverOptions, selectedDriver,
                              (val) => setModalState(() => selectedDriver = val!)
                      ),
                      const SizedBox(height: 15),
                      _buildModalDropdown(
                          context, "STATUS", statusOptions, selectedStatus,
                              (val) => setModalState(() => selectedStatus = val!)
                      ),
                      const SizedBox(height: 30),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            style: TextButton.styleFrom(
                              backgroundColor: isDark ? Colors.white10 : Colors.grey.shade100,
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () => Navigator.pop(context),
                            child: Text("Cancel", style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: 48,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF4A90E2),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: isSubmitting ? null : () async {
                                  if (numberController.text.trim().isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vehicle Number is required!"), backgroundColor: Colors.redAccent));
                                    return;
                                  }
                                  setModalState(() => isSubmitting = true);

                                  try {
                                    Map<String, dynamic> body = {
                                      "vehicleNumber": numberController.text.trim(),
                                      "type": selectedType,
                                      "seatingCapacity": int.tryParse(capacityController.text.trim()) ?? 0,
                                      "status": selectedStatus,
                                    };

                                    if (selectedDriver != "Select Driver" && _driverMap.containsKey(selectedDriver)) {
                                      body["assignedDriverId"] = _driverMap[selectedDriver];
                                    } else if (selectedDriver == "Select Driver") {
                                      body["assignedDriverId"] = null; // Unassign
                                    }

                                    final String updateEndpoint = "${ApiConstants.baseUrl}/vehicles/${vehicle['_id']}";
                                    await ApiClient.putRequest(updateEndpoint, body);

                                    if (!context.mounted) return;
                                    Navigator.pop(context);
                                    _fetchVehicles();
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vehicle updated successfully!"), backgroundColor: Colors.green));
                                  } catch (e) {
                                    setModalState(() => isSubmitting = false);
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')), backgroundColor: Colors.redAccent));
                                  }
                                },
                                child: isSubmitting
                                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                    : const Text("Update Vehicle", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ),
                        ],
                      )
                    ],
                  ),
                ),
              );
            }
        );
      },
    );
  }

  Widget _buildModalTextField(
      BuildContext context,
      String label,
      String hint,
      TextEditingController controller, {
        TextInputType keyboardType = TextInputType.text,
        List<TextInputFormatter>? inputFormatters,
        TextCapitalization textCapitalization = TextCapitalization.none,
      }) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.grey.shade400 : Colors.blueGrey,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          textCapitalization: textCapitalization,
          style: TextStyle(color: isDark ? Colors.white : Colors.black),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: isDark ? Colors.grey.shade600 : Colors.grey),
            filled: true,
            fillColor: isDark ? const Color(0xFF2A2A2A) : Colors.grey.shade50,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.grey.shade300),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildModalDropdown(BuildContext context, String label, List<String> items, String currentValue, ValueChanged<String?> onChanged) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isDark ? Colors.grey.shade400 : Colors.blueGrey)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF2A2A2A) : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isDark ? Colors.white12 : Colors.grey.shade300),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              dropdownColor: isDark ? Colors.grey.shade900 : Colors.white,
              value: currentValue,
              style: TextStyle(color: isDark ? Colors.white : Colors.black, fontSize: 14),
              items: items.map((String value) => DropdownMenuItem<String>(value: value, child: Text(value))).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}