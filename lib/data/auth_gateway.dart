import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class AuthUser {
  const AuthUser(this.uid, this.email, {this.verified = true});
  final String uid;
  final String email;
  final bool verified;
}

/// An error that is safe to show to the user as it is.
class AppError implements Exception {
  const AppError(this.message);
  final String message;
  @override
  String toString() => message;
}

/// The database rules said no. [what] names the operation and record.
class Refused extends AppError {
  const Refused(this.what) : super('The server refused this request ($what).');
  final String what;
}

abstract class AuthGateway {
  AuthUser? get current;
  Stream<AuthUser?> get changes;
  Future<AuthUser> signIn(String email, String password);
  Future<AuthUser> signUp(String email, String password);
  Future<AuthUser?> signInWithProvider(String provider);
  Future<void> sendPasswordReset(String email);
  Future<void> sendVerification();
  Future<AuthUser?> reload();
  Future<void> reauthenticate(String password);
  Future<void> signOut();
}

class FirebaseAuthGateway extends AuthGateway {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  AuthUser? _map(User? u) => u == null ? null : AuthUser(u.uid, (u.email ?? '').toLowerCase(), verified: u.emailVerified);

  @override
  AuthUser? get current => _map(_auth.currentUser);
  @override
  Stream<AuthUser?> get changes => _auth.userChanges().map(_map);

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on FirebaseAuthException catch (e) {
      throw AppError(authMessage(e.code));
    }
  }

  static String authMessage(String code) => switch (code) {
        'invalid-credential' || 'wrong-password' || 'user-not-found' => 'Email or password is incorrect.',
        'email-already-in-use' => 'An account with this email already exists. Sign in instead.',
        'weak-password' => 'Please choose a stronger password.',
        'invalid-email' => 'Please enter a valid email address.',
        'user-disabled' => 'This account has been disabled. Contact your centre.',
        'too-many-requests' => 'Too many attempts. Wait a few minutes and try again.',
        'network-request-failed' => 'No internet connection. Check your network and try again.',
        'requires-recent-login' => 'Please sign in again to continue.',
        'operation-not-allowed' => 'This sign-in method is not switched on yet. Use your email instead.',
        'unauthorized-domain' => 'This website is not yet allowed to use this sign-in. Use your email instead.',
        'popup-blocked' => 'Your browser blocked the sign-in window. Allow pop-ups and try again.',
        'account-exists-with-different-credential' => 'This email already has an account. Sign in with your password.',
        _ => 'Sign-in failed ($code). Please try again.',
      };

  @override
  Future<AuthUser> signIn(String email, String password) => _guard(() async =>
      _map((await _auth.signInWithEmailAndPassword(email: email, password: password)).user)!);

  @override
  Future<AuthUser> signUp(String email, String password) => _guard(() async {
        final c = await _auth.createUserWithEmailAndPassword(email: email, password: password);
        try {
          await c.user!.sendEmailVerification();
        } on FirebaseAuthException {
          // The account exists. The verify screen offers "Send again".
        }
        return _map(c.user)!;
      });

  @override
  Future<AuthUser?> signInWithProvider(String provider) async {
    try {
      final AuthProvider p = provider == 'apple' ? (AppleAuthProvider()..addScope('email')) : GoogleAuthProvider();
      final c = kIsWeb ? await _auth.signInWithPopup(p) : await _auth.signInWithProvider(p);
      return _map(c.user);
    } on FirebaseAuthException catch (e) {
      if (e.code.contains('cancel') || e.code == 'popup-closed-by-user') return null;
      throw AppError(authMessage(e.code));
    }
  }

  @override
  Future<void> sendPasswordReset(String email) => _guard(() => _auth.sendPasswordResetEmail(email: email));
  @override
  Future<void> sendVerification() => _guard(() async => _auth.currentUser?.sendEmailVerification());
  @override
  Future<AuthUser?> reload() => _guard(() async {
        await _auth.currentUser?.reload();
        await _auth.currentUser?.getIdToken(true);
        return current;
      });
  @override
  Future<void> reauthenticate(String password) => _guard(() async {
        final u = _auth.currentUser!;
        await u.reauthenticateWithCredential(EmailAuthProvider.credential(email: u.email!, password: password));
      });
  @override
  Future<void> signOut() => _auth.signOut();
}

/// In-memory accounts for tests.
class MemoryAuthGateway extends AuthGateway {
  final Map<String, (String, String)> _accounts = {};
  final _changes = StreamController<AuthUser?>.broadcast();
  AuthUser? _current;

  @override
  AuthUser? get current => _current;
  @override
  Stream<AuthUser?> get changes => _changes.stream;

  AuthUser _enter(AuthUser? u) {
    _current = u;
    _changes.add(u);
    return u ?? const AuthUser('', '');
  }

  String add(String email, String password, [String? uid]) {
    final id = uid ?? 'u${_accounts.length + 1}';
    _accounts[email.toLowerCase()] = (id, password);
    return id;
  }

  @override
  Future<AuthUser> signIn(String email, String password) async {
    final a = _accounts[email.toLowerCase()];
    if (a == null || a.$2 != password) throw const AppError('Email or password is incorrect.');
    return _enter(AuthUser(a.$1, email.toLowerCase()));
  }

  @override
  Future<AuthUser> signUp(String email, String password) async {
    if (_accounts.containsKey(email.toLowerCase())) {
      throw const AppError('An account with this email already exists. Sign in instead.');
    }
    return _enter(AuthUser(add(email, password), email.toLowerCase()));
  }

  @override
  Future<AuthUser?> signInWithProvider(String provider) async => null;
  @override
  Future<void> sendPasswordReset(String email) async {}
  @override
  Future<void> sendVerification() async {}
  @override
  Future<AuthUser?> reload() async => _current;
  @override
  Future<void> reauthenticate(String password) async {
    if (_accounts[_current?.email]?.$2 != password) throw const AppError('Password is incorrect.');
  }

  @override
  Future<void> signOut() async => _enter(null);
}
