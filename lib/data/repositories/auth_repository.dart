import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final DatabaseReference _db = FirebaseDatabase.instance.ref();
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  static bool _isGoogleInitialized = false;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<User?> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;
    if (user != null) {
      await user.updateDisplayName(name.trim());
      await _db.child('users').child(user.uid).set({
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
      });
    }
    return user;
  }

  Future<User?> login({required String email, required String password}) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return credential.user;
  }

  Future<User?> signInWithGoogle() async {
    User? user;

    if (kIsWeb) {
      // Chrome / Web-এর জন্য সরাসরি Firebase Popup Sign-In
      final GoogleAuthProvider googleProvider = GoogleAuthProvider();
      final UserCredential userCredential = await _auth.signInWithPopup(
        googleProvider,
      );
      user = userCredential.user;
    } else {
      // Android / Mobile-এর জন্য Native Google Sign-In
      if (!_isGoogleInitialized) {
        await _googleSignIn.initialize(
          serverClientId:
              'তোমার_WEB_CLIENT_ID_এখানে_বসাও.apps.googleusercontent.com',
        );
        _isGoogleInitialized = true;
      }

      final GoogleSignInAccount googleUser = await _googleSignIn.authenticate();
      final GoogleSignInAuthentication googleAuth = googleUser.authentication;

      final OAuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential = await _auth.signInWithCredential(
        credential,
      );
      user = userCredential.user;
    }

    if (user != null) {
      await _db.child('users').child(user.uid).update({
        'name': user.displayName ?? 'Smart Home User',
        'email': (user.email ?? '').toLowerCase(),
      });
    }
    return user;
  }

  Future<void> logout() async {
    if (!kIsWeb && _isGoogleInitialized) {
      await _googleSignIn.signOut();
    }
    await _auth.signOut();
  }
}
