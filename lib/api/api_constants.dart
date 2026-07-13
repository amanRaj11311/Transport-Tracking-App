class ApiConstants {
  // Bypassing the domain to hit the Node server directly
  static const String baseUrl = "https://nia.trackingapi.dcstechnosis.com/api";

  // Auth Endpoints
  static const String loginEndpoint = "$baseUrl/auth/login";

  // Admin Endpoints
  static const String getDriversEndpoint = "$baseUrl/admin/drivers";

  static const String getRoutesEndpoint = "$baseUrl/admin/routes";

  // Dashboard Endpoints
  static const String statsEndpoint = "$baseUrl/dashboard/stats";
  static const String dutyLogsEndpoint = "$baseUrl/duty/all";
  static const String getVehiclesEndpoint = "$baseUrl/vehicles";


  // Driver Endpoints
  static const String driversEndpoint = "$baseUrl/drivers";
  static const String updateLocationEndpoint = "$baseUrl/driver/location";
}