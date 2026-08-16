import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<UserCredential?> signInWithGoogle() async {
    try {
      // 1. បើក Pop-up ជ្រើសរើស Google Account
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) return null; // Cancelled by user

      // 2. សម្រាប់ google_sign_in v7.x.x៖ ទាញយក authentication ដោយប្រើ await
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // 3. បង្កើត Credential សម្រាប់ Firebase
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // 4. Sign in ចូល Firebase Authentication
      UserCredential userCredential =
          await _auth.signInWithCredential(credential);

      final user = userCredential.user;

      if (user != null) {
        DocumentSnapshot userDoc =
            await _firestore.collection('users').doc(user.uid).get();

        // ប្រសិនបើមិនទាន់មាន User ក្នុង Firestore ទេ នោះនឹងបង្កើតថ្មី
        if (!userDoc.exists) {
          await _firestore.collection('users').doc(user.uid).set({
            'uid': user.uid,
            'displayName': user.displayName ?? 'No Name',
            'email': user.email ?? '',
            'photoUrl': user.photoURL ?? '',
            'role': 'customer',
            'isActive': true,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }

      return userCredential;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> signOut() async {
    await GoogleSignIn().signOut();
    await _auth.signOut();
  }
}