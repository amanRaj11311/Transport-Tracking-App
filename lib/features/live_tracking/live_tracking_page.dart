import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geocoding/geocoding.dart';
import 'dart:async';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../api/api.dart';
import '../../api/api_constants.dart';

class LiveTrackingPage extends StatefulWidget {
  const LiveTrackingPage({super.key});

  @override
  State<LiveTrackingPage> createState() => _LiveTrackingPageState();
}

class _LiveTrackingPageState extends State<LiveTrackingPage> {
  List<dynamic> _locations = [];
  int _onlineCount = 0;

  bool _isLoading = true;
  String _errorMessage = '';
  Timer? _timer;

  // Address Cache taaki bar-bar API call na ho
  final Map<String, String> _addressCache = {};

  @override
  void initState() {
    super.initState();
    _fetchLiveLocations(isInitial: true);
    // 10 second auto-refresh
    _timer = Timer.periodic(const Duration(seconds: 10), (t) => _fetchLiveLocations(isInitial: false));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // --- REVERSE GEOCODING LOGIC ---
  Future<String> _getAddress(double lat, double lng) async {
    String cacheKey = "${lat.toStringAsFixed(4)},${lng.toStringAsFixed(4)}";
    if (_addressCache.containsKey(cacheKey)) return _addressCache[cacheKey]!;

    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(lat, lng);
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        String address = [place.street, place.subLocality, place.locality]
            .where((e) => e != null && e.isNotEmpty)
            .join(', ');
        if (address.isEmpty) address = "Unknown Location";
        _addressCache[cacheKey] = address;
        return address;
      }
    } catch (e) {
      // Ignore errors silently for API limits
    }
    return "Fetching location...";
  }

  // --- EXACT API FETCH LOGIC (From Video) ---
  Future<void> _fetchLiveLocations({bool isInitial = false}) async {
    if (!mounted) return;

    if (isInitial) {
      setState(() {
        _isLoading = true;
        _errorMessage = '';
      });
    }

    try {
      final response = await ApiClient.getRequest("${ApiConstants.baseUrl}/location/live");

      if (mounted) {
        if (response != null && response['success'] == true) {
          setState(() {
            _locations = response['locations'] ?? [];
            _onlineCount = response['count'] ?? _locations.length;
            _errorMessage = '';
          });
        } else {
          setState(() {
            _errorMessage = response?['message'] ?? "Failed to load live data.";
          });
        }
      }
    } catch (e) {
      if (mounted && isInitial) {
        setState(() {
          _errorMessage = "Connection error. Please check your network.";
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    double width = MediaQuery.of(context).size.width;

    // 🔥 RESPONSIVE BREAKPOINTS
    bool isMobile = width < 650;
    bool isTablet = width >= 650 && width < 1100;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primaryOrange))
          : RefreshIndicator(
        onRefresh: () => _fetchLiveLocations(isInitial: true),
        color: AppColors.primaryOrange,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(isMobile ? 16 : 24), // Reduced padding on mobile
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Live Tracking", style: TextStyle(fontSize: isMobile ? 24 : 28, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
              Text("Monitor real-time locations of your active fleet", style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey, fontSize: isMobile ? 12 : 14)),
              const SizedBox(height: 25),

              if (_errorMessage.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.red.shade200)),
                  child: Text("Error: $_errorMessage", style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                ),

              // --- 1. KPI CARDS ---
              _buildKPICards(isDark, isMobile, isTablet),
              const SizedBox(height: 40),

              // --- 2. ACTIVE DRIVERS SECTION ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(Icons.location_on, color: isDark ? Colors.grey.shade400 : Colors.blueGrey, size: isMobile ? 18 : 22),
                        const SizedBox(width: 8),
                        Expanded(child: Text("Active Driver Locations", style: TextStyle(fontWeight: FontWeight.bold, fontSize: isMobile ? 16 : 18, color: isDark ? Colors.grey.shade300 : Colors.blueGrey), overflow: TextOverflow.ellipsis)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: const Color(0xFF2ECC71), borderRadius: BorderRadius.circular(20)),
                    child: Text("$_onlineCount Online", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                  )
                ],
              ),
              const SizedBox(height: 16),
              _buildActiveDriversList(isDark, isMobile),
              const SizedBox(height: 40),

              // --- 3. LIVE MAP SECTION ---
              Row(
                children: [
                  Icon(Icons.map_outlined, color: isDark ? Colors.grey.shade400 : Colors.blueGrey, size: isMobile ? 18 : 22),
                  const SizedBox(width: 8),
                  Text("Live Map View", style: TextStyle(fontWeight: FontWeight.bold, fontSize: isMobile ? 16 : 18, color: isDark ? Colors.grey.shade300 : Colors.blueGrey)),
                ],
              ),
              const SizedBox(height: 16),
              _buildMapWidget(isDark, isMobile),
            ],
          ),
        ),
      ),
    );
  }

  // --- RESPONSIVE KPI CARDS ---
  // --- KPI CARDS (Updated for 2 in a row on mobile) ---
  // --- KPI CARDS (Updated for Mobile, Tablet, and Desktop responsive grid) ---
  Widget _buildKPICards(bool isDark, bool isMobile, bool isTablet) {
    bool hasData = _locations.isNotEmpty;

    // Calculate the cross axis count based on screen type
    int crossAxisCount = 3; // Default for Desktop/Large screens
    if (isMobile) {
      crossAxisCount = 2;   // 2 cards per row on mobile as requested earlier
    } else if (isTablet) {
      crossAxisCount = 2;   // 2 cards per row on tablet layout
    }

    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        mainAxisExtent: 110, // Keeps the vertical height uniform
      ),
      children: [
        _buildStatCard("Total Tracked", _onlineCount.toString(), Icons.person_pin, const [Color(0xFF5E35B1), Color(0xFF3949AB)]),
        _buildStatCard("Server Status", hasData ? "Online" : "Offline", hasData ? Icons.cloud_done : Icons.cloud_off, const [Color(0xFFFF7E5F), Color(0xFFFEB47B)]),
        _buildStatCard("Live Signals", hasData ? "Receiving" : "Waiting", Icons.wifi_tethering, const [Color(0xFF9B59B6), Color(0xFF8E44AD)]),
      ],
    );
  }


  // --- STAT CARD (With added vertical padding to prevent truncation) ---
  Widget _buildStatCard(String subtitle, String title, IconData icon, List<Color> gradientColors) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: gradientColors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: gradientColors[1].withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), // 🔥 Fixed vertical padding
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10), // Reduced slightly to fit tighter 2-column mobile view
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white, size: 24), // Reduced slightly from 28
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min, // Restricts column to minimum layout size
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold, height: 1.1), // Adjusted font size for 2-column fit
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  // --- RESPONSIVE DRIVERS LIST ---
  Widget _buildActiveDriversList(bool isDark, bool isMobile) {
    if (_locations.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
        width: double.infinity,
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.04), blurRadius: 15, offset: const Offset(0, 5))],
        ),
        child: Column(
          children: [
            Icon(Icons.location_off_rounded, size: 60, color: isDark ? Colors.white24 : Colors.grey.shade300),
            const SizedBox(height: 16),
            Text("No active tracking data", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: isDark ? Colors.white70 : Colors.black87)),
            const SizedBox(height: 8),
            Text("Location will appear when drivers start sharing their position", textAlign: TextAlign.center, style: TextStyle(color: isDark ? Colors.grey.shade500 : Colors.grey)),
          ],
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _locations.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final loc = _locations[index];

        String name = 'Unknown Driver';
        if (loc['driver'] != null && loc['driver']['user'] != null) {
          name = loc['driver']['user']['name'] ?? 'Unknown';
        }

        double lat = (loc['latitude'] ?? 0.0).toDouble();
        double lng = (loc['longitude'] ?? 0.0).toDouble();

        String timeStr = '--';
        if (loc['updatedAt'] != null) {
          try {
            DateTime dt = DateTime.parse(loc['updatedAt']).toLocal();
            timeStr = DateFormat('hh:mm:ss a').format(dt);
          } catch (e) {
            timeStr = "Just now";
          }
        }

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.03), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          // 🔥 RESPONSIVE TOGGLE: Column for Mobile, Row for Desktop
          child: isMobile
              ? _buildMobileDriverCard(name, timeStr, lat, lng, isDark)
              : _buildDesktopDriverCard(name, timeStr, lat, lng, isDark),
        );
      },
    );
  }

  // MOBILE: Stacked Layout so nothing is truncated
  Widget _buildMobileDriverCard(String name, String timeStr, double lat, double lng, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.primaryOrange,
              child: Text(name[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : Colors.black87)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.access_time_rounded, size: 12, color: AppColors.primaryOrange),
                      const SizedBox(width: 4),
                      Text("Updated: $timeStr", style: TextStyle(fontSize: 11, color: isDark ? Colors.grey.shade400 : Colors.grey.shade600)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Divider(height: 1, color: isDark ? Colors.white10 : Colors.grey.shade200),
        ),
        FutureBuilder<String>(
          future: _getAddress(lat, lng),
          builder: (context, snapshot) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.pin_drop, size: 16, color: isDark ? Colors.grey.shade400 : Colors.blueGrey),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        snapshot.data ?? "Locating on map...",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isDark ? Colors.white70 : Colors.black87),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.only(left: 22),
                  child: Text("Lat: ${lat.toStringAsFixed(4)}, Lng: ${lng.toStringAsFixed(4)}", style: TextStyle(fontSize: 11, color: isDark ? Colors.grey.shade500 : Colors.grey)),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  // DESKTOP: Side-by-side Layout
  Widget _buildDesktopDriverCard(String name, String timeStr, double lat, double lng, bool isDark) {
    return Row(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.primaryOrange,
          child: Text(name[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : Colors.black87)),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.access_time_rounded, size: 12, color: AppColors.primaryOrange),
                  const SizedBox(width: 4),
                  Text("Updated: $timeStr", style: TextStyle(fontSize: 11, color: isDark ? Colors.grey.shade400 : Colors.grey.shade600)),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          flex: 5,
          child: FutureBuilder<String>(
            future: _getAddress(lat, lng),
            builder: (context, snapshot) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    snapshot.data ?? "Locating on map...",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isDark ? Colors.white70 : Colors.black87),
                  ),
                  const SizedBox(height: 4),
                  Text("Lat: ${lat.toStringAsFixed(4)}, Lng: ${lng.toStringAsFixed(4)}", style: TextStyle(fontSize: 11, color: isDark ? Colors.grey.shade500 : Colors.grey)),
                ],
              );
            },
          ),
        )
      ],
    );
  }

  // --- MAP WIDGET ---
  Widget _buildMapWidget(bool isDark, bool isMobile) {
    return Container(
      height: isMobile ? 350 : 500, // Reduced map height on mobile so it doesn't take the whole screen
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? Colors.white12 : Colors.grey.shade300, width: 2),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.05), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: FlutterMap(
          options: MapOptions(
            initialCenter: _locations.isNotEmpty
                ? LatLng((_locations[0]['latitude'] ?? 26.9124).toDouble(), (_locations[0]['longitude'] ?? 75.7873).toDouble())
                : const LatLng(26.9124, 75.7873),
            initialZoom: 11,
          ),
          children: [
            TileLayer(
              urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
              userAgentPackageName: 'com.dcstransport.app',
            ),
            MarkerLayer(
              markers: _locations.map((loc) => Marker(
                point: LatLng((loc['latitude'] ?? 0.0).toDouble(), (loc['longitude'] ?? 0.0).toDouble()),
                width: 40,
                height: 40,
                child: const Icon(Icons.location_on, color: Colors.blueAccent, size: 40),
              )).toList(),
            ),
          ],
        ),
      ),
    );
  }
}