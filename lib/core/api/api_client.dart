import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../main.dart';
import '../../screens/auth/login_screen.dart';
import 'api_config.dart';
import 'dummy_api_interceptor.dart';

class ApiClient {
  static String? accessToken;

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
          if (!options.headers.containsKey('Authorization') ||
              options.headers['Authorization'] == null ||
              options.headers['Authorization'].toString().isEmpty) {
            String? token = ApiClient.accessToken;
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
          if (options.data is FormData) {
            options.headers.remove('Content-Type');
            options.headers.remove('content-type');
          }
          // ignore: avoid_print
          print('🌐 [API REQ] ${options.method} ${options.baseUrl}${options.path}');
          if (options.data != null) {
            // ignore: avoid_print
            print('   Payload: ${options.data}');
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          // ignore: avoid_print
          print('✅ [API RES] ${response.requestOptions.method} ${response.requestOptions.path} (${response.statusCode})');
          // ignore: avoid_print
          print('   Data: ${response.data}');
          handler.next(response);
        },
        onError: (e, handler) async {
          // ignore: avoid_print
          print('❌ [API ERR] ${e.requestOptions.method} ${e.requestOptions.path} (${e.response?.statusCode})');
          // ignore: avoid_print
          print('   Error Data: ${e.response?.data ?? e.message}');
          if (e.response?.statusCode == 401) {
            final path = e.requestOptions.path;
            // Clear storage and redirect to login if session is unauthorized or expired
            if (!path.startsWith('/auth/login') &&
                !path.startsWith('/auth/register') &&
                !path.startsWith('/auth/signup') &&
                !path.startsWith('/auth/verify-otp') &&
                !path.startsWith('/auth/forgot-password') &&
                !path.startsWith('/auth/set-password')) {
              await clearAllStorage();
              final navState = navigatorKey.currentState;
              if (navState != null && navState.mounted) {
                ScaffoldMessenger.of(navState.context).showSnackBar(
                  const SnackBar(
                    content: Text('Session expired or unauthorized. Please log in again.'),
                    backgroundColor: Colors.red,
                  ),
                );
                navState.pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              }
            }
          }
          handler.next(e);
        },
      ),
    );
  }

  static final ApiClient instance = ApiClient._();
  final Dio dio;

  static Future<void> clearAllStorage() async {
    ApiClient.accessToken = null;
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
