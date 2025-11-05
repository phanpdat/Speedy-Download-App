import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../common/constants/app_constants.dart';
import '../../modules/login/presentation/domain/data/user_response.dart';

class AuthService {
  static const String _defaultBaseUrl = 'http://10.0.2.2:8080/api';

  final Dio _dio;

  AuthService({Dio? dio, String? baseUrl})
      : _dio = dio ?? _createDio(baseUrl ?? _defaultBaseUrl) {
    _setupInterceptors();
  }

  static Dio _createDio(String baseUrl) {
    return Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: Duration(seconds: AppConstants.connectTimeout),
      receiveTimeout: const Duration(seconds: 20),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ));
  }

  void _setupInterceptors() {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        // Skip Authorization header for auth endpoints
        final isAuthPath = options.path.contains('/auth');
        if (!isAuthPath) {
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString('access_token');
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
        }
        handler.next(options);
      },
      onResponse: (response, handler) {
        handler.next(response);
      },
      onError: (error, handler) {
        handler.next(error);
      },
    ));

    // simple retry for timeout
    _dio.interceptors.add(InterceptorsWrapper(onError: (e, handler) async {
      final t = e.type;
      if (t == DioExceptionType.connectionTimeout ||
          t == DioExceptionType.receiveTimeout ||
          t == DioExceptionType.sendTimeout) {
        final res = await _dio.fetch(e.requestOptions);
        handler.resolve(res);
        return;
      }
      handler.next(e);
    }));
  }

  Future<UserResponse> login({
    required String username,
    required String password,
  }) async {
    try {
      final resp = await _dio.post(
        '/auth/login',
        data: {
          'username': username,
          'password': password,
        },
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          validateStatus: (s) => s != null && s < 500,
        ),
      );

      if (resp.statusCode == 200 || resp.statusCode == 201) {
        final body = _coerceMap(resp.data);
        final token =
            body['jwtToken']?.toString() ?? body['accessToken']?.toString();
        if (token != null && token.isNotEmpty) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('access_token', token);
        }
        return UserResponse.fromJson(body);
      }
      throw DioException(
        requestOptions: resp.requestOptions,
        response: resp,
        type: DioExceptionType.badResponse,
        message: 'Auth failed: ${resp.statusCode}',
      );
    } on DioException catch (e) {
      rethrow;
    }
  }

  Future<UserResponse> register({
    required String username,
    required String password,
    required String fullName,
  }) async {
    try {
      final resp = await _dio.post(
        '/auth/register',
        data: {
          'username': username,
          'password': password,
          'fullName': fullName,
        },
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          validateStatus: (s) => s != null && s < 500,
        ),
      );

      if (resp.statusCode == 200 || resp.statusCode == 201) {
        final body = _coerceMap(resp.data);
        final token =
            body['jwtToken']?.toString() ?? body['accessToken']?.toString();
        if (token != null && token.isNotEmpty) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('access_token', token);
        }
        return UserResponse.fromJson(body);
      }
      throw DioException(
        requestOptions: resp.requestOptions,
        response: resp,
        type: DioExceptionType.badResponse,
        message: 'Register failed: ${resp.statusCode}',
      );
    } on DioException catch (e) {
      rethrow;
    }
  }

  Map<String, dynamic> _coerceMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is String) return jsonDecode(data) as Map<String, dynamic>;
    return Map<String, dynamic>.from(data as Map);
  }

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
   
   ///////////////
   ///
  Future<void> signInWithGoogle() async {
    try {
      print("🚀 Bắt đầu đăng nhập Google...");

      // Hiển thị popup đăng nhập
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        print('❌ Người dùng đã hủy đăng nhập.');
        return;
      }

      // Lấy token xác thực
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Đăng nhập với Firebase
      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;

      if (user != null) {
        print('✅ Đăng nhập thành công: ${user.email}');
        print('🪪 Token gửi backend: ${googleAuth.idToken}');

        // Gửi token về backend Spring Boot
        final response = await http.post(
          Uri.parse('http://10.0.2.2:8080/api/auth/google'),
          headers: {'Authorization': 'Bearer ${googleAuth.idToken}'},
        );

        if (response.statusCode == 200) {
          print('✅ Server trả về: ${response.body}');
        } else {
          print('❌ Lỗi từ server: ${response.body}');
        }
      }
    } catch (e) {
      print('🔥 Lỗi đăng nhập Google: $e');
    }
  }
}
