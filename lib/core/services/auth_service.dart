import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/app_user.dart';

class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  Future<void>? _googleInit;

  // Public OAuth web client generated for the Firebase project. Override with
  // --dart-define=GOOGLE_SERVER_CLIENT_ID=... when using another project.
  static const _defaultGoogleServerClientId =
      '581614444950-ntbansioipg6q9c14mn9eimc2lt26793.apps.googleusercontent.com';

  static const _googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: _defaultGoogleServerClientId,
  );

  static const _iosClientId =
      '581614444950-j8dg9pkucv090rcvle4q0qf8p54n9jj3.apps.googleusercontent.com';

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<AppUser> signInWithEmail(String email, String password) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return await resolveProfile(credential.user!);
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_authMessage(error));
    }
  }

  Future<AppUser> signInWithGoogle() async {
    try {
      _googleInit ??= GoogleSignIn.instance.initialize(
        clientId: defaultTargetPlatform == TargetPlatform.iOS
            ? _iosClientId
            : null,
        serverClientId: _googleServerClientId,
      );
      await _googleInit;
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const AuthFailure(
          'Google did not return an ID token. Check the Android SHA-1 and '
          'GOOGLE_SERVER_CLIENT_ID configuration.',
        );
      }
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final result = await _auth.signInWithCredential(credential);
      return await resolveProfile(result.user!);
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthFailure('Google sign-in was cancelled.');
      }
      throw AuthFailure('Google sign-in failed: ${error.description ?? error.code.name}');
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_authMessage(error));
    }
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_authMessage(error));
    }
  }

  Future<void> signOut() async {
    if (_googleInit != null) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // Google not signed in; nothing to clear.
      }
    }
    await _auth.signOut();
  }

  /// Finds the pre-registered user record and links it to the auth uid.
  Future<AppUser> resolveProfile(User user) async {
    final email = user.email?.toLowerCase();
    if (email == null || email.isEmpty) {
      await signOut();
      throw const AuthFailure(
        'This account has no email address and is not registered as staff. '
        'Ask an admin to add it.',
      );
    }

    DocumentSnapshot<Map<String, dynamic>>? record;
    try {
      final byEmail = await _db.collection('users').doc(email).get();
      if (byEmail.exists) {
        record = byEmail;
      } else {
        final byUid = await _db.collection('users').doc(user.uid).get();
        if (byUid.exists) {
          record = byUid;
        } else {
          final query = await _db
              .collection('users')
              .where('email', isEqualTo: email)
              .limit(1)
              .get();
          if (query.docs.isNotEmpty) record = query.docs.first;
        }
      }
    } on FirebaseException {
      await signOut();
      throw const AuthFailure(
        'Could not verify staff access. Check your connection and '
        'Firestore rules, then try again.',
      );
    }

    if (record == null || !record.exists) {
      await signOut();
      throw AuthFailure(
        'The account $email is not registered as staff. '
        'Ask an admin to add it.',
      );
    }

    final profile = AppUser.fromDoc(record);
    if (!profile.active) {
      await signOut();
      throw const AuthFailure(
        'Your account has been deactivated. Ask an admin to reactivate it.',
      );
    }

    if (profile.uid != user.uid) {
      try {
        await record.reference.update({'uid': user.uid});
      } on FirebaseException {
        // The caller still has a valid, active session; linking can retry next
        // sign-in. The rules allow only this uid update for the account owner.
      }
    }

    return AppUser(
      id: record.id,
      uid: user.uid,
      name: profile.name,
      email: profile.email,
      role: profile.role,
      active: profile.active,
      createdAt: profile.createdAt,
    );
  }

  Stream<AppUser?> watchProfile(AppUser profile) =>
      _db.collection('users').doc(profile.docId).snapshots().map(
            (doc) => doc.exists ? AppUser.fromDoc(doc) : null,
          );

  String _authMessage(FirebaseAuthException error) => switch (error.code) {
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' =>
          'Incorrect email or password.',
        'invalid-email' => 'Enter a valid email address.',
        'user-disabled' => 'This account has been disabled.',
        'too-many-requests' =>
          'Too many attempts. Please wait and try again.',
        'network-request-failed' =>
          'Network unavailable. Check your connection.',
        _ => error.message ?? 'Sign-in failed. Please try again.',
      };
}
