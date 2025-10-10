import 'package:flutter/material.dart';
import 'components/google_auth_service.dart';

class LoginPage extends StatelessWidget {
  final GoogleAuthService _authService = GoogleAuthService();

  LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () async {
            await _authService.signInWithGoogle();
          },
          child: Text('Đăng nhập Google'),
        ),
      ),
    );
  }
}
