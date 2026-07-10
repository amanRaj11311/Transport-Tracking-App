import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:convert';
import '../../core/constants/app_colors.dart';
import '../../api/api.dart';
import '../../api/api_constants.dart';

class RoutesPage extends StatefulWidget {
  const RoutesPage({super.key});

  @override
  State<RoutesPage> createState() => _RoutesPageState();
}

class _RoutesPageState extends State<RoutesPage> {
  bool _isLoading = true;
  String _errorMessage = '';
  List<dynamic> _routes = [];

  Map<String, String> _driverMap = {};
  Map<String, String> _idToDriverNameMap = {};
  Map<String, String> _driverVehicleMap = {};

  int _totalRoutes = 0;
  int _pendingRoutes = 0;
  int _runningRoutes = 0;
  int _completedRoutes = 0;
  int _cancelledRoutes = 0;

  // 🔥 GOOGLE MAPS API KEY (Replace this with your real key)
  final String _geoapifyApiKey = "cc21bd7797d64bdd9a76733ed084d5c7";

  @override
  void initState() {
    super.initState();
    _fetchRoutesData();
  }

  // --- GOOGLE PLACES AUTOCOMPLETE LOGIC ---
  Future<List<String>> _getPlaceSuggestions(String query) async {
    if (query.trim().isEmpty) return [];

    final String url = "https://api.geoapify.com/v1/geocode/autocomplete?text=${Uri.encodeComponent(query)}&apiKey=$_geoapifyApiKey&filter=countrycode:in&bias=proximity:75.7873,26.9124&limit=10";

    try {
      final request = await HttpClient().getUrl(Uri.parse(url));
      final response = await request.close();
      if (response.statusCode == 200) {
        final responseBody = await response.transform(utf8.decoder).join();
        final result = json.decode(responseBody);

        if (result['features'] != null) {
          // Extract formatted address aur Set() use kiya hai taaki duplicate results na aayein
          return (result['features'] as List).map((feature) {
            final props = feature['properties'];



            return "${props['address_line1']}, ${props['address_line2']}";
          })
              .where((address) => address.isNotEmpty)
              .toSet() // Remove exact duplicate suggestions
              .toList();
        }
      }
    } catch (e) {
      print("Geoapify Autocomplete Error: $e");
    }
    return [];
  }

