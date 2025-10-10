import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class GoogleAuthService {
  // Khởi tạo GoogleSignIn với clientId trùng với backend
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    
  );

  Future<void> signInWithGoogle() async {
    try {
      // Bước 1: Hiển thị popup đăng nhập
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        print('❌ Người dùng đã hủy đăng nhập.');
        return;
      }

      // Bước 2: Lấy token
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final idToken = googleAuth.idToken;
      print('✅ ID Token: $idToken');

      // Bước 3: Gửi token đến backend
      final response = await http.post(
        Uri.parse('http://10.0.2.2:8080/api/auth/google'), // hoặc domain thật
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'idToken': idToken}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ Đăng nhập thành công: $data');
      } else {
        print('❌ Lỗi đăng nhập: ${response.statusCode}');
        print(response.body);
      }
    } catch (e) {
      print('🔥 Lỗi: $e');
    }
  }
}
