import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../api/api.dart';
import '../../api/api_constants.dart';

class DriversPage extends StatefulWidget {
  const DriversPage({super.key});

  @override
  State<DriversPage> createState() => _DriversPageState();
}

class _DriversPageState extends State<DriversPage> {
  bool _isLoading = true;
  String _errorMessage = '';
  List<dynamic> _drivers = [];

  Map<String, String> _vehiclesMap = {};

  int _totalDrivers = 0;
  int _activeDrivers = 0;
  int _inactiveDrivers = 0;
  int _assignedDrivers = 0;

  @override
  void initState() {
    super.initState();
    _fetchDriversData();
  }

  Future<void> _fetchDriversData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    await ApiClient.initSession();

    try {
      try {
        final vehicleRes = await ApiClient.getRequest("${ApiConstants.baseUrl}/vehicles");
        if (vehicleRes != null && vehicleRes['vehicles'] != null) {
          _vehiclesMap.clear();
          for (var v in vehicleRes['vehicles']) {
            String vLabel = "${v['vehicleNumber']} | ${v['type'] ?? 'Vehicle'}";
            _vehiclesMap[vLabel] = v['_id'];
          }
        }
      } catch (e) {
        print("Warning: Could not fetch vehicles list for dropdown: $e");
      }

      final response = await ApiClient.getRequest("${ApiConstants.baseUrl}/drivers");

      if (mounted && response != null && response['success'] == true) {
        setState(() {
          _drivers = response['drivers'] ?? response['data'] ?? [];

          if (_vehiclesMap.isEmpty) {
            for (var d in _drivers) {
              if (d['assignedVehicle'] is Map) {
                var v = d['assignedVehicle'];
                String vLabel = "${v['vehicleNumber']} | ${v['type'] ?? 'Vehicle'}";
                _vehiclesMap[vLabel] = v['_id'];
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
    _totalDrivers = _drivers.length;
    _activeDrivers = _drivers.where((d) => d['user'] is Map && d['user']['isActive'] == true).length;
    _inactiveDrivers = _totalDrivers - _activeDrivers;
    _assignedDrivers = _drivers.where((d) => d['assignedVehicle'] != null).length;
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
        onRefresh: _fetchDriversData,
        color: AppColors.primaryOrange,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Drivers Management", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
              Text("Manage all transport drivers securely.", style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey, fontSize: 14)),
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
                    _buildStatCard("Total Drivers", _totalDrivers.toString(), Icons.people, const [Color(0xFF4A90E2), Color(0xFF3F51B5)], isMobile),
                    _buildStatCard("Active Drivers", _activeDrivers.toString(), Icons.how_to_reg, const [Color(0xFF2ECC71), Color(0xFF27AE60)], isMobile),
                    _buildStatCard("Inactive Drivers", _inactiveDrivers.toString(), Icons.person_off, const [Color(0xFFFF7E5F), Color(0xFFFEB47B)], isMobile),
                    _buildStatCard("Vehicle Assigned", _assignedDrivers.toString(), Icons.local_shipping, const [Color(0xFF9B59B6), Color(0xFF8E44AD)], isMobile),
                  ],
                ),
                const SizedBox(height: 30),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.badge_outlined, color: isDark ? Colors.grey.shade400 : Colors.blueGrey, size: 22),
                        const SizedBox(width: 10),
                        Text("All Drivers", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: isDark ? Colors.grey.shade300 : Colors.blueGrey)),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(12), border: Border.all(color: isDark ? Colors.white12 : Colors.grey.shade300)),
                          child: Text(_totalDrivers.toString(), style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.black54)),
                        )
                      ],
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _showAddDriverModal(context),
                      icon: const Icon(Icons.add, color: Colors.white, size: 18),
                      label: const Text("Add Driver", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryOrange,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        elevation: 0,
                      ),
                    )
                  ],
                ),
                const SizedBox(height: 20),

                _drivers.isEmpty
                    ? Center(child: Padding(padding: const EdgeInsets.all(40), child: Text("No drivers found.", style: TextStyle(color: isDark ? Colors.grey.shade500 : Colors.grey))))
                    : GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: isMobile ? 1 : (isTablet ? 2 : 3),
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    mainAxisExtent: 180,
                  ),
                  itemCount: _drivers.length,
                  itemBuilder: (context, index) {
                    return _buildDriverCard(context, _drivers[index]);
                  },
                ),
              ]
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDriverCard(BuildContext context, Map<String, dynamic> driver) {
    bool isDark = Theme.of(context).brightness == Brightness.dark; // 🔥 THEME CHECK

    String name = 'Unknown Driver';
    String email = '--';
    bool isActive = false;

    if (driver['user'] is Map) {
      name = driver['user']['name'] ?? 'Unknown Driver';
      email = driver['user']['email'] ?? '--';
      isActive = driver['user']['isActive'] ?? false;
    }

    String phone = driver['driverPhone'] ?? '--';
    String license = driver['licenseNo'] ?? '--';

    String assignedVehicleStr = 'Unassigned';
    bool hasVehicle = false;
    if (driver['assignedVehicle'] is Map) {
      assignedVehicleStr = driver['assignedVehicle']['vehicleNumber'] ?? 'Unknown';
      hasVehicle = true;
    } else if (driver['assignedVehicle'] != null) {
      assignedVehicleStr = 'Assigned (ID)';
      hasVehicle = true;
    }

    Color statusColor = isActive ? Colors.green : Colors.grey;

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
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.primaryOrange,
                    child: Text(name.substring(0, 1).toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                      Text(email, style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade500, fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: statusColor.withOpacity(0.3))),
                child: Text(isActive ? "ACTIVE" : "INACTIVE", style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 10)),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              _buildInfoChip(context, Icons.phone, phone),
              const SizedBox(width: 10),
              _buildInfoChip(context, Icons.card_membership, license),
            ],
          ),

          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: isDark ? Colors.white10 : const Color(0xFFF0F0F0)),
          ),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                    color: hasVehicle ? Colors.blue.withOpacity(0.1) : (isDark ? Colors.white10 : Colors.grey.shade100),
                    borderRadius: BorderRadius.circular(8)
                ),
                child: Row(
                  children: [
                    Icon(Icons.local_shipping, size: 14, color: hasVehicle ? Colors.blue : (isDark ? Colors.grey.shade400 : Colors.grey.shade600)),
                    const SizedBox(width: 4),
                    Text(assignedVehicleStr, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: hasVehicle ? Colors.blue : (isDark ? Colors.grey.shade300 : Colors.grey.shade700))),
                  ],
                ),
              ),
              Row(
                children: [
                  _actionIcon(Icons.edit, Colors.blue, () => _showEditDriverModal(context, driver)),
                  const SizedBox(width: 8),
                  _actionIcon(Icons.delete_outline, Colors.redAccent, () => _confirmDeleteDriver(context, driver, name)),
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
            decoration: BoxDecoration(color: Theme.of(context).cardColor.withOpacity(0.2), shape: BoxShape.circle),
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

  void _confirmDeleteDriver(BuildContext context, Map<String, dynamic> driver, String name) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Delete Driver?"),
        content: Text("Are you sure you want to delete $name? This action cannot be undone.", style: TextStyle(color: isDark ? Colors.white70 : Colors.black87)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              Navigator.pop(ctx);
              setState(() => _isLoading = true);
              try {
                await ApiClient.deleteRequest("${ApiConstants.baseUrl}/drivers/${driver['_id']}");
                _fetchDriversData();
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Driver deleted successfully"), backgroundColor: Colors.green));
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

  // --- ADD DRIVER MODAL ---
  void _showAddDriverModal(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    final phoneController = TextEditingController();
    final licenseController = TextEditingController();

    final vehicleNumberController = TextEditingController();
    final capacityController = TextEditingController();

    String selectedVehicle = "Unassigned";
    String ownVehicleType = "Select Type";
    bool hasOwnVehicle = false;
    bool isSubmitting = false;

    List<String> vehicleOptions = ["Unassigned", ..._vehiclesMap.keys].toSet().toList();

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
            builder: (context, setModalState) {
              return Dialog(
                backgroundColor: Theme.of(context).cardColor, // 🔥 DYNAMIC MODAL BG
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                child: Container(
                  width: 500,
                  padding: const EdgeInsets.all(24),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text("Add Driver", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                            IconButton(icon: Icon(Icons.close, color: isDark ? Colors.white70 : Colors.black54), onPressed: () => Navigator.pop(context)),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _buildModalTextField(context, "DRIVER NAME", "e.g. Amit Singh", nameController),
                        const SizedBox(height: 15),
                        _buildModalTextField(context, "EMAIL", "e.g. amit@transport.com", emailController),
                        const SizedBox(height: 15),
                        _buildModalTextField(context, "PASSWORD", "••••••••", passwordController, isPassword: true),
                        const SizedBox(height: 15),
                        Row(
                          children: [
                            Expanded(child: _buildModalTextField(context, "PHONE NUMBER", "e.g. 9876543210", phoneController)),
                            const SizedBox(width: 15),
                            Expanded(child: _buildModalTextField(context, "LICENSE NUMBER", "e.g. RJ14DL001", licenseController)),
                          ],
                        ),

                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Divider(height: 1, color: isDark ? Colors.white10 : const Color(0xFFE0E0E0)),
                        ),

                        Text("Does Driver Have Own Vehicle?", style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: isDark ? Colors.grey.shade400 : Colors.blueGrey)),
                        Row(
                          children: [
                            Radio<bool>(
                              value: true,
                              groupValue: hasOwnVehicle,
                              activeColor: Colors.blue,
                              fillColor: WidgetStateProperty.resolveWith((states) => isDark ? Colors.grey.shade400 : Colors.blue),
                              onChanged: (val) => setModalState(() => hasOwnVehicle = val!),
                            ),
                            Text("Yes", style: TextStyle(fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black87)),
                            const SizedBox(width: 20),
                            Radio<bool>(
                              value: false,
                              groupValue: hasOwnVehicle,
                              activeColor: Colors.blue,
                              fillColor: WidgetStateProperty.resolveWith((states) => isDark ? Colors.grey.shade400 : Colors.blue),
                              onChanged: (val) => setModalState(() => hasOwnVehicle = val!),
                            ),
                            Text("No", style: TextStyle(fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black87)),
                          ],
                        ),
                        const SizedBox(height: 15),

                        if (hasOwnVehicle) ...[
                          Row(
                            children: [
                              Expanded(child: _buildModalTextField(context, "VEHICLE NUMBER", "e.g. RJ14AB1234", vehicleNumberController)),
                              const SizedBox(width: 15),
                              Expanded(
                                  child: _buildModalDropdown(
                                    context, "VEHICLE TYPE", ["Select Type", "Van", "Bus", "Truck", "Car", "Bike", "Scooty"], ownVehicleType,
                                        (val) => setModalState(() => ownVehicleType = val!),
                                  )
                              ),
                            ],
                          ),
                          const SizedBox(height: 15),
                          _buildModalTextField(context, "SEATING CAPACITY", "e.g. 50", capacityController),
                        ] else ...[
                          _buildModalDropdown(
                            context, "ASSIGN VEHICLE (OPTIONAL)", vehicleOptions, selectedVehicle,
                                (val) => setModalState(() => selectedVehicle = val!),
                          ),
                        ],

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
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryOrange,
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                elevation: 0,
                              ),
                              onPressed: isSubmitting ? null : () async {
                                if (nameController.text.trim().isEmpty || emailController.text.trim().isEmpty || passwordController.text.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Name, Email, and Password are required!"), backgroundColor: Colors.redAccent));
                                  return;
                                }
                                setModalState(() => isSubmitting = true);

                                try {
                                  Map<String, dynamic> body = {
                                    "name": nameController.text.trim(),
                                    "email": emailController.text.trim(),
                                    "password": passwordController.text,
                                    "driverPhone": phoneController.text.trim(),
                                    "licenseNo": licenseController.text.trim(),
                                    "hasOwnVehicle": hasOwnVehicle,
                                  };

                                  if (hasOwnVehicle) {
                                    body["vehicleNumber"] = vehicleNumberController.text.trim();
                                    body["vehicleType"] = ownVehicleType == "Select Type" ? "Van" : ownVehicleType;
                                    body["seatingCapacity"] = int.tryParse(capacityController.text.trim()) ?? 4;
                                  } else {
                                    if (selectedVehicle != "Unassigned" && _vehiclesMap.containsKey(selectedVehicle)) {
                                      body["assignedVehicle"] = _vehiclesMap[selectedVehicle];
                                    }
                                  }

                                  await ApiClient.postRequest("${ApiConstants.baseUrl}/drivers", body);

                                  if (!context.mounted) return;
                                  Navigator.pop(context);
                                  _fetchDriversData();
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Driver added successfully!"), backgroundColor: Colors.green));
                                } catch (e) {
                                  setModalState(() => isSubmitting = false);
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')), backgroundColor: Colors.redAccent));
                                }
                              },
                              child: isSubmitting
                                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                  : const Text("Add Driver", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        )
                      ],
                    ),
                  ),
                ),
              );
            }
        );
      },
    );
  }

  // --- EDIT DRIVER MODAL ---
  void _showEditDriverModal(BuildContext context, Map<String, dynamic> driver) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    String currentName = '';
    if (driver['user'] is Map) currentName = driver['user']['name'] ?? '';

    final nameController = TextEditingController(text: currentName);
    final phoneController = TextEditingController(text: driver['driverPhone'] ?? '');
    final licenseController = TextEditingController(text: driver['licenseNo'] ?? '');

    String selectedVehicle = "Unassigned";
    if (driver['assignedVehicle'] is Map) {
      var v = driver['assignedVehicle'];
      selectedVehicle = "${v['vehicleNumber']} | ${v['type'] ?? 'Vehicle'}";
    }

    bool isSubmitting = false;

    List<String> vehicleOptions = ["Unassigned", ..._vehiclesMap.keys].toSet().toList();
    if (!vehicleOptions.contains(selectedVehicle)) vehicleOptions.add(selectedVehicle);
    vehicleOptions = vehicleOptions.toSet().toList();

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
            builder: (context, setModalState) {
              return Dialog(
                backgroundColor: Theme.of(context).cardColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                child: Container(
                  width: 450,
                  padding: const EdgeInsets.all(24),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text("Edit Driver", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                            IconButton(icon: Icon(Icons.close, color: isDark ? Colors.white70 : Colors.black54), onPressed: () => Navigator.pop(context)),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _buildModalTextField(context, "DRIVER NAME", "", nameController),
                        const SizedBox(height: 15),
                        Row(
                          children: [
                            Expanded(child: _buildModalTextField(context, "PHONE NUMBER", "", phoneController)),
                            const SizedBox(width: 15),
                            Expanded(child: _buildModalTextField(context, "LICENSE NUMBER", "", licenseController)),
                          ],
                        ),
                        const SizedBox(height: 15),
                        _buildModalDropdown(
                            context, "ASSIGN VEHICLE", vehicleOptions, selectedVehicle,
                                (val) => setModalState(() => selectedVehicle = val!)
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
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryOrange,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                                elevation: 0,
                              ),
                              onPressed: isSubmitting ? null : () async {
                                if (nameController.text.trim().isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Driver Name is required!"), backgroundColor: Colors.redAccent));
                                  return;
                                }
                                setModalState(() => isSubmitting = true);

                                try {
                                  Map<String, dynamic> body = {
                                    "name": nameController.text.trim(),
                                    "driverPhone": phoneController.text.trim(),
                                    "licenseNo": licenseController.text.trim(),
                                  };

                                  if (selectedVehicle != "Unassigned" && _vehiclesMap.containsKey(selectedVehicle)) {
                                    body["assignedVehicle"] = _vehiclesMap[selectedVehicle];
                                  } else if (selectedVehicle == "Unassigned") {
                                    body["assignedVehicle"] = null;
                                  }

                                  await ApiClient.putRequest("${ApiConstants.baseUrl}/drivers/${driver['_id']}", body);

                                  if (!context.mounted) return;
                                  Navigator.pop(context);
                                  _fetchDriversData();
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Driver updated successfully!"), backgroundColor: Colors.green));
                                } catch (e) {
                                  setModalState(() => isSubmitting = false);
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')), backgroundColor: Colors.redAccent));
                                }
                              },
                              child: isSubmitting
                                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                  : const Text("Update Driver", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        )
                      ],
                    ),
                  ),
                ),
              );
            }
        );
      },
    );
  }

  Widget _buildModalTextField(BuildContext context, String label, String hint, TextEditingController controller, {bool isPassword = false}) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isDark ? Colors.grey.shade400 : Colors.blueGrey)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: isPassword,
          style: TextStyle(color: isDark ? Colors.white : Colors.black),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: isDark ? Colors.grey.shade600 : Colors.grey),
            filled: true,
            fillColor: isDark ? const Color(0xFF2A2A2A) : Colors.grey.shade50,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.grey.shade300)),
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
            border: Border.all(color: isDark ? Colors.white12 : Colors.
            grey.shade300),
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