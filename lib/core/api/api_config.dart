class ApiConfig {
  ApiConfig._();

  /// Real backend Base URL
  static const String baseUrl = 'http://192.168.1.7:3000/api/v1';

  /// Toggle between Static Mock / Bypass mode and Real Backend API.
  /// 
  /// • Set to `true`: Bypasses all network calls and returns rich static mock
  ///   data for Subcontractor onboarding, Tenders, Applications, Jobs & Chats.
  /// 
  /// • Set to `false`: Connects directly to the live backend server at [baseUrl].
  static bool useDummyApi = false;

  static const Duration connectTimeout = Duration(seconds: 30);
}
