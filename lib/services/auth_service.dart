import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Current user
  User? get currentUser => _auth.currentUser;

  // Auth state stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // REGISTER
  Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String role,
  }) async {
    try {
      // Create user with email & password
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      // Save user details to Firestore
      await _firestore.collection('users').doc(result.user!.uid).set({
        'fullName': fullName.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'role': role,
        'createdAt': FieldValue.serverTimestamp(),
        'isApproved': role == 'Vet' ? false : true,
      });

      return {'success': true};
    } on FirebaseAuthException catch (e) {
      return {'success': false, 'message': _handleError(e.code)};
    } catch (e) {
      return {'success': false, 'message': 'Something went wrong.'};
    }
  }

  // LOGIN
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      // Get user role from Firestore
      final doc = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .get();

      if (!doc.exists) {
        return {'success': false, 'message': 'User data not found.'};
      }

      final role = doc.data()!['role'];
      final isApproved = doc.data()!['isApproved'] ?? true;

      // Block unapproved vets
      if (role == 'Vet' && !isApproved) {
        await _auth.signOut();
        return {
          'success': false,
          'message': 'Your vet account is pending admin approval.',
        };
      }

      return {'success': true, 'role': role};
    } on FirebaseAuthException catch (e) {
      return {'success': false, 'message': _handleError(e.code)};
    } catch (e) {
      return {'success': false, 'message': 'Something went wrong.'};
    }
  }

  // LOGOUT
  Future<void> logout() async {
    await _auth.signOut();
  }

  // GET USER DATA
  Future<Map<String, dynamic>?> getUserData() async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .get();
      return doc.data();
    } catch (e) {
      return null;
    }
  }

  // ERROR HANDLER
  String _handleError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'invalid-email':
        return 'Invalid email address.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'too-many-requests':
        return 'Too many attempts. Try again later.';
      default:
        return 'Authentication failed. Try again.';
    }
  }
}
