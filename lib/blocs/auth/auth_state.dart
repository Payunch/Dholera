import 'package:equatable/equatable.dart';

enum AuthStatus { authenticated, unauthenticated, loading }
enum AppRole { adminOwner, userInvestor, unknown }

class AuthState extends Equatable {
  final AuthStatus status;
  final AppRole role;
  final String? token;
  final String? userName;
  final String? userEmail;
  final String? userAvatarUrl;

  const AuthState({
    this.status = AuthStatus.loading,
    this.role = AppRole.unknown,
    this.token,
    this.userName,
    this.userEmail,
    this.userAvatarUrl,
  });

  AuthState copyWith({
    AuthStatus? status,
    AppRole? role,
    String? token,
    String? userName,
    String? userEmail,
    String? userAvatarUrl,
    bool clearAvatarUrl = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      role: role ?? this.role,
      token: token ?? this.token,
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      userAvatarUrl: clearAvatarUrl ? null : (userAvatarUrl ?? this.userAvatarUrl),
    );
  }

  @override
  List<Object?> get props => [status, role, token, userName, userEmail, userAvatarUrl];

  Map<String, dynamic> toJson() {
    return {
      'status': status.index,
      'role': role.index,
      'token': token,
      'userName': userName,
      'userEmail': userEmail,
      'userAvatarUrl': userAvatarUrl,
    };
  }

  factory AuthState.fromJson(Map<String, dynamic> json) {
    return AuthState(
      status: AuthStatus.values[json['status'] as int? ?? AuthStatus.loading.index],
      role: AppRole.values[json['role'] as int? ?? AppRole.unknown.index],
      token: json['token'] as String?,
      userName: json['userName'] as String?,
      userEmail: json['userEmail'] as String?,
      userAvatarUrl: json['userAvatarUrl'] as String?,
    );
  }
}
