import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../main.dart';
import '../../screens/auth/company_login_screen.dart';
import '../../screens/auth/login_screen.dart';
import '../utils/app_logger.dart';
import 'api_config.dart';
import 'dummy_api_interceptor.dart';

class ApiClient {
  static String? accessToken;
  static bool isLoggingOut = false;
  static bool _isHandling401 = false;
  static Future<void> Function()? onCompanyUnauthorized;

  static bool _isPublicAuthPath(String path) {
    return path.startsWith('/auth/login') ||
        path.startsWith('/auth/register') ||
        path.startsWith('/auth/company/roles') ||
        path.startsWith('/auth/company/resend-otp') ||
        path.startsWith('/auth/signup') ||
        path.startsWith('/auth/verify-otp') ||
        path.startsWith('/auth/request-otp') ||
        path.startsWith('/auth/forgot-password') ||
        path.startsWith('/auth/reset-password') ||
        path.startsWith('/auth/set-password') ||
        path.startsWith('/auth/refresh') ||
        path.startsWith('/health');
  }

  static bool _isLogoutOrDevicePath(String path) {
    return path.startsWith('/auth/logout') || path.startsWith('/device-tokens');
  }

  static void setAuthToken(String token) {
    isLoggingOut = false;
    _isHandling401 = false;
    accessToken = token;
    instance.dio.options.headers['Authorization'] = 'Bearer $token';
  }

  ApiClient._()
    : dio = Dio(
        BaseOptions(
          baseUrl: ApiConfig.baseUrl,
          connectTimeout: ApiConfig.connectTimeout,
          receiveTimeout: ApiConfig.connectTimeout,
          headers: const {'Content-Type': 'application/json'},
        ),
      ) {
    // Mock static interceptor for offline bypass development (controlled via ApiConfig.useDummyApi)
    dio.interceptors.add(DummyApiInterceptor());
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final path = options.path;
          final isPublic = _isPublicAuthPath(path);
          final isLogoutOrDevice = _isLogoutOrDevicePath(path);

          if (isPublic) {
            isLoggingOut = false;
            _isHandling401 = false;
            options.headers.remove('Authorization');
          } else {
            String? headerAuth = options.headers['Authorization']?.toString();
            String? token;
            if (headerAuth != null &&
                headerAuth.startsWith('Bearer ') &&
                headerAuth.substring(7).trim().isNotEmpty) {
              token = headerAuth.substring(7).trim();
            } else {
              token = ApiClient.accessToken;
              if (token == null || token.isEmpty) {
                try {
                  const storage = FlutterSecureStorage(
                    aOptions: AndroidOptions(encryptedSharedPreferences: true),
                  );
                  token = await storage.read(key: 'accessToken');
                } catch (_) {}
              }
              if (token == null || token.isEmpty) {
                try {
                  const plainStorage = FlutterSecureStorage();
                  token = await plainStorage.read(key: 'accessToken');
                } catch (_) {}
              }
              if (token != null && token.isNotEmpty) {
                ApiClient.accessToken = token;
                options.headers['Authorization'] = 'Bearer $token';
              }
            }

            // Never fire protected APIs after logout or without an active auth token
            if ((isLoggingOut && !isLogoutOrDevice) ||
                token == null ||
                token.isEmpty) {
              return handler.reject(
                DioException(
                  requestOptions: options,
                  type: DioExceptionType.cancel,
                  message:
                      'Skipped API call without active auth session: $path',
                ),
              );
            }
          }

          if (options.data is FormData) {
            options.headers.remove('Content-Type');
            options.headers.remove('content-type');
            options.contentType = Headers.multipartFormDataContentType;
          }

          // ignore: avoid_print
          print(
            '🌐 [API REQ] ${options.method} ${options.baseUrl}${options.path}',
          );
          // ignore: avoid_print
          print('   Auth Header: ${options.headers['Authorization']}');
          // ignore: avoid_print
          print('   Raw Token: ${ApiClient.accessToken}');
          if (options.data != null) {
            // ignore: avoid_print
            print('   Payload: ${options.data}');
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          // ignore: avoid_print
          print(
            '✅ [API RES] ${response.requestOptions.method} ${response.requestOptions.path} (${response.statusCode})',
          );
          // ignore: avoid_print
          print('   Data: ${response.data}');
          handler.next(response);
        },
        onError: (e, handler) async {
          if (e.type == DioExceptionType.cancel) {
            return handler.next(e);
          }
          // ignore: avoid_print
          print(
            '❌ [API ERR] ${e.requestOptions.method} ${e.requestOptions.path} (${e.response?.statusCode})',
          );
          // ignore: avoid_print
          print('   Error Data: ${e.response?.data ?? e.message}');
          if (e.response?.statusCode == 401) {
            final path = e.requestOptions.path;
            final hadAuthHeader =
                e.requestOptions.headers['Authorization'] != null &&
                e.requestOptions.headers['Authorization'].toString().isNotEmpty;
            // Clear storage and redirect to login ONLY for authenticated session expiry (never during logout or unauthenticated calls)
            if (!isLoggingOut &&
                !_isHandling401 &&
                hadAuthHeader &&
                !_isPublicAuthPath(path) &&
                !_isLogoutOrDevicePath(path)) {
              _isHandling401 = true;
              String? role;
              try {
                const enc = FlutterSecureStorage(
                  aOptions: AndroidOptions(encryptedSharedPreferences: true),
                );
                const plain = FlutterSecureStorage();
                role = (await enc.read(key: 'role')) ??
                    (await plain.read(key: 'role'));
              } catch (_) {}
              await clearAllStorage();
              if (role == 'company' && onCompanyUnauthorized != null) {
                await onCompanyUnauthorized!.call();
              } else {
                final navState = navigatorKey.currentState;
                if (navState != null && navState.mounted) {
                  ScaffoldMessenger.of(navState.context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Session expired or unauthorized. Please log in again.',
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                  navState.pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (_) => role == 'subcontractor'
                          ? const CompanyLoginScreen()
                          : const LoginScreen(),
                    ),
                    (route) => false,
                  );
                }
              }
            }
          }
          handler.next(e);
        },
      ),
    );
    dio.interceptors.add(ApiLogInterceptor());
  }

  static final ApiClient instance = ApiClient._();
  final Dio dio;

  static Future<void> clearAllStorage() async {
    ApiClient.accessToken = null;
    try {
      ApiClient.instance.dio.options.headers.remove('Authorization');
    } catch (_) {}
    try {
      const storage = FlutterSecureStorage(
        aOptions: AndroidOptions(encryptedSharedPreferences: true),
      );
      await storage.deleteAll();
    } catch (_) {}
    try {
      const plainStorage = FlutterSecureStorage();
      await plainStorage.deleteAll();
    } catch (_) {}
  }

  void clearAuth() {
    clearAllStorage();
  }
}
