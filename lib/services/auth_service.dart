import 'package:firebase_auth/firebase_auth.dart';
import '../data/weather_cache.dart';
import '../l10n/strings.dart';
import 'package:flutter/foundation.dart';

/// Handles login, sign up, guest login and log out with Firebase Auth.
/// Screens get it with Provider: context.read<AuthService>()
class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  AuthService() {
    // Rebuild screens (like Account) when the user changes
    _auth.userChanges().listen((_) => notifyListeners());
  }

  User? get user => _auth.currentUser;
  bool get isLoggedIn => user != null;
  bool get isGuest => user?.isAnonymous ?? false;

  String get displayName {
    final u = user;
    if (u == null || u.isAnonymous) return t('Guest traveler');
    if ((u.displayName ?? '').isNotEmpty) return u.displayName!;
    return (u.email ?? t('Traveler')).split('@').first;
  }

  String get email => user?.isAnonymous == true
      ? t('Not signed in')
      : (user?.email ?? '');

  /// "GG" from "Goyush Garayev"
  String get initials {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    final letters = parts.where((p) => p.isNotEmpty).take(2).map((p) => p[0]);
    final s = letters.join().toUpperCase();
    return s.isEmpty ? '?' : s;
  }

  Stream<User?> get authChanges => _auth.authStateChanges();

  /// true = someone is signed in (also guests), false = signed out.
  /// Used by AuthGate, so the widget itself never talks to Firebase.
  Stream<bool> get signedInChanges =>
      _auth.authStateChanges().map((user) => user != null);

  /// Each method returns null if OK, or an error message to show the user.
  Future<String?> signUp(String name, String email, String password) async {
    try {
      final UserCredential cred;
      final current = _auth.currentUser;
      if (current != null && current.isAnonymous) {
        // Guest makes an account: keep the same user id, so trips are kept
        cred = await current.linkWithCredential(EmailAuthProvider.credential(
            email: email.trim(), password: password));
      } else {
        cred = await _auth.createUserWithEmailAndPassword(
            email: email.trim(), password: password);
      }
      await cred.user?.updateDisplayName(name.trim());
      await cred.user?.reload();
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return _message(e);
    } catch (_) {
      return t('Something went wrong. Please try again.');
    }
  }

  Future<String?> logIn(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
          email: email.trim(), password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      return _message(e);
    } catch (_) {
      return t('Something went wrong. Please try again.');
    }
  }

  /// Google login.
  /// Chrome: Google popup. Android: Google page opens in the browser.
  /// A guest who uses Google keeps their trips (account is linked).
  Future<String?> signInWithGoogle() async {
    final provider = GoogleAuthProvider()..addScope('email');

    Future<UserCredential> signIn() => kIsWeb
        ? _auth.signInWithPopup(provider)
        : _auth.signInWithProvider(provider);

    try {
      final current = _auth.currentUser;
      if (current != null && current.isAnonymous) {
        try {
          if (kIsWeb) {
            await current.linkWithPopup(provider);
          } else {
            await current.linkWithProvider(provider);
          }
        } on FirebaseAuthException catch (e) {
          // This Google account already has a PathFolio account -> log in to it
          if (e.code == 'credential-already-in-use' ||
              e.code == 'email-already-in-use') {
            await signIn();
          } else {
            rethrow;
          }
        }
      } else {
        await signIn();
      }
      await _auth.currentUser?.reload();
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return _message(e);
    } catch (_) {
      return t('Google login failed. Please try again.');
    }
  }

  Future<String?> continueAsGuest() async {
    try {
      await _auth.signInAnonymously();
      return null;
    } on FirebaseAuthException catch (e) {
      return _message(e);
    } catch (_) {
      return t('Something went wrong. Please try again.');
    }
  }

  Future<String?> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      return _message(e);
    }
  }

  Future<void> logOut() async {
    await WeatherCache.clear(); // the next user must not get old data
    await _auth.signOut();
  }

  /// Turns Firebase error codes into simple messages.
  String _message(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
      case 'credential-already-in-use':
        return t('This email already has an account. Try logging in.');
      case 'invalid-email':
        return t('This email address is not valid.');
      case 'weak-password':
        return t('Password is too weak. Use at least 6 characters.');
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return t('Email or password is wrong.');
      case 'user-disabled':
        return t('This account is disabled.');
      case 'too-many-requests':
        return t('Too many tries. Wait a minute and try again.');
      case 'network-request-failed':
        return t('No internet connection.');
      case 'popup-closed-by-user':
      case 'cancelled-popup-request':
      case 'web-context-canceled':
      case 'canceled':
        return t('Google login was cancelled.');
      case 'popup-blocked':
        return t('The browser blocked the Google popup. Allow popups and try again.');
      case 'account-exists-with-different-credential':
        return t('This email already uses a password. Log in with email and password.');
      case 'operation-not-allowed':
        return t('This login method is not turned on in Firebase.');
      default:
        return e.message ?? t('Login failed ({code}).', {'code': e.code});
    }
  }
}
