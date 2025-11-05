import 'package:shared_preferences/shared_preferences.dart';

import '../data/user_response.dart';
import '../../../../../core/services/auth_service.dart';

class AuthRepository {
  final AuthService _service;

  AuthRepository({AuthService? service}) : _service = service ?? AuthService();

  Future<UserResponse> login({
    required String username,
    required String password,
  }) async {
    final res = await _service.login(username: username, password: password);
    await _persistAuth(res);
    return res;
  }

  Future<UserResponse> register({
    required String username,
    required String password,
    required String fullName,
  }) async {
    final res = await _service.register(
      username: username,
      password: password,
      fullName: fullName,
    );
    await _persistAuth(res);
    return res;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('user_id');
    await prefs.remove('user_email');
    await prefs.remove('user_name');
  }

  Future<void> _persistAuth(UserResponse res) async {
    final prefs = await SharedPreferences.getInstance();
    if (res.token != null && res.token!.isNotEmpty) {
      await prefs.setString('access_token', res.token!);
    }
    if (res.user != null) {
      final u = res.user!;
      if (u.id != null) await prefs.setInt('user_id', u.id!);
      if (u.email != null) await prefs.setString('user_email', u.email!);
      if (u.fullName != null) await prefs.setString('user_name', u.fullName!);
    }
  }
}
