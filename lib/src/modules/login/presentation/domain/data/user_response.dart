class UserResponse {
  final String? token;
  final UserInfo? user;

  UserResponse({this.token, this.user});

  factory UserResponse.fromJson(Map<String, dynamic> json) {
    return UserResponse(
      token: json['jwtToken']?.toString() ?? json['accessToken']?.toString(),
      user: json['user'] != null
          ? UserInfo.fromJson(json['user'] as Map<String, dynamic>)
          : json['userInfo'] != null
              ? UserInfo.fromJson(json['userInfo'] as Map<String, dynamic>)
              : UserInfo(
                  id: (json['id'] as num?)?.toInt(),
                  email: json['email']?.toString(),
                  fullName:
                      json['fullName']?.toString() ?? json['name']?.toString(),
                ),
    );
  }
}

class UserInfo {
  final int? id;
  final String? email;
  final String? fullName;

  UserInfo({this.id, this.email, this.fullName});

  factory UserInfo.fromJson(Map<String, dynamic> json) {
    return UserInfo(
      id: (json['id'] as num?)?.toInt(),
      email: (json['username'])?.toString(),
      fullName: json['fullName']?.toString() ?? json['name']?.toString(),
    );
  }
}
