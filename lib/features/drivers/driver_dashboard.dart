import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_colors.dart';
import '../../api/api.dart';
import '../../api/api_constants.dart';

class DriverDashboardPage extends StatefulWidget {
  const DriverDashboardPage({super.key});

  @override
  State<DriverDashboardPage> createState() => _DriverDashboardPageState();
}

class _DriverDashboardPageState extends State<DriverDashboardPage> {
  bool _isLoading = true;
  String _errorMessage = '';

  // Driver State
  String _driverName = "Loading...";
  String? _driverId;
  bool _isOnDuty = false;

  // Lists
  List<dynamic> _assignedRoutes = [];
  List<dynamic> _myLogs = [];

  // Live Tracking Socket & Stream
  IO.Socket? _socket;
  StreamSubscription<Position>? _positionStream;

  @override
  void initState() {
    super.initState();
    _fetchDashboardData();
  }

  @override
  void dispose() {
    _stopLocationTracking();
    super.dispose();
  }

  // --- 1. DYNAMIC API FETCHING (NO /AUTH/ME - OPTIMIZED) ---
  Future<void> _fetchDashboardData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    await ApiClient.initSession();

    final prefs = await SharedPreferences.getInstance();
    String storedUserId = prefs.getString('user_id') ?? prefs.getString('userId') ?? '';
    String targetId = prefs.getString('driver_id') ?? prefs.getString('driverId') ?? storedUserId;

    if (mounted) {
      setState(() {
        _driverName = prefs.getString('user_name') ?? prefs.getString('userName') ?? 'Driver';
        _driverId = targetId;
      });
    }

    bool dutyStatus = false;
    List<dynamic> fetchedRoutes = [];

    // STAGE 1: FETCH LOGS TO GET ACCURATE DUTY STATUS
    try {
      final logsRes = await ApiClient.getRequest("${ApiConstants.baseUrl}/duty/my-logs");
      if (logsRes != null && logsRes['success'] == true) {
        List fetchedLogs = logsRes['logs'] ?? [];
        if (mounted) setState(() => _myLogs = fetchedLogs);

        if (fetchedLogs.any((log) => log['status'] == 'Active')) {
          dutyStatus = true;
        }
      }
    } catch (e) {
      print("❌ [Logs Fetch Error]: $e");
    }

    // STAGE 2: DIRECT ROUTE FETCH
    if (targetId.isNotEmpty) {
      try {
        final driverRes = await ApiClient.getRequest("${ApiConstants.baseUrl}/drivers/driver/$targetId");

        if (driverRes != null) {
          var driverData = driverRes['driver'] ?? driverRes['data'] ?? {};

          List<String> routeIdsToFetch = [];
          if (driverData['assignedRoute'] != null) {
            routeIdsToFetch.add(driverData['assignedRoute'].toString());
          } else if (driverData['assignedRoutes'] is List) {
            routeIdsToFetch = (driverData['assignedRoutes'] as List).map((e) => e.toString()).toList();
          }

          for (String rId in routeIdsToFetch) {
            if (rId.isNotEmpty && rId != 'null') {
              try {
                final routeRes = await ApiClient.getRequest("${ApiConstants.baseUrl}/routes/$rId");
                if (routeRes != null && routeRes['success'] == true) {
                  var rData = routeRes['route'] ?? routeRes['data'];
                  if (rData != null) fetchedRoutes.add(rData);
                }
              } catch (e) {
                print("Warning: Backend failed on Route $rId. Error: $e");
              }
            }
          }
        }
      } catch (e) {
        print("Warning: Direct Driver fetch failed, triggering fallback sweep. $e");
      }

      // STAGE 3: FALLBACK SWEEP
      if (fetchedRoutes.isEmpty) {
        try {
          final allRoutesRes = await ApiClient.getRequest("${ApiConstants.baseUrl}/routes");
          List allRoutesList = allRoutesRes?['routes'] ?? allRoutesRes?['data'] ?? [];

          for (var route in allRoutesList) {
            var assignedTo = route['assignedDriver'] ?? route['assignedDriverId'];
            String aDriverId = assignedTo is Map ? (assignedTo['_id'] ?? '').toString() : assignedTo?.toString() ?? '';
            String aUserId = (assignedTo is Map && assignedTo['user'] is Map) ? (assignedTo['user']['_id'] ?? '').toString() : '';

            if ((targetId.isNotEmpty && aDriverId == targetId) || (storedUserId.isNotEmpty && aUserId == storedUserId)) {
              fetchedRoutes.add(route);
            }
          }
        } catch (e) {
          print("❌ [Fallback Sweep Failed]: $e");
        }
      }
    }

