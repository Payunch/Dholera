import 'dart:async';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import '../../config/app_target.dart';
import '../../services/api_service.dart';
import '../../services/notification_service.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends HydratedBloc<AuthEvent, AuthState> {
  final ApiService _api = ApiService();

  AuthBloc() : super(const AuthState()) {
    on<AuthLoginRequested>((event, emit) async {
      final expectedRole = AppTargetConfig.isAdmin
          ? AppRole.adminOwner
          : AppRole.userInvestor;

      if (event.role != expectedRole) {
        await _api.clearAuthToken();
        emit(
          const AuthState(
            status: AuthStatus.unauthenticated,
            role: AppRole.unknown,
          ),
        );
        return;
      }

      await _api.setAuthToken(event.token);
      await _api.saveUserInfo(
        name: event.userName,
        role: event.role.name,
        email: event.userEmail,
      );
      emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          token: event.token,
          userName: event.userName,
          userEmail: event.userEmail,
          userAvatarUrl: event.userAvatarUrl,
          role: event.role,
        ),
      );

      if (AppTargetConfig.isAdmin) {
        unawaited(NotificationService().syncAdminTopicSubscription(true));
      }
      unawaited(NotificationService().syncTokenWithBackend());
    });

    on<AuthLogoutRequested>((event, emit) async {
      if (AppTargetConfig.isAdmin) {
        await NotificationService().syncAdminTopicSubscription(false);
      }
      await _api.logout();
      await _api.clearAuthToken();
      emit(
        const AuthState(
          status: AuthStatus.unauthenticated,
          role: AppRole.unknown,
        ),
      );
    });

    on<AuthProfileUpdated>((event, emit) async {
      await _api.saveUserInfo(
        name: event.userName,
        role: state.role.name,
        email: event.userEmail,
      );
      emit(
        state.copyWith(
          userName: event.userName,
          userEmail: event.userEmail,
          userAvatarUrl: event.userAvatarUrl,
        ),
      );
    });

    on<AuthCheckRequested>((event, emit) async {
      final expectedRole = AppTargetConfig.isAdmin
          ? AppRole.adminOwner
          : AppRole.userInvestor;

      String? token = state.token;
      if (token == null || token.isEmpty) {
        token = await _api.getAuthToken();
      }

      if (token == null || token.isEmpty) {
        emit(
          const AuthState(
            status: AuthStatus.unauthenticated,
            role: AppRole.unknown,
          ),
        );
        return;
      }

      final userInfo = await _api.getUserInfo();
      final savedRoleStr = userInfo['role'] ?? state.role.name;

      // Reject cross-target cached sessions strictly.
      if (savedRoleStr != expectedRole.name &&
          savedRoleStr != AppRole.unknown.name &&
          savedRoleStr.isNotEmpty) {
        await _api.clearAuthToken();
        emit(
          const AuthState(
            status: AuthStatus.unauthenticated,
            role: AppRole.unknown,
          ),
        );
        return;
      }

      final savedName = userInfo['name'] ??
          state.userName ??
          (AppTargetConfig.isAdmin ? 'Admin' : 'Investor');
      final savedEmail = userInfo['email'] ?? state.userEmail;

      // Restore the last known session immediately while verifying against backend.
      emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          token: token,
          userName: savedName,
          userEmail: savedEmail,
          role: expectedRole,
        ),
      );

      final meResult = await _api.getMe(role: expectedRole.name);
      if (meResult['success'] == true) {
        final userData = meResult['user'] ?? meResult['data'] ?? {};
        final name = userData['name']?.toString() ??
            userData['username']?.toString() ??
            savedName;
        final email = userData['email']?.toString() ?? savedEmail;

        await _api.saveUserInfo(
          name: name,
          role: expectedRole.name,
          email: email,
        );

        emit(
          state.copyWith(
            status: AuthStatus.authenticated,
            token: token,
            userName: name,
            userEmail: email,
            role: expectedRole,
          ),
        );

        if (AppTargetConfig.isAdmin) {
          unawaited(NotificationService().syncAdminTopicSubscription(true));
        }
        unawaited(NotificationService().syncTokenWithBackend());
      } else {
        final errorText = meResult['error']?.toString() ?? '';
        final sawExplicitAuthFailure = errorText.contains('401') ||
            errorText.contains('403') ||
            errorText.contains('Unauthorized') ||
            errorText.contains('expired');

        if (sawExplicitAuthFailure) {
          if (AppTargetConfig.isAdmin) {
            await NotificationService().syncAdminTopicSubscription(false);
          }
          await _api.clearAuthToken();
          emit(
            const AuthState(
              status: AuthStatus.unauthenticated,
              role: AppRole.unknown,
            ),
          );
        } else {
          // Temporary offline/network issue: retain expected role session only.
          emit(
            state.copyWith(
              status: AuthStatus.authenticated,
              token: token,
              userName: savedName,
              userEmail: savedEmail,
              role: expectedRole,
            ),
          );
        }
      }
    });
  }

  @override
  AuthState? fromJson(Map<String, dynamic> json) {
    final restored = AuthState.fromJson(json);
    final expectedRole = AppTargetConfig.isAdmin
        ? AppRole.adminOwner
        : AppRole.userInvestor;
    if (restored.status == AuthStatus.authenticated &&
        restored.role != expectedRole) {
      return const AuthState(
        status: AuthStatus.unauthenticated,
        role: AppRole.unknown,
      );
    }
    return restored;
  }

  @override
  Map<String, dynamic>? toJson(AuthState state) => state.toJson();
}
