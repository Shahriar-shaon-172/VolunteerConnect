import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Register
  Future<String?> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Send verification email
      await result.user!.sendEmailVerification();

      await _firestore.collection('users').doc(result.user!.uid).set({
        'name': name,
        'email': email,
        'role': role,
        'emailVerified': false,
        'createdAt': DateTime.now(),
      });

      // Sign out until verified
      await _auth.signOut();

      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // Login
Future<String?> login({
  required String email,
  required String password,
}) async {
  try {
    UserCredential result = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    // Check if email is verified
    if (!result.user!.emailVerified) {
      await _auth.signOut();
      return 'EMAIL_NOT_VERIFIED';
    }

    // Check password strength
    if (!_isPasswordStrong(password)) {
      await _auth.signOut();
      return 'WEAK_PASSWORD';
    }

    return null;
  } catch (e) {
    return e.toString();
  }
}

// Password strength checker
bool _isPasswordStrong(String password) {
  if (password.length < 8) return false;
  if (!password.contains(RegExp(r'[A-Z]'))) return false;
  if (!password.contains(RegExp(r'[a-z]'))) return false;
  if (!password.contains(RegExp(r'[0-9]'))) return false;
  if (!password.contains(RegExp(r'[@!#$%*]'))) return false;
  return true;
}

  // Resend verification email
  Future<String?> resendVerificationEmail({
    required String email,
    required String password,
  }) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      await result.user!.sendEmailVerification();
      await _auth.signOut();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // Forgot Password
  Future<String?> resetPassword({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // Logout
  Future<void> logout() async {
    await _auth.signOut();
  }

  // Current user
  User? get currentUser => _auth.currentUser;

  // Get user role
  Future<String?> getUserRole() async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .get();
      return (doc.data() as Map<String, dynamic>)['role'];
    } catch (e) {
      return null;
    }
  }
}