    if (mounted) {
      setState(() {
        _isOnDuty = dutyStatus;
        _assignedRoutes = fetchedRoutes;
      });
    }

    _evaluateLocationTracking();

    if (mounted) setState(() => _isLoading = false);
  }

  // --- 🔥 LIVE LOCATION SHARING LOGIC ---
  void _evaluateLocationTracking() {
    bool isSharing = _isOnDuty && _assignedRoutes.any((r) => r['status'] == 'In Progress' || r['status'] == 'Active');

    if (isSharing) {
      _startLocationTracking();
    } else {
      _stopLocationTracking();
    }
  }

  Future<bool> _requestLocationPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _showErrorDialog("Location services are disabled. Please enable GPS in your phone settings.");
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _showErrorDialog("Location permissions are denied. Cannot start tracking.");
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      _showErrorDialog("Location permissions are permanently denied. Please allow them from Phone Settings.");
      return false;
    }
    return true;
  }

  Future<void> _startLocationTracking() async {
    if (_positionStream != null) return;

    bool hasPermission = await _requestLocationPermission();
    if (!hasPermission) return;

    if (_socket == null) {
      String socketUrl = ApiConstants.baseUrl.replaceAll('/api', '');
      _socket = IO.io(socketUrl, <String, dynamic>{
        'transports': ['websocket'],
        'autoConnect': true,
      });

      _socket?.onConnect((_) {
        print("🟢 Live Tracking Socket Connected");
        if (_driverId != null && _driverId!.isNotEmpty) {
          _socket?.emit("registerDriver", _driverId);
        }
      });
    }

    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 10),
    ).listen((Position position) {
      if (_socket != null && _driverId != null) {
        _socket!.emit("updateLocation", {
          "driverId": _driverId,
          "latitude": position.latitude,
          "longitude": position.longitude,
          "speed": position.speed,
          "heading": position.heading,
          "accuracy": position.accuracy,
        });
        print("📍 Location Sent: ${position.latitude}, ${position.longitude}");
      }
    });
  }

  void _stopLocationTracking() {
    _positionStream?.cancel();
    _positionStream = null;
    _socket?.disconnect();
    _socket = null;
    print("🛑 Live Tracking Stopped");
  }

  // --- DUTY TOGGLE LOGIC ---
  Future<void> _toggleDutyStatus() async {
    setState(() => _isLoading = true);
    try {
      if (_isOnDuty) {
        bool hasActiveRoutes = _assignedRoutes.any((r) => r['status'] == 'Accepted' || r['status'] == 'In Progress');
        if (hasActiveRoutes) {
          setState(() => _isLoading = false);
          return _showErrorDialog("Please complete or cancel your active routes before checking out.");
        }
        await ApiClient.putRequest("${ApiConstants.baseUrl}/duty/checkout", {});
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Checked out successfully"), backgroundColor: Colors.green));
      } else {
        await ApiClient.postRequest("${ApiConstants.baseUrl}/duty/checkin", {});
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Checked in successfully"), backgroundColor: Colors.green));
      }
      await _fetchDashboardData();
    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorDialog(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  // --- ROUTE LIFECYCLE CONTROLLER ---
  Future<void> _updateRouteStatus(String routeId, String action) async {
    setState(() => _isLoading = true);
    try {
      await ApiClient.patchRequest("${ApiConstants.baseUrl}/routes/$routeId/$action", {});
      String displayMsg = action == "complete" ? "completed" : "${action}ed";
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Route $displayMsg successfully!"), backgroundColor: Colors.green));
      await _fetchDashboardData();
    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorDialog("Failed to perform action: ${e.toString().replaceFirst('Exception: ', '')}");
    }
  }

  void _handleAcceptRoute(String routeId) {
    if (!_isOnDuty) return _showErrorDialog("You must check in (On Duty) before accepting a route.");
    _updateRouteStatus(routeId, "accept");
  }

  Future<void> _handleStartRoute(String routeId) async {
    if (!_isOnDuty) return _showErrorDialog("You must check in (On Duty) before starting a route.");
    bool hasPermission = await _requestLocationPermission();
    if (!hasPermission) return;
    _updateRouteStatus(routeId, "start");
  }

  void _handleCompleteRoute(String routeId) {
    if (!_isOnDuty) return _showErrorDialog("You must check in (On Duty) before completing a route.");
    _updateRouteStatus(routeId, "complete");
  }

  void _confirmCancelRoute(String routeId) {
    if (!_isOnDuty) return _showErrorDialog("You must check in (On Duty) before cancelling a route.");
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text("Cancel Route?", style: TextStyle(color: isDark ? Colors.white : Colors.black)),
        content: Text("Are you sure you want to cancel this route?", style: TextStyle(color: isDark ? Colors.white70 : Colors.black87)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("No", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () {
              Navigator.pop(ctx);
              _updateRouteStatus(routeId, "cancel");
            },
            child: const Text("Yes, Cancel", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // --- UI HELPERS ---
  String _formatApiDate(String? isoDateString) {
    if (isoDateString == null || isoDateString.isEmpty || isoDateString == 'null') return "On Duty";
    try {
      DateTime dt = DateTime.parse(isoDateString).toLocal();
      return DateFormat('M/d/yyyy, h:mm a').format(dt);
    } catch (e) {
      return "--";
    }
  }

  void _showErrorDialog(String message) {
    bool isDark = Theme.of(context).brightness == Brightness.dark || Theme.of(context).scaffoldBackgroundColor == const Color(0xFF121212);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.error_outline, color: Colors.redAccent, size: 28),
            SizedBox(width: 10),
            Text("Action Required", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent)),
          ],
        ),
        content: Text(message, style: TextStyle(fontSize: 15, color: isDark ? Colors.white70 : Colors.black87)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text("OK", style: TextStyle(color: isDark ? Colors.grey.shade300 : Colors.blueGrey, fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark || Theme.of(context).scaffoldBackgroundColor == const Color(0xFF121212);
    Color cardColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;

    // Responsive breakpoints
    double screenWidth = MediaQuery.of(context).size.width;
    bool isMobile = screenWidth < 600;
    bool isTablet = screenWidth >= 600 && screenWidth < 1024;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0B0B0B) : const Color(0xFFF6F7FB),
      body: RefreshIndicator(
        onRefresh: _fetchDashboardData,
        color: AppColors.primaryOrange,
        child: _isLoading && _driverName == "Loading..."
            ? const Center(child: CircularProgressIndicator(color: AppColors.primaryOrange))
            : Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 1200), // Max width for large screens
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.all(isMobile ? 16 : 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Driver Dashboard", style: TextStyle(fontSize: isMobile ? 24 : 28, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                  Text("Welcome Back, $_driverName", style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey, fontSize: isMobile ? 14 : 16)),
                  SizedBox(height: isMobile ? 20 : 25),

                  if (_errorMessage.isNotEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.red.shade200)),
                      child: Text("Error: $_errorMessage", style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                    ),

                  // TOP CARDS: Responsive Layout
                  if (isMobile)
                    Column(
                      children: [
                        _buildDutyStatusCard(isDark, cardColor),
                        const SizedBox(height: 16),
                        _buildLiveLocationCard(isDark, cardColor),
                      ],
                    )
                  else
                    Row(
                      children: [
                        Expanded(child: _buildDutyStatusCard(isDark, cardColor)),
                        const SizedBox(width: 20),
                        Expanded(child: _buildLiveLocationCard(isDark, cardColor)),
                      ],
                    ),

                  SizedBox(height: isMobile ? 24 : 30),

                  Row(
                    children: [
                      Icon(Icons.map_outlined, color: isDark ? Colors.grey.shade400 : Colors.blueGrey, size: isMobile ? 20 : 22),
                      const SizedBox(width: 10),
                      Text("My Assigned Routes", style: TextStyle(fontWeight: FontWeight.bold, fontSize: isMobile ? 16 : 18, color: isDark ? Colors.grey.shade300 : Colors.blueGrey)),
                    ],
                  ),
                  SizedBox(height: isMobile ? 12 : 16),

                  _buildAssignedRoutesSection(isDark, cardColor, isMobile, isTablet),

                  SizedBox(height: isMobile ? 30 : 40),

                  Row(
                    children: [
                      Icon(Icons.history_rounded, color: isDark ? Colors.grey.shade400 : Colors.blueGrey, size: isMobile ? 20 : 22),
                      const SizedBox(width: 10),
                      Text("My Duty Records", style: TextStyle(fontWeight: FontWeight.bold, fontSize: isMobile ? 16 : 18, color: isDark ? Colors.grey.shade300 : Colors.blueGrey)),
                    ],
                  ),
                  SizedBox(height: isMobile ? 12 : 16),
                  _buildPersonalLogsGrid(isDark, isMobile, isTablet, cardColor),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --- DUTY STATUS CARD ---
  Widget _buildDutyStatusCard(bool isDark, Color cardColor) {
    return Container(
      padding: EdgeInsets.all(MediaQuery.of(context).size.width < 600 ? 16 : 24),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.04), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: _isOnDuty ? Colors.green.withOpacity(0.1) : Colors.redAccent.withOpacity(0.1),
            child: Icon(_isOnDuty ? Icons.fingerprint : Icons.cancel_outlined, color: _isOnDuty ? Colors.green : Colors.redAccent, size: 30),
          ),
          const SizedBox(height: 16),
          Text("Duty Status", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
          const SizedBox(height: 4),
          Text(
              _isOnDuty ? "ON DUTY" : "OFF DUTY",
              style: TextStyle(color: _isOnDuty ? Colors.green : Colors.redAccent, fontWeight: FontWeight.bold, letterSpacing: 1.2)
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 45,
            child: ElevatedButton.icon(
              icon: Icon(_isOnDuty ? Icons.logout : Icons.login, color: Colors.white, size: 18),
              label: Text(_isOnDuty ? "Check Out" : "Check In", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: _isOnDuty ? Colors.redAccent : const Color(0xFF2ECC71),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              onPressed: _isLoading ? null : _toggleDutyStatus,
            ),
          )
        ],
      ),
    );
  }

  // --- LIVE LOCATION CARD ---
  Widget _buildLiveLocationCard(bool isDark, Color cardColor) {
    bool isSharing = _isOnDuty && _assignedRoutes.any((r) => r['status'] == 'In Progress' || r['status'] == 'Active');
    bool isMobile = MediaQuery.of(context).size.width < 600;

    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.04), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: Colors.blue.withOpacity(0.1),
            child: const Icon(Icons.location_on, color: Colors.blue, size: 30),
          ),
          const SizedBox(height: 16),
          Text("Live Location", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
          const SizedBox(height: 4),
          Text(
              isSharing ? "SHARING ACTIVE" : "STANDBY",
              style: TextStyle(color: isSharing ? Colors.blue : Colors.blueGrey, fontWeight: FontWeight.bold, letterSpacing: 1.2)
          ),
          const SizedBox(height: 24),
          Text(
            isSharing
                ? "Your location is being shared with dispatch."
                : "Location tracking starts automatically when a route is In Progress.",
            textAlign: TextAlign.center,
            style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600, fontSize: 13),
          )
        ],
      ),
    );
  }

  // --- ASSIGNED ROUTES SECTION ---
  Widget _buildAssignedRoutesSection(bool isDark, Color cardColor, bool isMobile, bool isTablet) {
    List activeRoutes = _assignedRoutes;

    if (activeRoutes.isEmpty) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.all(isMobile ? 24 : 40),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isDark ? Colors.white12 : Colors.grey.shade200, style: BorderStyle.solid),
        ),
        child: Column(
          children: [
            Icon(Icons.map, size: 50, color: isDark ? Colors.white24 : Colors.grey.shade300),
            const SizedBox(height: 16),
            Text("No routes assigned right now.", style: TextStyle(color: isDark ? Colors.grey.shade500 : Colors.grey, fontSize: 16, fontWeight: FontWeight.w500)),
          ],
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isMobile ? 1 : (isTablet ? 2 : 3), // Responsive columns
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        mainAxisExtent: 320, // Slightly increased to fit content nicely
      ),
      itemCount: activeRoutes.length,
      itemBuilder: (context, index) {
        return _buildSingleRouteCard(activeRoutes[index], isDark, cardColor, isMobile);
      },
    );
  }

  // --- SINGLE ROUTE CARD WIDGET ---
  Widget _buildSingleRouteCard(Map<String, dynamic> route, bool isDark, Color cardColor, bool isMobile) {
    String rName = route['routeName'] ?? 'Unknown Route';
    String fullId = route['_id'];
    String rId = fullId.length >= 6 ? fullId.substring(fullId.length - 6) : fullId;
    String pickup = route['pickupPoint'] ?? '--';
    String drop = route['dropPoint'] ?? '--';
    String status = route['status'] ?? 'Pending';

    bool isPending = status == 'Pending' || status.isEmpty;
    bool isAccepted = status == 'Accepted';
    bool isInProgress = status == 'In Progress';

    Color statusColor = isPending ? Colors.blueGrey : (isAccepted ? const Color(0xFF8E24AA) : (isInProgress ? const Color(0xFF4A90E2) : Colors.green));

    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isInProgress ? Colors.blue.withOpacity(0.3) : Colors.transparent, width: 2),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.04), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("ID: $rId", style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600, fontWeight: FontWeight.bold, fontSize: 12)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8), border: Border.all(color: statusColor.withOpacity(0.2))),
                child: Text(status.toUpperCase(), style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 10, letterSpacing: 0.5)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(rName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
          const SizedBox(height: 16),

          Row(
            children: [
              const Icon(Icons.my_location, size: 16, color: Colors.blueAccent),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("PICKUP", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
                    Text(pickup, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isDark ? Colors.grey.shade300 : Colors.blueGrey)),
                  ],
                ),
              ),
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("DROPOFF", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
                    Text(drop, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isDark ? Colors.grey.shade300 : Colors.blueGrey)),
                  ],
                ),
              ),
            ],
          ),

          const Spacer(),

          if (isPending) _buildMainActionButton("Accept Route", const Color(0xFF8E24AA), () => _handleAcceptRoute(fullId)),
          if (isAccepted) _buildMainActionButton("Start Route", const Color(0xFF4A90E2), () => _handleStartRoute(fullId)),
          if (isInProgress) _buildMainActionButton("Mark as Completed", const Color(0xFF1E293B), () => _handleCompleteRoute(fullId)),

          if (status != 'Completed' && status != 'Cancelled') ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 38,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.redAccent), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                onPressed: _isLoading ? null : () => _confirmCancelRoute(fullId),
                child: const Text("Cancel Route", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 13)),
              ),
            ),
          ]
        ],
      ),
    );
  }

  Widget _buildMainActionButton(String text, Color bgColor, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 42,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(backgroundColor: bgColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), elevation: 0),
        onPressed: _isLoading ? null : onPressed,
        child: Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
      ),
    );
  }

  // --- PERSONAL DUTY LOGS GRID ---
  Widget _buildPersonalLogsGrid(bool isDark, bool isMobile, bool isTablet, Color cardColor) {
    if (_myLogs.isEmpty) {
      return Center(child: Padding(padding: const EdgeInsets.all(40), child: Text("No personal duty records found.", style: TextStyle(color: isDark ? Colors.grey.shade500 : Colors.grey))));
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isMobile ? 1 : (isTablet ? 2 : 3), // Responsive columns
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        mainAxisExtent: 150,
      ),
      itemCount: _myLogs.length,
      itemBuilder: (context, index) {
        final log = _myLogs[index];

        String duration = log['totalHours']?.toString() ?? '0';
        if (duration != '0' && !duration.contains('hrs')) duration = "$duration hrs 0 mins";
        else if (duration == '0') duration = "--";

        String checkIn = _formatApiDate(log['checkIn']?.toString());
        String checkOut = _formatApiDate(log['checkOut']?.toString());
        String status = log['status']?.toString() ?? 'Unknown';

        Color statusColor = Colors.grey;
        if (status == 'Active') statusColor = Colors.blue;
        else if (status == 'Completed') statusColor = Colors.green;
        else if (status == 'Uncompleted' || status == 'Incomplete') statusColor = Colors.orange;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.04), blurRadius: 15, offset: const Offset(0, 5))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.timer_outlined, color: Colors.blueGrey, size: 16),
                      const SizedBox(width: 6),
                      Text("Shift Record", style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87, fontSize: 13)),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: statusColor.withOpacity(0.3))),
                    child: Text(status.toUpperCase(), style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 10)),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Divider(height: 1, color: isDark ? Colors.white10 : const Color(0xFFF0F0F0)),
              ),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("CHECK IN", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
                        const SizedBox(height: 4),
                        Text(checkIn, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: isDark ? Colors.grey.shade300 : Colors.blueGrey)),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("CHECK OUT", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
                        const SizedBox(height: 4),
                        Text(checkOut, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: checkOut == "On Duty" ? Colors.orange : (isDark ? Colors.grey.shade300 : Colors.blueGrey))),
                      ],
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
                decoration: BoxDecoration(
                    color: isDark ? Colors.white10 : Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8)
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.access_time_filled, size: 12, color: isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                    const SizedBox(width: 4),
                    Text("Duration: $duration", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isDark ? Colors.grey.shade200 : Colors.grey.shade800)),
                  ],
                ),
              )
            ],
          ),
        );
      },
    );
  }
}