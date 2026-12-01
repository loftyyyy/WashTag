import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import 'auth_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service) {
    _bind();
  }

  final AuthService _service;
  StreamSubscription<User?>? _authSub;
  StreamSubscription<AppUser?>? _watchSub;

  bool initialized = false;
  bool busy = false;
  AppUser? user;
  String? errorMessage;

  bool get isSignedIn => user != null;
  bool get isAdmin => user?.isAdmin ?? false;

  void _bind() {
    _authSub = _service.authStateChanges.listen((firebaseUser) async {
      _watchSub?.cancel();
      _watchSub = null;
      if (firebaseUser == null) {
        user = null;
        initialized = true;
        notifyListeners();
        return;
      }
      if (user?.uid == firebaseUser.uid) {
        initialized = true;
        notifyListeners();
        return;
      }
      try {
        final profile = await _service.resolveProfile(firebaseUser);
        user = profile;
        _watchProfile(profile);
      } on AuthFailure catch (error) {
        errorMessage = error.message;
        user = null;
      } finally {
        initialized = true;
        notifyListeners();
      }
    });
  }

  void _watchProfile(AppUser profile) {
    _watchSub?.cancel();
    _watchSub = _service.watchProfile(profile).listen(
      (latest) {
        if (latest == null) return;
        if (!latest.active) {
          errorMessage =
              'Your account has been deactivated. Ask an admin to reactivate it.';
          signOut();
          return;
        }
        user = latest;
        notifyListeners();
      },
      onError: (_) {
        // A profile listener failure must not sign the user out; the next
        // app launch re-checks the active flag.
      },
    );
  }

  Future<void> signInWithEmail(String email, String password) async {
    await _run(() => _service.signInWithEmail(email, password));
  }

  Future<void> signInWithGoogle() async {
    await _run(_service.signInWithGoogle);
  }

  Future<void> _run(Future<AppUser> Function() action) async {
    busy = true;
    errorMessage = null;
    notifyListeners();
    try {
      final profile = await action();
      user = profile;
      _watchProfile(profile);
    } on AuthFailure catch (error) {
      errorMessage = error.message;
    } catch (_) {
      errorMessage = 'Sign-in failed. Please try again.';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> sendPasswordReset(String email) async {
    busy = true;
    errorMessage = null;
    notifyListeners();
    try {
      await _service.sendPasswordReset(email);
    } on AuthFailure catch (error) {
      errorMessage = error.message;
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _watchSub?.cancel();
    _watchSub = null;
    await _service.signOut();
    user = null;
    notifyListeners();
  }

  void clearError() {
    errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _watchSub?.cancel();
    super.dispose();
  }
}