  // --- 1. DYNAMIC API FETCH ---
  Future<void> _fetchRoutesData() async {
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
          _idToDriverNameMap.clear();
          _driverVehicleMap.clear();

          for (var d in driverRes['drivers']) {
            if (d['user'] is Map && d['user']['name'] != null) {
              String dName = d['user']['name'];
              String dId = d['_id'];

              _driverMap[dName] = dId;
              _idToDriverNameMap[dId] = dName;

              if (d['assignedVehicle'] is Map && d['assignedVehicle']['vehicleNumber'] != null) {
                _driverVehicleMap[dName] = d['assignedVehicle']['vehicleNumber'];
              } else {
                _driverVehicleMap[dName] = "No Vehicle Assigned";
              }
            }
          }
        }
      } catch (e) {
        print("Warning: Could not fetch drivers list for mapping: $e");
      }

      final response = await ApiClient.getRequest("${ApiConstants.baseUrl}/routes");

      if (mounted && response != null && response['success'] == true) {
        setState(() {
          _routes = response['routes'] ?? response['data'] ?? [];
          _calculateStats();
        });
      }
    } catch (e) {
      print("❌ [ROUTES PAGE ERROR]: $e");
      if (mounted) {
        setState(() => _errorMessage = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- 2. CALCULATE KPI STATS ---
  void _calculateStats() {
    _totalRoutes = _routes.length;
    _pendingRoutes = _routes.where((r) => r['status']?.toString().toLowerCase() == 'pending').length;
    _runningRoutes = _routes.where((r) {
      String s = r['status']?.toString().toLowerCase() ?? '';
      return s == 'active' || s == 'running' || s == 'in progress';
    }).length;
    _completedRoutes = _routes.where((r) => r['status']?.toString().toLowerCase() == 'completed').length;
    _cancelledRoutes = _routes.where((r) => r['status']?.toString().toLowerCase() == 'cancelled').length;
  }

  void _showErrorDialog(BuildContext context, String message) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.error_outline, color: Colors.redAccent, size: 28),
            SizedBox(width: 10),
            Text("Error", style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(message, style: TextStyle(fontSize: 15, color: isDark ? Colors.white70 : Colors.black87)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text("OK", style: TextStyle(color: isDark ? Colors.grey.shade300 : Colors.blueGrey, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    double width = MediaQuery.of(context).size.width;
    bool isMobile = width < 900;
    bool isTablet = width >= 900 && width < 1200;
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        onRefresh: _fetchRoutesData,
        color: AppColors.primaryOrange,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Route Management", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
              Text("Create, edit, and track all transportation routes.", style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey, fontSize: 14)),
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
                    crossAxisCount: isMobile ? 2 : (isTablet ? 3 : 5),
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    mainAxisExtent: 100,
                  ),
                  children: [
                    _buildStatCard("Total Routes", _totalRoutes.toString(), Icons.alt_route, const [Color(0xFF4A90E2), Color(0xFF3F51B5)], isMobile),
                    _buildStatCard("Pending", _pendingRoutes.toString(), Icons.pending_actions, const [Color(0xFFFF7E5F), Color(0xFFFEB47B)], isMobile),
                    _buildStatCard("Running", _runningRoutes.toString(), Icons.directions_bus, const [Color(0xFF2ECC71), Color(0xFF27AE60)], isMobile),
                    _buildStatCard("Completed", _completedRoutes.toString(), Icons.check_circle_outline, const [Color(0xFF9B59B6), Color(0xFF8E44AD)], isMobile),
                    _buildStatCard("Cancelled", _cancelledRoutes.toString(), Icons.cancel_outlined, const [Color(0xFFE74C3C), Color(0xFFC0392B)], isMobile),
                  ],
                ),
                const SizedBox(height: 30),

                // --- LIST HEADER & ADD BUTTON ---
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.map_outlined, color: isDark ? Colors.grey.shade400 : Colors.blueGrey, size: 22),
                        const SizedBox(width: 10),
                        Text("All Routes", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: isDark ? Colors.grey.shade300 : Colors.blueGrey)),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                              color: Theme.of(context).cardColor,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: isDark ? Colors.white12 : Colors.grey.shade300)
                          ),
                          child: Text(_totalRoutes.toString(), style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.black54)),
                        )
                      ],
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _showAddRouteModal(context),
                      icon: const Icon(Icons.add, color: Colors.white, size: 18),
                      label: const Text("Add Route", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2ECC71),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        elevation: 0,
                      ),
                    )
                  ],
                ),
                const SizedBox(height: 20),

                // --- ROUTE CARDS GRID ---
                _routes.isEmpty
                    ? Center(child: Padding(padding: const EdgeInsets.all(40), child: Text("No routes found.", style: TextStyle(color: isDark ? Colors.grey.shade500 : Colors.grey))))
                    : GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: isMobile ? 1 : (isTablet ? 2 : 3),
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    mainAxisExtent: 220,
                  ),
                  itemCount: _routes.length,
                  itemBuilder: (context, index) {
                    return _buildRouteCard(context, _routes[index]);
                  },
                ),
              ]
            ],
          ),
        ),
      ),
    );
  }

  // --- MODERN NATIVE ROUTE CARD ---
  Widget _buildRouteCard(BuildContext context, Map<String, dynamic> route) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    String rName = route['routeName'] ?? 'Unknown Route';
    String rId = route['_id']?.toString().substring(0, 5) ?? 'N/A';
    String pickup = route['pickupPoint'] ?? '--';
    String drop = route['dropPoint'] ?? '--';
    String status = route['status'] ?? 'Pending';

    String driverName = 'Unassigned';
    var driverData = route['assignedDriver'] ?? route['assignedDriverId'];

    if (driverData is Map && driverData['user'] is Map) {
      driverName = driverData['user']['name'] ?? 'Unassigned';
    } else if (driverData is String && _idToDriverNameMap.containsKey(driverData)) {
      driverName = _idToDriverNameMap[driverData]!;
    }

    Color statusColor = Colors.grey;
    String statusLower = status.toLowerCase();
    bool isLocked = false;

    if (statusLower == 'active' || statusLower == 'in progress' || statusLower == 'running') {
      statusColor = Colors.green;
      isLocked = true;
    } else if (statusLower == 'completed') {
      statusColor = Colors.purple;
      isLocked = true;
    } else if (statusLower == 'pending') {
      statusColor = Colors.orange;
    } else if (statusLower == 'cancelled') {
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(rName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                    Text("ID: $rId", style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade500, fontSize: 12, fontWeight: FontWeight.w600)),
                  ],
                ),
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
              const Icon(Icons.my_location, size: 16, color: Colors.blueAccent),
              const SizedBox(width: 8),
              Expanded(child: Text(pickup, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: isDark ? Colors.grey.shade300 : Colors.blueGrey))),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 7),
            child: SizedBox(height: 12, child: VerticalDivider(color: isDark ? Colors.white24 : Colors.grey, thickness: 1)),
          ),
          Row(
            children: [
              const Icon(Icons.location_on, size: 16, color: Colors.redAccent),
              const SizedBox(width: 8),
              Expanded(child: Text(drop, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: isDark ? Colors.grey.shade300 : Colors.blueGrey))),
            ],
          ),

          const Spacer(),
          Divider(height: 1, color: isDark ? Colors.white10 : const Color(0xFFF0F0F0)),
          const SizedBox(height: 12),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    CircleAvatar(radius: 12, backgroundColor: Colors.blue.withOpacity(0.2), child: const Icon(Icons.person, size: 14, color: Colors.blue)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(driverName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: isDark ? Colors.grey.shade300 : Colors.blueGrey))),
                  ],
                ),
              ),
              Row(
                children: [
                  _actionIcon(
                      Icons.edit,
                      isLocked ? Colors.grey.shade500 : Colors.blue,
                          () {
                        if (isLocked) {
                          _showErrorDialog(context, "Cannot edit a route that is '$status'.");
                        } else {
                          _showEditRouteModal(context, route);
                        }
                      }
                  ),
                  const SizedBox(width: 6),
                  _actionIcon(Icons.delete_outline, Colors.redAccent, () => _confirmDeleteRoute(context, route, rName)),
                ],
              )
            ],
          )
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
                Text(value, style: TextStyle(color: Colors.white, fontSize: isMobile ? 20 : 24, fontWeight: FontWeight.bold, height: 1.1)),
                const SizedBox(height: 2),
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: isMobile ? 10 : 12, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteRoute(BuildContext context, Map<String, dynamic> route, String name) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Delete Route?"),
        content: Text("Are you sure you want to delete '$name'? This action cannot be undone.", style: TextStyle(color: isDark ? Colors.white70 : Colors.black87)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              Navigator.pop(ctx);
              setState(() => _isLoading = true);
              try {
                await ApiClient.deleteRequest("${ApiConstants.baseUrl}/routes/${route['_id']}");
                _fetchRoutesData();
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Route deleted successfully"), backgroundColor: Colors.green));
              } catch (e) {
                setState(() => _isLoading = false);
                _showErrorDialog(context, e.toString().replaceFirst('Exception: ', ''));
              }
            },
            child: const Text("Delete", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // --- ADD ROUTE MODAL ---
  void _showAddRouteModal(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    final nameController = TextEditingController();
    final pickupController = TextEditingController();
    final dropController = TextEditingController();

    String selectedDriver = "Select Driver";
    bool isSubmitting = false;

    List<String> driverOptions = ["Select Driver", ..._driverMap.keys].toSet().toList();

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
            builder: (context, setModalState) {
              String assignedVehicleStr = "No Vehicle Assigned";
              if (selectedDriver != "Select Driver" && _driverVehicleMap.containsKey(selectedDriver)) {
                assignedVehicleStr = _driverVehicleMap[selectedDriver]!;
              }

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
                            Text("Add Route", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                            IconButton(icon: Icon(Icons.close, color: isDark ? Colors.white70 : Colors.black54), onPressed: () => Navigator.pop(context)),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _buildModalTextField(context, "ROUTE NAME", "e.g. City Center Route", nameController),
                        const SizedBox(height: 15),

                        // 🔥 REPLACED WITH GOOGLE AUTOCOMPLETE
                        _buildModalAutocompleteField(context, "PICKUP POINT", "Search pickup location...", pickupController),
                        const SizedBox(height: 15),

                        // 🔥 REPLACED WITH GOOGLE AUTOCOMPLETE
                        _buildModalAutocompleteField(context, "DROP POINT", "Search drop location...", dropController),
                        const SizedBox(height: 15),

                        _buildModalDropdown(
                          context, "ASSIGN DRIVER", driverOptions, selectedDriver,
                              (val) => setModalState(() => selectedDriver = val!),
                        ),
                        const SizedBox(height: 15),

                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("ASSIGNED VEHICLE", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isDark ? Colors.grey.shade400 : Colors.blueGrey)),
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              decoration: BoxDecoration(
                                  color: isDark ? Colors.white10 : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: isDark ? Colors.white12 : Colors.grey.shade200)
                              ),
                              child: Text(assignedVehicleStr, style: TextStyle(color: isDark ? Colors.grey.shade300 : Colors.grey.shade600, fontWeight: FontWeight.w500)),
                            ),
                          ],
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
                                backgroundColor: const Color(0xFF2ECC71),
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                elevation: 0,
                              ),
                              onPressed: isSubmitting ? null : () async {
                                if (nameController.text.trim().isEmpty || pickupController.text.trim().isEmpty || dropController.text.trim().isEmpty || selectedDriver == "Select Driver") {
                                  _showErrorDialog(context, "All fields are required.");
                                  return;
                                }

                                setModalState(() => isSubmitting = true);

                                try {
                                  Map<String, dynamic> body = {
                                    "routeName": nameController.text.trim(),
                                    "pickupPoint": pickupController.text.trim(),
                                    "dropPoint": dropController.text.trim(),
                                    "status": "Pending",
                                    "assignedDriver": _driverMap[selectedDriver],
                                  };

                                  await ApiClient.postRequest("${ApiConstants.baseUrl}/routes", body);

                                  if (!context.mounted) return;
                                  Navigator.pop(context);
                                  _fetchRoutesData();
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Route added successfully!"), backgroundColor: Colors.green));
                                } catch (e) {
                                  setModalState(() => isSubmitting = false);
                                  _showErrorDialog(context, e.toString().replaceFirst('Exception: ', ''));
                                }
                              },
                              child: isSubmitting
                                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                  : const Text("Save Route", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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

  // --- EDIT ROUTE MODAL ---
  void _showEditRouteModal(BuildContext context, Map<String, dynamic> route) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    final nameController = TextEditingController(text: route['routeName'] ?? '');
    final pickupController = TextEditingController(text: route['pickupPoint'] ?? '');
    final dropController = TextEditingController(text: route['dropPoint'] ?? '');

    String selectedDriver = "Select Driver";
    var driverData = route['assignedDriver'] ?? route['assignedDriverId'];
    if (driverData is Map && driverData['user'] is Map && driverData['user']['name'] != null) {
      selectedDriver = driverData['user']['name'];
    } else if (driverData is String && _idToDriverNameMap.containsKey(driverData)) {
      selectedDriver = _idToDriverNameMap[driverData]!;
    }

    String currentStatus = route['status'] ?? 'Pending';
    List<String> statusOptions = [currentStatus, "Pending", "In Progress", "Completed", "Cancelled"].toSet().toList();

    bool isSubmitting = false;

    List<String> driverOptions = ["Select Driver", ..._driverMap.keys].toSet().toList();
    if (!driverOptions.contains(selectedDriver)) driverOptions.add(selectedDriver);
    driverOptions = driverOptions.toSet().toList();

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
            builder: (context, setModalState) {
              String assignedVehicleStr = "No Vehicle Assigned";
              if (selectedDriver != "Select Driver" && _driverVehicleMap.containsKey(selectedDriver)) {
                assignedVehicleStr = _driverVehicleMap[selectedDriver]!;
              }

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
                            Text("Edit Route", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                            IconButton(icon: Icon(Icons.close, color: isDark ? Colors.white70 : Colors.black54), onPressed: () => Navigator.pop(context)),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _buildModalTextField(context, "ROUTE NAME", "", nameController),
                        const SizedBox(height: 15),

                        // 🔥 REPLACED WITH GOOGLE AUTOCOMPLETE
                        _buildModalAutocompleteField(context, "PICKUP POINT", "", pickupController),
                        const SizedBox(height: 15),

                        // 🔥 REPLACED WITH GOOGLE AUTOCOMPLETE
                        _buildModalAutocompleteField(context, "DROP POINT", "", dropController),
                        const SizedBox(height: 15),

                        _buildModalDropdown(
                            context, "ASSIGN DRIVER", driverOptions, selectedDriver,
                                (val) => setModalState(() => selectedDriver = val!)
                        ),
                        const SizedBox(height: 15),

                        _buildModalDropdown(
                            context, "STATUS", statusOptions, currentStatus,
                                (val) => setModalState(() => currentStatus = val!)
                        ),
                        const SizedBox(height: 15),

                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("ASSIGNED VEHICLE", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isDark ? Colors.grey.shade400 : Colors.blueGrey)),
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              decoration: BoxDecoration(
                                  color: isDark ? Colors.white10 : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: isDark ? Colors.white12 : Colors.grey.shade200)
                              ),
                              child: Text(assignedVehicleStr, style: TextStyle(color: isDark ? Colors.grey.shade300 : Colors.grey.shade600, fontWeight: FontWeight.w500)),
                            ),
                          ],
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
                                backgroundColor: const Color(0xFF2ECC71),
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                elevation: 0,
                              ),
                              onPressed: isSubmitting ? null : () async {
                                if (nameController.text.trim().isEmpty || pickupController.text.trim().isEmpty || dropController.text.trim().isEmpty || selectedDriver == "Select Driver") {
                                  _showErrorDialog(context, "All fields are required.");
                                  return;
                                }

                                setModalState(() => isSubmitting = true);

                                try {
                                  Map<String, dynamic> body = {
                                    "routeName": nameController.text.trim(),
                                    "pickupPoint": pickupController.text.trim(),
                                    "dropPoint": dropController.text.trim(),
                                    "status": currentStatus,
                                    "assignedDriver": _driverMap[selectedDriver]
                                  };

                                  await ApiClient.putRequest("${ApiConstants.baseUrl}/routes/${route['_id']}", body);

                                  if (!context.mounted) return;
                                  Navigator.pop(context);
                                  _fetchRoutesData();
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Route updated successfully!"), backgroundColor: Colors.green));
                                } catch (e) {
                                  setModalState(() => isSubmitting = false);
                                  _showErrorDialog(context, e.toString().replaceFirst('Exception: ', ''));
                                }
                              },
                              child: isSubmitting
                                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                  : const Text("Update Route", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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

  // --- 🔥 NEW: GOOGLE MAPS AUTOCOMPLETE FIELD ---
  Widget _buildModalAutocompleteField(BuildContext context, String label, String hint, TextEditingController externalController) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isDark ? Colors.grey.shade400 : Colors.blueGrey)),
        const SizedBox(height: 8),
        Autocomplete<String>(
          initialValue: TextEditingValue(text: externalController.text),
          optionsBuilder: (TextEditingValue textEditingValue) async {
            externalController.text = textEditingValue.text; // Sync manual typing
            if (textEditingValue.text.length < 3) {
              return const Iterable<String>.empty();
            }
            return await _getPlaceSuggestions(textEditingValue.text);
          },
          onSelected: (String selection) {
            externalController.text = selection;
          },
          fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
            // Keep internal Autocomplete controller synced with our external controller
            if (controller.text.isEmpty && externalController.text.isNotEmpty) {
              controller.text = externalController.text;
            }
            controller.addListener(() {
              externalController.text = controller.text;
            });

            return TextField(
              controller: controller,
              focusNode: focusNode,
              onEditingComplete: onEditingComplete,
              style: TextStyle(color: isDark ? Colors.white : Colors.black),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(color: isDark ? Colors.grey.shade600 : Colors.grey),
                prefixIcon: Icon(Icons.location_city, color: isDark ? Colors.grey.shade500 : Colors.grey, size: 20),
                filled: true,
                fillColor: isDark ? const Color(0xFF2A2A2A) : Colors.grey.shade50,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.grey.shade300)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.grey.shade300)),
              ),
            );
          },
          optionsViewBuilder: (context, onSelected, options) {
            return Align(
              alignment: Alignment.topLeft,
              child: Material(
                elevation: 8.0,
                borderRadius: BorderRadius.circular(12),
                color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
                child: SizedBox(
                  width: 402, // Fits nicely under the modal input field
                  child: ListView.separated(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    itemCount: options.length,
                    separatorBuilder: (context, index) => Divider(height: 1, color: isDark ? Colors.white10 : Colors.grey.shade200),
                    itemBuilder: (BuildContext context, int index) {
                      final String option = options.elementAt(index);
                      return InkWell(
                        onTap: () => onSelected(option),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Row(
                            children: [
                              const Icon(Icons.place, size: 18, color: Colors.blueAccent),
                              const SizedBox(width: 12),
                              Expanded(child: Text(option, style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 13))),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildModalTextField(BuildContext context, String label, String hint, TextEditingController controller) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isDark ? Colors.grey.shade400 : Colors.blueGrey)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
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