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
  final AppRole role;

  const AuthLoginRequested({
    required this.token,
    required this.userName,
    this.userEmail,
    required this.role,
  });

  @override
  List<Object?> get props => [token, userName, userEmail, role];
}

class AuthLogoutRequested extends AuthEvent {}

class AuthCheckRequested extends AuthEvent {}

class AuthProfileUpdated extends AuthEvent {
  final String userName;
  final String userEmail;

  const AuthProfileUpdated({
    required this.userName,
    required this.userEmail,
  });

  @override
  List<Object?> get props => [userName, userEmail];
}
