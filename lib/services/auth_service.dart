import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'refs.dart';

// Accounts (Firebase Auth) and the one-time consent notice.
// register and login return null on success, or an error message to show.
class AuthService {
  static Future<String?> register(String name, String email, String pass) async {
    try {
      final cred = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email.trim(), password: pass);
      await cred.user?.updateDisplayName(name.trim());
      await FirebaseAuth.instance.currentUser?.reload();
      return null;
    } on FirebaseAuthException catch (e) {
      return _authMessage(e.code);
    } catch (_) {
      return 'Something went wrong. Check your internet and try again.';
    }
  }

  static Future<String?> login(String email, String pass) async {
    try {
      await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email.trim(), password: pass);
      return null;
    } on FirebaseAuthException catch (e) {
      return _authMessage(e.code);
    } catch (_) {
      return 'Something went wrong. Check your internet and try again.';
    }
  }

  static String _authMessage(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'This email is already registered. Try logging in.';
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'weak-password':
        return 'Password is too weak. Use at least 8 characters with a mix of letters, numbers and symbols.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email or password is wrong.';
      case 'network-request-failed':
        return 'No internet connection.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a bit and try again.';
      default:
        return 'Something went wrong ($code).';
    }
  }

  static Future<Map<String, dynamic>?> getUser() async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return null;
    return {'name': u.displayName ?? 'there', 'email': u.email ?? ''};
  }

  static Future<bool> isLoggedIn() async =>
      FirebaseAuth.instance.currentUser != null;

  static Future<void> logout() async => FirebaseAuth.instance.signOut();

  // ---- consent notice ----
  static Future<bool> hasConsent() async {
    try {
      final m = (await userDoc().get()).data();
      return m != null && m['consentAt'] != null;
    } catch (_) {
      return false;
    }
  }

  static Future<void> saveConsent() async {
    await userDoc()
        .set({'consentAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
  }
}