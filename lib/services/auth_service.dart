import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase_options.dart';

/// Minimal snapshot of the signed-in user, identical in Firebase and
/// demo mode so the rest of the app never cares which backend is live.
class CvUser {
  final String uid;
  final String email;
  final String displayName;
  const CvUser(
      {required this.uid, required this.email, required this.displayName});
}

/// Wraps Firebase Auth. If Firebase isn't configured yet (placeholder
/// firebase_options.dart) the service falls back to a local demo account
/// so the whole app remains usable out of the box.
class AuthService extends ChangeNotifier {
  bool _firebaseReady = false;
  bool get firebaseReady => _firebaseReady;

  CvUser? _user;
  CvUser? get user => _user;
  bool get signedIn => _user != null;

  Future<void> init() async {
    if (!DefaultFirebaseOptions.isPlaceholder) {
      try {
        await Firebase.initializeApp(
            options: DefaultFirebaseOptions.currentPlatform);
        _firebaseReady = true;
        FirebaseAuth.instance.authStateChanges().listen((u) {
          _user = u == null
              ? null
              : CvUser(
                  uid: u.uid,
                  email: u.email ?? '',
                  displayName: u.displayName ?? 'Collector',
                );
          notifyListeners();
        });
      } catch (e) {
        debugPrint('Firebase init failed, running in demo mode: $e');
        _firebaseReady = false;
      }
    }
    if (!_firebaseReady) {
      // Restore a previously created demo session.
      final prefs = await SharedPreferences.getInstance();
      final email = prefs.getString('demo_email');
      final name = prefs.getString('demo_name');
      if (email != null && name != null) {
        _user = CvUser(uid: 'demo-$email', email: email, displayName: name);
      }
    }
    notifyListeners();
  }

  Future<String?> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    if (_firebaseReady) {
      try {
        final cred = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(email: email, password: password);
        await cred.user?.updateDisplayName(name);
        await cred.user?.reload();
        final u = FirebaseAuth.instance.currentUser;
        _user = CvUser(
            uid: u!.uid, email: u.email ?? email, displayName: name);
        // Create the user profile document.
        await FirebaseFirestore.instance.collection('users').doc(u.uid).set({
          'name': name,
          'email': email,
          'createdAt': FieldValue.serverTimestamp(),
          'isSeller': false,
        });
        notifyListeners();
        return null;
      } on FirebaseAuthException catch (e) {
        return _friendly(e);
      } catch (e) {
        return 'Something went wrong. Please try again.';
      }
    }
    return _demoSignIn(name: name, email: email);
  }

  Future<String?> signIn(
      {required String email, required String password}) async {
    if (_firebaseReady) {
      try {
        await FirebaseAuth.instance
            .signInWithEmailAndPassword(email: email, password: password);
        return null;
      } on FirebaseAuthException catch (e) {
        return _friendly(e);
      } catch (e) {
        return 'Something went wrong. Please try again.';
      }
    }
    final prettyName = email.split('@').first;
    return _demoSignIn(
        name: prettyName.isEmpty ? 'Collector' : prettyName, email: email);
  }

  Future<String?> _demoSignIn(
      {required String name, required String email}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('demo_email', email);
    await prefs.setString('demo_name', name);
    _user = CvUser(uid: 'demo-$email', email: email, displayName: name);
    notifyListeners();
    return null;
  }

  Future<void> signOut() async {
    if (_firebaseReady) {
      await FirebaseAuth.instance.signOut();
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('demo_email');
    await prefs.remove('demo_name');
    _user = null;
    notifyListeners();
  }

  String _friendly(FirebaseAuthException e) => switch (e.code) {
        'email-already-in-use' =>
          'An account already exists for that email. Try signing in.',
        'invalid-email' => 'That email address looks invalid.',
        'weak-password' => 'Password is too weak - use at least 6 characters.',
        'user-not-found' || 'wrong-password' || 'invalid-credential' =>
          'Email or password is incorrect.',
        'too-many-requests' =>
          'Too many attempts. Please wait a moment and retry.',
        'network-request-failed' =>
          'Network error - check your connection and retry.',
        _ => e.message ?? 'Authentication failed (${e.code}).',
      };
}
