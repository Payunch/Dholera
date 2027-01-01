import 'package:equatable/equatable.dart';
import 'auth_state.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class AuthLoginRequested extends AuthEvent {
  final String token;
  final String userName;
  final String? userEmail;
  final String? userAvatarUrl;
  final AppRole role;

  const AuthLoginRequested({
    required this.token,
    required this.userName,
    this.userEmail,
    this.userAvatarUrl,
    required this.role,
  });

  @override
  List<Object?> get props => [token, userName, userEmail, userAvatarUrl, role];
}

class AuthLogoutRequested extends AuthEvent {}

class AuthCheckRequested extends AuthEvent {}

class AuthProfileUpdated extends AuthEvent {
  final String userName;
  final String userEmail;
  final String? userAvatarUrl;

  const AuthProfileUpdated({
    required this.userName,
    required this.userEmail,
    this.userAvatarUrl,
  });

  @override
  List<Object?> get props => [userName, userEmail, userAvatarUrl];
}
