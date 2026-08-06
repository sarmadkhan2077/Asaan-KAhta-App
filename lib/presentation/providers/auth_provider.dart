import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Represents the three states the SRS's Authentication Module (2.1) needs:
/// - initial: app just started, session unknown (splash screen)
/// - authenticated: FR-AUTH-003 login succeeded
/// - unauthenticated: no valid session, or FR-AUTH-004 logout happened
enum AuthStatus { initial, authenticated, unauthenticated }

class AuthState {
  final AuthStatus status;
  final String? userEmail;
  final String? userName;
  final bool isLoading;
  final String? errorMessage;

  const AuthState({
    this.status = AuthStatus.initial,
    this.userEmail,
    this.userName,
    this.isLoading = false,
    this.errorMessage,
  });

  AuthState copyWith({
    AuthStatus? status,
    String? userEmail,
    String? userName,
    bool? isLoading,
    String? errorMessage,
  }) {
    return AuthState(
      status: status ?? this.status,
      userEmail: userEmail ?? this.userEmail,
      userName: userName ?? this.userName,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

/// Notifier that screens call into (login, register, logout).
/// This is FRONTEND ONLY: it simulates the process described in
/// FR-AUTH-003 (validate -> authenticate -> load profile -> dashboard)
/// with a delay instead of a real Supabase call. Swap `_fakeNetworkDelay`
/// calls for real Supabase Auth calls when wiring up the backend.
class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState());

  Future<void> _fakeNetworkDelay() => Future.delayed(const Duration(seconds: 1));

  /// FR-AUTH-003 – User Login
  Future<bool> login({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    await _fakeNetworkDelay();

    // Placeholder validation — replace with Supabase Auth sign-in.
    if (email.isEmpty || password.isEmpty) {
      state = state.copyWith(isLoading: false, errorMessage: 'Invalid credentials');
      return false;
    }

    state = state.copyWith(
      isLoading: false,
      status: AuthStatus.authenticated,
      userEmail: email,
      userName: email.split('@').first,
    );
    return true;
  }

  /// FR-AUTH-001 – User Registration
  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    await _fakeNetworkDelay();

    state = state.copyWith(
      isLoading: false,
      status: AuthStatus.authenticated,
      userEmail: email,
      userName: fullName,
    );
    return true;
  }

  /// FR-AUTH-005 – Forgot Password
  Future<bool> sendPasswordReset(String email) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    await _fakeNetworkDelay();
    state = state.copyWith(isLoading: false);
    return true;
  }

  /// FR-AUTH-004 – Logout
  void logout() {
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  /// FR-AUTH-006 – Session Management (checked on splash screen)
  Future<void> checkSession() async {
    await _fakeNetworkDelay();
    // No stored session yet in this frontend-only build -> go to login.
    state = state.copyWith(status: AuthStatus.unauthenticated);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});