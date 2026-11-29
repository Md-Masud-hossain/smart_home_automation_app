import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../data/repositories/auth_repository.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final AuthRepository _authRepository;

  AuthCubit(this._authRepository) : super(AuthInitial()) {
    checkAuthStatus();
  }

  void checkAuthStatus() {
    final user = _authRepository.currentUser;
    if (user != null) {
      emit(Authenticated(user));
    } else {
      emit(Unauthenticated());
    }
  }

  Future<void> login(String email, String password) async {
    emit(AuthLoading());
    try {
      final user = await _authRepository.login(email: email, password: password);
      if (user != null) {
        emit(Authenticated(user));
      } else {
        emit(AuthError('Login failed. Please try again.'));
      }
    } on FirebaseAuthException catch (e) {
      emit(AuthError(e.message ?? 'Authentication error'));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> signUp(String name, String email, String password) async {
    emit(AuthLoading());
    try {
      final user = await _authRepository.signUp(
        name: name,
        email: email,
        password: password,
      );
      if (user != null) {
        emit(Authenticated(user));
      } else {
        emit(AuthError('Registration failed.'));
      }
    } on FirebaseAuthException catch (e) {
      emit(AuthError(e.message ?? 'Registration error'));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }
Future<void> signInWithGoogle() async {
    emit(AuthLoading());
    try {
      final user = await _authRepository.signInWithGoogle();
      if (user != null) {
        emit(Authenticated(user));
      } else {
        emit(AuthError('Google sign-in cancelled.'));
      }
    } on GoogleSignInException catch (e) {
      if (e.code != GoogleSignInExceptionCode.canceled) {
        emit(AuthError(e.description ?? 'Google sign-in failed'));
      } else {
        emit(Unauthenticated());
      }
    } on FirebaseAuthException catch (e) {
      emit(AuthError(e.message ?? 'Google authentication error'));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }
  Future<void> logout() async {
    await _authRepository.logout();
    emit(Unauthenticated());
  }
}