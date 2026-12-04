import 'dart:developer';
import 'package:advisor_app/data/models/user_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  //  Check if email is already registered in another role collection
  Future<bool> _isEmailRegisteredForAnotherRole(
    String email,
    String role,
  ) async {
    final userQuery = await _firestore
        .collection('users')
        .where('email', isEqualTo: email)
        .get();
    final shopOwnerQuery = await _firestore
        .collection('shopowners')
        .where('email', isEqualTo: email)
        .get();
    final adminQuery = await _firestore
        .collection('admins')
        .where('email', isEqualTo: email)
        .get();

    if (role == 'customer' &&
        (shopOwnerQuery.docs.isNotEmpty || adminQuery.docs.isNotEmpty)) {
      return true;
    }
    if (role == 'shopOwner' &&
        (userQuery.docs.isNotEmpty || adminQuery.docs.isNotEmpty)) {
      return true;
    }
    if (role == 'admin' &&
        (userQuery.docs.isNotEmpty || shopOwnerQuery.docs.isNotEmpty)) {
      return true;
    }

    return false;
  }

  // Save user info to Firestore (separate collections)
  Future<void> _saveUserToFirestore(
    User user,
    String role, {
    Map<String, dynamic>? extraFields,
  }) async {
    final collectionName = role == 'shopOwner'
        ? 'shopowners'
        : role == 'admin'
        ? 'admins'
        : 'users';

    final userDoc = _firestore.collection(collectionName).doc(user.uid);

    final appUser = AppUser(
      uid: user.uid,
      email: user.email ?? "",
      role: role,
      displayName: extraFields?['displayName'] ?? "",
      phone: extraFields?['phone'] ?? "",
      address: extraFields?['address'] ?? "",
      shop: extraFields?['shop'] ?? "",
      area: extraFields?['area'] ?? "",
      photoUrl: user.photoURL ?? "",
    );

    await userDoc.set(appUser.toMap(), SetOptions(merge: true));
    log("📦 Saved ${role.toUpperCase()} to Firestore: ${user.uid}");
  }

  //  Save email, uid, role locally
  Future<void> _saveUserLocally(
    User user,
    String role, {
    bool isNewUser = false,
    String? displayName,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('email', user.email ?? "");
    await prefs.setString('uid', user.uid);
    await prefs.setString('role', role);
    await prefs.setString('displayName', displayName ?? user.displayName ?? "");
    await prefs.setBool('isLoggedIn', true);
    await prefs.setBool('isNewUser', isNewUser);
  }

  //  Getters
  Future<bool> isLoggedIn() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool('isLoggedIn') ?? false;
    } catch (e) {
      log('Error checking login status: $e');
      return false;
    }
  }

  Future<String?> getEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('email');
  }

  Future<String?> getDisplayName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('displayName');
  }

  Future<String?> getUid() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('uid');
  }

  Future<String?> getRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('role');
  }

  //  Sign Up (Email + Password)
  Future<User?> signUpWithEmail({
    required String email,
    required String password,
    required String role,
    Map<String, dynamic>? extraFields,
    String? phone,
  }) async {
    try {
      // Prevent duplicate role conflict
      final isUsedForAnotherRole = await _isEmailRegisteredForAnotherRole(
        email,
        role,
      );
      if (isUsedForAnotherRole) {
        throw FirebaseAuthException(
          code: 'email-already-in-use-for-different-role',
          message: 'This email is already registered under another module.',
        );
      }

      // Create Firebase Auth account
      UserCredential userCredential = await _firebaseAuth
          .createUserWithEmailAndPassword(email: email, password: password);

      final user = userCredential.user;
      if (user != null) {
        await _saveUserToFirestore(user, role, extraFields: extraFields);
        await _saveUserLocally(
          user,
          role,
          isNewUser: true,
          displayName: extraFields?['displayName'],
        );
      }

      log(" New ${role.toUpperCase()} created: ${user?.uid}");
      return user;
    } on FirebaseAuthException catch (error) {
      log("Signup Error: ${error.code} - ${error.message}");
      rethrow;
    }
  }

  //  Sign In (with Role Check)
  Future<User?> signInWithEmail({
    required String email,
    required String password,
    required String role,
  }) async {
    try {
      UserCredential userCredential = await _firebaseAuth
          .signInWithEmailAndPassword(email: email, password: password);
      final user = userCredential.user;
      if (user == null) return null;

      final collectionName = role == "shopOwner"
          ? "shopowners"
          : role == "admin"
          ? "admins"
          : "users";
      final doc = await _firestore
          .collection(collectionName)
          .doc(user.uid)
          .get();

      if (!doc.exists) {
        throw FirebaseAuthException(
          code: 'user-not-found',
          message: 'No $role account found for this email.',
        );
      }

      final userData = doc.data()!;
      final firestoreRole = userData['role'];

      if (firestoreRole != role) {
        await signOut();
        throw FirebaseAuthException(
          code: 'invalid-role',
          message: 'This email is registered as $firestoreRole, not as $role.',
        );
      }

      await _saveUserLocally(
        user,
        role,
        isNewUser: false,
        displayName: userData['displayName'] ?? "",
      );

      log(" ${role.toUpperCase()} signed in: ${user.uid}");
      return user;
    } on FirebaseAuthException catch (error) {
      log(" Sign-in Error: ${error.code} - ${error.message}");
      rethrow;
    }
  }

  //  Forgot Password
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email);
      log(" Password reset email sent to $email");
    } on FirebaseAuthException catch (error) {
      log(" Password Reset Error: ${error.code} - ${error.message}");
      rethrow;
    }
  }

  //  Sign Out
  Future<void> signOut() async {
    await _firebaseAuth.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    log("User signed out successfully.");
  }

  Future<bool> isNewUser() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('isNewUser') ?? false;
  }

  Future<void> deleteAccount() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) throw Exception("No user is currently signed in.");

    // Get the role from local storage
    final role = await getRole() ?? "users";
    String collectionName;
    if (role == "shopOwner") {
      collectionName = "shopowners";
    } else if (role == "admin") {
      collectionName = "admins";
    } else {
      collectionName = "users";
    }

    // Delete Firestore document
    await _firestore
        .collection(collectionName)
        .doc(user.uid)
        .delete()
        .catchError((_) {});

    // Delete Firebase Auth account
    await user.delete();

    // Clear local storage
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    log("✅ $role account deleted successfully: ${user.uid}");
  }

  Future signInWithGoogle() async {}

  //  Google Sign-In Placeholder
  // Future<User?> signInWithGoogleCustomer({
  //   Map<String, dynamic>? extraFields,
  // }) async {
  //     try {
  //       // Trigger Google Sign-In
  //       final GoogleSignIn googleSignIn = GoogleSignIn();
  // await googleSignIn.initialize();

  //     final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

  //       if (googleUser == null) return null; // User cancelled sign-in

  //       final GoogleSignInAuthentication googleAuth = googleUser.authentication;

  //       // Create Firebase credential
  //       final credential = GoogleAuthProvider.credential(
  //         accessToken: googleAuth.accessToken,
  //         idToken: googleAuth.idToken,
  //       );

  //       // Sign in with Firebase
  //       UserCredential userCredential = await _firebaseAuth.signInWithCredential(
  //         credential,
  //       );
  //       final user = userCredential.user;
  //       if (user == null) return null;

  //       const role = 'customer';
  //       final collectionName = 'users';

  //       // Check if user exists in Firestore
  //       final doc = await _firestore
  //           .collection(collectionName)
  //           .doc(user.uid)
  //           .get();
  //       final isNewUser = !doc.exists;

  //       // Save to Firestore if new
  //       if (isNewUser) {
  //         await _saveUserToFirestore(user, role, extraFields: extraFields);
  //       }

  //       // Save locally
  //       await _saveUserLocally(
  //         user,
  //         role,
  //         isNewUser: isNewUser,
  //         displayName: extraFields?['displayName'] ?? user.displayName,
  //       );

  //       log("✅ CUSTOMER signed in with Google: ${user.uid}");
  //       return user;
  //     } on FirebaseAuthException catch (e) {
  //       log("Google Sign-In Error: ${e.code} - ${e.message}");
  //       rethrow;
  //     } catch (e) {
  //       log("Unexpected Google Sign-In Error: $e");
  //       rethrow;
  //     }
  // }
}
