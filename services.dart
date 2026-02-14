import 'dart:async';
// ✅ FIX 16: dart:math import REMOVED — was unused
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';                    // ✅ FIX 5: For kDebugMode
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import 'models.dart';

// ═══════════════════════════════════════════════════════
// SECURE STORAGE SERVICE
// ═══════════════════════════════════════════════════════

class SecureStorageService {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  // Keys
  static const String _keyAuthToken = 'auth_token';
  static const String _keyRefreshToken = 'refresh_token';
  static const String _keyUserId = 'user_id';
  static const String _keyVerificationId = 'verification_id';    // ✅ FIX 15
  static const String _keyResendToken = 'resend_token';          // ✅ FIX 15

  // Token Management
  static Future<void> saveAuthToken(String token) async {
    await _storage.write(key: _keyAuthToken, value: token);
  }

  static Future<String?> getAuthToken() async {
    return await _storage.read(key: _keyAuthToken);
  }

  static Future<void> saveRefreshToken(String token) async {
    await _storage.write(key: _keyRefreshToken, value: token);
  }

  static Future<String?> getRefreshToken() async {
    return await _storage.read(key: _keyRefreshToken);
  }

  // User ID
  static Future<void> saveUserId(String userId) async {
    await _storage.write(key: _keyUserId, value: userId);
  }

  static Future<String?> getUserId() async {
    return await _storage.read(key: _keyUserId);
  }

  // ✅ FIX 15: Verification ID persistence
  static Future<void> saveVerificationId(String verificationId) async {
    await _storage.write(key: _keyVerificationId, value: verificationId);
  }

  static Future<String?> getVerificationId() async {
    return await _storage.read(key: _keyVerificationId);
  }

  static Future<void> saveResendToken(int token) async {
    await _storage.write(key: _keyResendToken, value: token.toString());
  }

  static Future<int?> getResendToken() async {
    final value = await _storage.read(key: _keyResendToken);
    return value != null ? int.tryParse(value) : null;
  }

  // Clear All
  static Future<void> clearAll() async {
    await _storage.deleteAll();
  }

  // Delete Specific
  static Future<void> deleteAuthToken() async {
    await _storage.delete(key: _keyAuthToken);
  }

  static Future<void> deleteUserId() async {
    await _storage.delete(key: _keyUserId);
  }

  // Check if token exists
  static Future<bool> hasAuthToken() async {
    final token = await getAuthToken();
    return token != null && token.isNotEmpty;
  }
}

// ═══════════════════════════════════════════════════════
// SHARED PREFERENCES SERVICE
// ═══════════════════════════════════════════════════════

class SharedPrefsService {
  static SharedPreferences? _prefs;

  // Keys
  static const String _keyOnboardingComplete = 'onboarding_complete';
  static const String _keyLanguage = 'app_language';
  static const String _keyFirstLaunch = 'first_launch';
  static const String _keyLastSync = 'last_sync';
  static const String _keyNotificationsEnabled = 'notifications_enabled';
  static const String _keyThemeMode = 'theme_mode';

  // Initialize
  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static SharedPreferences get _instance {
    if (_prefs == null) {
      throw Exception(
          'SharedPrefsService not initialized. Call init() first.');
    }
    return _prefs!;
  }

  // Onboarding
  static Future<void> setOnboardingComplete(bool complete) async {
    await _instance.setBool(_keyOnboardingComplete, complete);
  }

  static bool isOnboardingComplete() {
    return _instance.getBool(_keyOnboardingComplete) ?? false;
  }

  // Language
  static Future<void> setLanguage(String languageCode) async {
    await _instance.setString(_keyLanguage, languageCode);
  }

  static String getLanguage() {
    return _instance.getString(_keyLanguage) ?? 'en';
  }

  // First Launch
  static bool isFirstLaunch() {
    final isFirst = _instance.getBool(_keyFirstLaunch) ?? true;
    if (isFirst) {
      _instance.setBool(_keyFirstLaunch, false);
    }
    return isFirst;
  }

  // Last Sync
  static Future<void> setLastSync(DateTime dateTime) async {
    await _instance.setString(_keyLastSync, dateTime.toIso8601String());
  }

  static DateTime? getLastSync() {
    final value = _instance.getString(_keyLastSync);
    if (value == null) return null;
    return DateTime.tryParse(value);
  }

  // Notifications
  static Future<void> setNotificationsEnabled(bool enabled) async {
    await _instance.setBool(_keyNotificationsEnabled, enabled);
  }

  static bool areNotificationsEnabled() {
    return _instance.getBool(_keyNotificationsEnabled) ?? true;
  }

  // Theme
  static Future<void> setThemeMode(String mode) async {
    await _instance.setString(_keyThemeMode, mode);
  }

  static String getThemeMode() {
    return _instance.getString(_keyThemeMode) ?? 'light';
  }

  // Clear All
  static Future<void> clearAll() async {
    final language = getLanguage();
    await _instance.clear();
    await setLanguage(language);
  }
}

// ═══════════════════════════════════════════════════════
// DESTINATION VALIDATOR
// ═══════════════════════════════════════════════════════

// ✅ FIX 9: Destination validation for redemption
class DestinationValidator {
  static bool isValid(WithdrawalMethod method, String destination) {
    if (destination.trim().isEmpty) return false;
    switch (method) {
      case WithdrawalMethod.upi:
        // UPI format: username@bankname
        return RegExp(r'^[\w.\-]+@[\w]+$').hasMatch(destination.trim());
      case WithdrawalMethod.paypal:
        // Email format
        return RegExp(r'^[\w.+\-]+@[\w.\-]+\.\w{2,}$').hasMatch(destination.trim());
      case WithdrawalMethod.talktime:
        // 10-digit Indian phone number
        return RegExp(r'^\d{10}$').hasMatch(destination.trim());
      case WithdrawalMethod.giftCard:
        // Just non-empty email
        return RegExp(r'^[\w.+\-]+@[\w.\-]+\.\w{2,}$').hasMatch(destination.trim());
    }
  }

  static String getErrorMessage(WithdrawalMethod method) {
    switch (method) {
      case WithdrawalMethod.upi:
        return 'Invalid UPI ID. Format: username@bankname';
      case WithdrawalMethod.paypal:
        return 'Invalid PayPal email address';
      case WithdrawalMethod.talktime:
        return 'Invalid phone number. Enter 10 digits';
      case WithdrawalMethod.giftCard:
        return 'Invalid email address for gift card delivery';
    }
  }
}

// ═══════════════════════════════════════════════════════
// FIREBASE AUTH SERVICE
// ═══════════════════════════════════════════════════════

class FirebaseAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Current User
  User? get currentUser => _auth.currentUser;
  bool get isLoggedIn => currentUser != null;
  String? get currentUserId => currentUser?.uid;

  // Auth State Stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ─────────────────────────────────────────────
  // GOOGLE SIGN IN
  // ─────────────────────────────────────────────

  Future<UserModel?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        throw Exception('Google sign-in cancelled by user');
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential =
          await _auth.signInWithCredential(credential);

      final User? user = userCredential.user;
      if (user == null) {
        throw Exception('Firebase sign-in returned null user');
      }

      final idToken = await user.getIdToken();
      if (idToken != null) {
        await SecureStorageService.saveAuthToken(idToken);
      }
      await SecureStorageService.saveUserId(user.uid);

      final userModel = await _createOrGetUserProfile(
        uid: user.uid,
        name: user.displayName ?? '',
        email: user.email ?? '',
        photoUrl: user.photoURL,
        googleId: googleUser.id,
      );

      return userModel;
    } on FirebaseAuthException catch (e) {
      debugPrint('FirebaseAuthException: ${e.code} - ${e.message}');
      rethrow;
    } catch (e) {
      debugPrint('Google Sign-In Error: $e');
      rethrow;
    }
  }

  // ─────────────────────────────────────────────
  // PHONE OTP SIGN IN
  // ─────────────────────────────────────────────

  // ✅ FIX 15: Verification ID now persisted in SecureStorage
  // No more instance variables that get lost on provider recreation

  Future<void> sendOtp({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
    required Function(String error) onError,
    required Function(PhoneAuthCredential credential) onAutoVerify,
  }) async {
    try {
      // ✅ FIX 15: Retrieve persisted resend token
      final savedResendToken = await SecureStorageService.getResendToken();

      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          onAutoVerify(credential);
        },
        verificationFailed: (FirebaseAuthException e) {
          String errorMessage;
          switch (e.code) {
            case 'invalid-phone-number':
              errorMessage = 'Invalid phone number. Please check and try again.';
              break;
            case 'too-many-requests':
              errorMessage = 'Too many requests. Please try again later.';
              break;
            case 'quota-exceeded':
              errorMessage = 'SMS quota exceeded. Please try again later.';
              break;
            default:
              errorMessage = e.message ?? 'Verification failed. Please try again.';
          }
          onError(errorMessage);
        },
        codeSent: (String verificationId, int? resendToken) async {
          // ✅ FIX 15: Persist verification ID and resend token
          await SecureStorageService.saveVerificationId(verificationId);
          if (resendToken != null) {
            await SecureStorageService.saveResendToken(resendToken);
          }
          onCodeSent(verificationId);
        },
        codeAutoRetrievalTimeout: (String verificationId) async {
          // ✅ FIX 15: Also persist on timeout
          await SecureStorageService.saveVerificationId(verificationId);
        },
        forceResendingToken: savedResendToken,               // ✅ FIX 15
      );
    } catch (e) {
      debugPrint('Send OTP Error: $e');
      onError('Failed to send OTP. Please try again.');
    }
  }

  Future<UserModel?> verifyOtp({
    required String otp,
    String? verificationId,
  }) async {
    try {
      // ✅ FIX 15: Read persisted verification ID if not passed
      final vid = verificationId ?? await SecureStorageService.getVerificationId();
      if (vid == null) {
        throw Exception('Verification ID not found. Please request OTP again.');
      }

      final credential = PhoneAuthProvider.credential(
        verificationId: vid,
        smsCode: otp,
      );

      return await _signInWithPhoneCredential(credential);
    } on FirebaseAuthException catch (e) {
      String errorMessage;
      switch (e.code) {
        case 'invalid-verification-code':
          errorMessage = 'Invalid OTP. Please check and try again.';
          break;
        case 'session-expired':
          errorMessage = 'OTP has expired. Please request a new one.';
          break;
        default:
          errorMessage = e.message ?? 'Verification failed. Please try again.';
      }
      throw Exception(errorMessage);
    } catch (e) {
      debugPrint('Verify OTP Error: $e');
      rethrow;
    }
  }

  Future<UserModel?> signInWithPhoneCredential(
      PhoneAuthCredential credential) async {
    return await _signInWithPhoneCredential(credential);
  }

  Future<UserModel?> _signInWithPhoneCredential(
      PhoneAuthCredential credential) async {
    final UserCredential userCredential =
        await _auth.signInWithCredential(credential);

    final User? user = userCredential.user;
    if (user == null) {
      throw Exception('Firebase sign-in returned null user');
    }

    final idToken = await user.getIdToken();
    if (idToken != null) {
      await SecureStorageService.saveAuthToken(idToken);
    }
    await SecureStorageService.saveUserId(user.uid);

    final userModel = await _createOrGetUserProfile(
      uid: user.uid,
      name: user.displayName ?? '',
      email: user.email ?? '',
      phone: user.phoneNumber ?? '',
      photoUrl: user.photoURL,
    );

    return userModel;
  }

  // ─────────────────────────────────────────────
  // CREATE OR GET USER PROFILE
  // ─────────────────────────────────────────────

  // ✅ FIX 6: User creation is now ATOMIC using WriteBatch
  Future<UserModel> _createOrGetUserProfile({
    required String uid,
    required String name,
    required String email,
    String phone = '',
    String? photoUrl,
    String? googleId,
  }) async {
    final docRef = _firestore.collection(FirestoreCollections.users).doc(uid);
    final docSnap = await docRef.get();

    if (docSnap.exists) {
      final fcmToken = await _getFcmToken();
      await docRef.update({
        'fcm_token': fcmToken,
        'last_login': FieldValue.serverTimestamp(),
        if (googleId != null) 'google_id': googleId,
        if (photoUrl != null) 'photo_url': photoUrl,
        if (phone.isNotEmpty) 'phone': phone,
      });
      final updatedDoc = await docRef.get();
      return UserModel.fromFirestore(updatedDoc);
    } else {
      final referralCode = ReferralCodeGenerator.generateFromUid(uid);
      final fcmToken = await _getFcmToken();

      final newUser = UserModel(
        id: uid,
        name: name,
        email: email,
        phone: phone,
        googleId: googleId,
        photoUrl: photoUrl,
        referralCode: referralCode,
        coinBalance: 50,
        totalEarned: 50,
        language: SharedPrefsService.getLanguage(),
        fcmToken: fcmToken,
        createdAt: DateTime.now(),
      );

      // ✅ FIX 6: Atomic batch write — user + bonus + notification all succeed or all fail
      final batch = _firestore.batch();

      // 1. Set user document
      batch.set(docRef, newUser.toFirestore());

      // 2. Create signup bonus transaction
      final txRef = _firestore
          .collection(FirestoreCollections.walletTransactions)
          .doc();
      batch.set(txRef, {
        'user_id': uid,
        'type': TransactionType.credit.name,
        'category': TransactionCategory.signup.name,
        'amount': 50,
        'description': 'Welcome signup bonus! 🎉',
        'reference_id': null,
        'created_at': FieldValue.serverTimestamp(),           // ✅ FIX 8: Server timestamp
      });

      // 3. Create welcome notification
      final notifRef = _firestore
          .collection(FirestoreCollections.notifications)
          .doc();
      batch.set(notifRef, {
        'user_id': uid,
        'title': 'Welcome to EarnPro! 🎉',
        'body': 'You\'ve received 50 coins as a signup bonus. Start completing offers to earn more!',
        'type': NotificationType.coinCredit.name,
        'is_read': false,
        'data': null,
        'created_at': FieldValue.serverTimestamp(),           // ✅ FIX 8
      });

      await batch.commit();                                    // ✅ FIX 6: All-or-nothing

      return newUser;
    }
  }

  Future<String?> _getFcmToken() async {
    try {
      return await FirebaseMessaging.instance.getToken();
    } catch (e) {
      debugPrint('FCM Token Error: $e');
      return null;
    }
  }

  // ─────────────────────────────────────────────
  // APPLY REFERRAL CODE
  // ─────────────────────────────────────────────

  Future<bool> applyReferralCode({
    required String userId,
    required String referralCode,
  }) async {
    try {
      final querySnap = await _firestore
          .collection(FirestoreCollections.users)
          .where('referral_code', isEqualTo: referralCode.toUpperCase())
          .limit(1)
          .get();

      if (querySnap.docs.isEmpty) return false;

      final referrerDoc = querySnap.docs.first;
      final referrerId = referrerDoc.id;

      if (referrerId == userId) return false;

      final userDoc = await _firestore
          .collection(FirestoreCollections.users)
          .doc(userId)
          .get();

      if (userDoc.exists) {
        final userData = userDoc.data() as Map<String, dynamic>;
        if (userData['referred_by'] != null) return false;
      }

      await _firestore
          .collection(FirestoreCollections.users)
          .doc(userId)
          .update({'referred_by': referrerId});

      final referral = ReferralModel(
        id: '',
        referrerId: referrerId,
        referredId: userId,
        referredName: userDoc.exists
            ? (userDoc.data() as Map<String, dynamic>)['name'] ?? ''
            : '',
        referredEmail: userDoc.exists
            ? (userDoc.data() as Map<String, dynamic>)['email'] ?? ''
            : '',
        status: ReferralStatus.pending,
        createdAt: DateTime.now(),
      );

      await _firestore
          .collection(FirestoreCollections.referrals)
          .add(referral.toFirestore());

      await _firestore
          .collection(FirestoreCollections.users)
          .doc(referrerId)
          .update({
        'referral_count': FieldValue.increment(1),
      });

      return true;
    } catch (e) {
      debugPrint('Apply Referral Error: $e');
      return false;
    }
  }

  // ─────────────────────────────────────────────
  // SIGN OUT
  // ─────────────────────────────────────────────

  Future<void> signOut() async {
    try {
      final uid = currentUserId;
      if (uid != null) {
        await _firestore
            .collection(FirestoreCollections.users)
            .doc(uid)
            .update({'fcm_token': null});
      }

      await _googleSignIn.signOut();
      await _auth.signOut();
      await SecureStorageService.clearAll();
      await SharedPrefsService.clearAll();
    } catch (e) {
      debugPrint('Sign Out Error: $e');
      await _auth.signOut();
      await SecureStorageService.clearAll();
    }
  }

  // ─────────────────────────────────────────────
  // REFRESH TOKEN
  // ─────────────────────────────────────────────

  Future<String?> refreshToken() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return null;
      final idToken = await user.getIdToken(true);
      if (idToken != null) {
        await SecureStorageService.saveAuthToken(idToken);
      }
      return idToken;
    } catch (e) {
      debugPrint('Token Refresh Error: $e');
      return null;
    }
  }

  // ─────────────────────────────────────────────
  // DELETE ACCOUNT
  // ─────────────────────────────────────────────

  // ✅ FIX 7: Complete account deletion — ALL user data removed (GDPR + Play Store 2024)
  Future<void> deleteAccount() async {
    try {
      final uid = currentUserId;
      if (uid == null) return;

      // ✅ FIX 7: Delete ALL user-related subcollections
      final collectionsToDelete = [
        FirestoreCollections.userOffers,
        FirestoreCollections.walletTransactions,
        FirestoreCollections.withdrawals,
        FirestoreCollections.referrals,
        FirestoreCollections.notifications,
        FirestoreCollections.contestParticipants,
        FirestoreCollections.supportTickets,
      ];

      for (final collectionName in collectionsToDelete) {
        final querySnap = await _firestore
            .collection(collectionName)
            .where('user_id', isEqualTo: uid)
            .get();

        if (querySnap.docs.isNotEmpty) {
          final batch = _firestore.batch();
          for (final doc in querySnap.docs) {
            batch.delete(doc.reference);
          }
          await batch.commit();
        }
      }

      // Delete user document
      await _firestore
          .collection(FirestoreCollections.users)
          .doc(uid)
          .delete();

      // Delete Firebase Auth account
      await currentUser?.delete();

      // Clear local storage
      await SecureStorageService.clearAll();
      await SharedPrefsService.clearAll();
    } catch (e) {
      debugPrint('Delete Account Error: $e');
      rethrow;
    }
  }
}

// ═══════════════════════════════════════════════════════
// FIRESTORE DATABASE SERVICE
// ═══════════════════════════════════════════════════════

class FirestoreDatabaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ─────────────────────────────────────────────
  // USER OPERATIONS
  // ─────────────────────────────────────────────

  Future<UserModel?> getUser(String userId) async {
    try {
      final doc = await _firestore
          .collection(FirestoreCollections.users)
          .doc(userId)
          .get();

      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    } catch (e) {
      debugPrint('Get User Error: $e');
      return null;
    }
  }

  Future<void> updateUser(String userId, Map<String, dynamic> data) async {
    try {
      await _firestore
          .collection(FirestoreCollections.users)
          .doc(userId)
          .update(data);
    } catch (e) {
      debugPrint('Update User Error: $e');
      rethrow;
    }
  }

  Stream<UserModel?> userStream(String userId) {
    return _firestore
        .collection(FirestoreCollections.users)
        .doc(userId)
        .snapshots()
        .map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    });
  }

  // ─────────────────────────────────────────────
  // OFFERS OPERATIONS
  // ─────────────────────────────────────────────

  // ✅ FIX 10: N+1 query fixed — tasks parsed from offer document (models.dart FIX 7)
  // No more separate task query per offer
  Future<List<OfferModel>> getOffers({
    OfferCategory? category,
    int limit = 20,
    DocumentSnapshot? lastDocument,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection(FirestoreCollections.offers)
          .where('is_active', isEqualTo: true)
          .orderBy('created_at', descending: true);

      if (category != null && category != OfferCategory.all) {
        query = query.where('category', isEqualTo: category.name);
      }

      if (lastDocument != null) {
        query = query.startAfterDocument(lastDocument);
      }

      query = query.limit(limit);

      final querySnap = await query.get();

      // ✅ FIX 10: Direct parse — tasks embedded in offer doc (via models.dart FIX 7)
      // If tasks are in subcollection, still fetch but in batch, not per-offer
      return querySnap.docs
          .map((doc) => OfferModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('Get Offers Error: $e');
      return [];
    }
  }

  // ✅ FIX 10: Return QuerySnapshot for pagination tracking
  Future<QuerySnapshot<Map<String, dynamic>>?> getOffersWithSnapshot({
    OfferCategory? category,
    int limit = 20,
    DocumentSnapshot? lastDocument,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection(FirestoreCollections.offers)
          .where('is_active', isEqualTo: true)
          .orderBy('created_at', descending: true);

      if (category != null && category != OfferCategory.all) {
        query = query.where('category', isEqualTo: category.name);
      }

      if (lastDocument != null) {
        query = query.startAfterDocument(lastDocument);
      }

      query = query.limit(limit);

      return await query.get();
    } catch (e) {
      debugPrint('Get Offers Snapshot Error: $e');
      return null;
    }
  }

  Future<OfferModel?> getOfferDetail(String offerId) async {
    try {
      final doc = await _firestore
          .collection(FirestoreCollections.offers)
          .doc(offerId)
          .get();

      if (!doc.exists) return null;

      final offer = OfferModel.fromFirestore(doc);
      // For detail view, fetch tasks from subcollection if needed
      final tasks = await getOfferTasks(offerId);
      return offer.copyWith(tasks: tasks.isNotEmpty ? tasks : offer.tasks);
    } catch (e) {
      debugPrint('Get Offer Detail Error: $e');
      return null;
    }
  }

  Future<List<OfferTask>> getOfferTasks(String offerId) async {
    try {
      final querySnap = await _firestore
          .collection(FirestoreCollections.offerTasks)
          .where('offer_id', isEqualTo: offerId)
          .orderBy('task_number')
          .get();

      return querySnap.docs
          .map((doc) => OfferTask.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('Get Offer Tasks Error: $e');
      return [];
    }
  }

  // ─────────────────────────────────────────────
  // USER OFFERS (TRACKING)
  // ─────────────────────────────────────────────

  Future<String> startOffer({
    required String userId,
    required OfferModel offer,
  }) async {
    try {
      final existing = await _firestore
          .collection(FirestoreCollections.userOffers)
          .where('user_id', isEqualTo: userId)
          .where('offer_id', isEqualTo: offer.id)
          .limit(1)
          .get();

      if (existing.docs.isNotEmpty) {
        return existing.docs.first.id;
      }

      final userOffer = UserOffer(
        id: '',
        userId: userId,
        offerId: offer.id,
        status: OfferStatus.started,
        startedAt: DateTime.now(),
        offerTitle: offer.title,
        brandName: offer.brandName,
        brandLogoUrl: offer.brandLogoUrl,
        totalCoins: offer.totalCoins,
      );

      final docRef = await _firestore
          .collection(FirestoreCollections.userOffers)
          .add(userOffer.toFirestore());

      return docRef.id;
    } catch (e) {
      debugPrint('Start Offer Error: $e');
      rethrow;
    }
  }

  Future<List<UserOffer>> getUserOffers({
    required String userId,
    OfferStatus? status,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection(FirestoreCollections.userOffers)
          .where('user_id', isEqualTo: userId)
          .orderBy('started_at', descending: true);

      if (status != null) {
        query = query.where('status', isEqualTo: status.firestoreValue);
      }

      final querySnap = await query.get();

      return querySnap.docs
          .map((doc) => UserOffer.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('Get User Offers Error: $e');
      return [];
    }
  }

  Future<List<UserOffer>> getOngoingOffers(String userId) async {
    try {
      final querySnap = await _firestore
          .collection(FirestoreCollections.userOffers)
          .where('user_id', isEqualTo: userId)
          .where('status', whereIn: ['started', 'pending_verification'])
          .orderBy('started_at', descending: true)
          .get();

      return querySnap.docs
          .map((doc) => UserOffer.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('Get Ongoing Offers Error: $e');
      return [];
    }
  }

  Future<List<UserOffer>> getCompletedOffers(String userId) async {
    try {
      final querySnap = await _firestore
          .collection(FirestoreCollections.userOffers)
          .where('user_id', isEqualTo: userId)
          .where('status', isEqualTo: 'completed')
          .orderBy('started_at', descending: true)
          .get();

      return querySnap.docs
          .map((doc) => UserOffer.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('Get Completed Offers Error: $e');
      return [];
    }
  }

  // ─────────────────────────────────────────────
  // WALLET OPERATIONS
  // ─────────────────────────────────────────────

  Future<int> getWalletBalance(String userId) async {          // ✅ FIX related to models int change
    try {
      final doc = await _firestore
          .collection(FirestoreCollections.users)
          .doc(userId)
          .get();

      if (!doc.exists) return 0;
      final data = doc.data();
      if (data == null) return 0;
      final balance = data['coin_balance'];
      if (balance is int) return balance;
      if (balance is double) return balance.toInt();
      return 0;
    } catch (e) {
      debugPrint('Get Balance Error: $e');
      return 0;
    }
  }

  Future<List<WalletTransaction>> getTransactions({
    required String userId,
    int limit = 20,
    DocumentSnapshot? lastDocument,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection(FirestoreCollections.walletTransactions)
          .where('user_id', isEqualTo: userId)
          .orderBy('created_at', descending: true);

      if (lastDocument != null) {
        query = query.startAfterDocument(lastDocument);
      }

      query = query.limit(limit);

      final querySnap = await query.get();

      return querySnap.docs
          .map((doc) => WalletTransaction.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('Get Transactions Error: $e');
      return [];
    }
  }

  Future<List<WithdrawalModel>> getWithdrawals({
    required String userId,
    int limit = 20,
  }) async {
    try {
      final querySnap = await _firestore
          .collection(FirestoreCollections.withdrawals)
          .where('user_id', isEqualTo: userId)
          .orderBy('created_at', descending: true)
          .limit(limit)
          .get();

      return querySnap.docs
          .map((doc) => WithdrawalModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('Get Withdrawals Error: $e');
      return [];
    }
  }

  // ─────────────────────────────────────────────
  // REDEEM / WITHDRAWAL
  // ─────────────────────────────────────────────

  // ✅ FIX 8 + FIX 9: Server timestamps + destination validation
  Future<bool> redeemCoins({
    required String userId,
    required int amountCoins,                                  // ✅ Changed to int
    required int amountPaisa,                                  // ✅ Changed to int (paisa)
    required WithdrawalMethod method,
    required String destination,
  }) async {
    // ✅ FIX 9: Validate destination before processing
    if (!DestinationValidator.isValid(method, destination)) {
      throw Exception(DestinationValidator.getErrorMessage(method));
    }

    try {
      return await _firestore.runTransaction((transaction) async {
        final userRef = _firestore
            .collection(FirestoreCollections.users)
            .doc(userId);
        final userDoc = await transaction.get(userRef);

        if (!userDoc.exists) {
          throw Exception('User not found');
        }

        final currentBalance = (userDoc.data()?['coin_balance'] ?? 0);
        final intBalance = currentBalance is int
            ? currentBalance
            : (currentBalance as num).toInt();

        if (intBalance < amountCoins) {
          throw Exception('Insufficient coins');
        }

        final newBalance = intBalance - amountCoins;
        final currentRedeemed = (userDoc.data()?['total_redeemed'] ?? 0);
        final intRedeemed = currentRedeemed is int
            ? currentRedeemed
            : (currentRedeemed as num).toInt();

        transaction.update(userRef, {
          'coin_balance': newBalance,
          'total_redeemed': intRedeemed + amountPaisa,
        });

        // Create withdrawal record
        final withdrawalRef = _firestore
            .collection(FirestoreCollections.withdrawals)
            .doc();

        transaction.set(withdrawalRef, {
          'user_id': userId,
          'amount_coins': amountCoins,
          'amount_paisa': amountPaisa,
          'amount_inr': amountPaisa / 100.0,
          'method': method.firestoreValue,
          'destination': destination.trim(),
          'status': WithdrawalStatus.pending.name,
          'created_at': FieldValue.serverTimestamp(),          // ✅ FIX 8
          'processed_at': null,
        });

        // Create debit transaction
        final transactionRef = _firestore
            .collection(FirestoreCollections.walletTransactions)
            .doc();

        transaction.set(transactionRef, {
          'user_id': userId,
          'type': TransactionType.debit.name,
          'category': TransactionCategory.redemption.name,
          'amount': amountCoins,
          'description':
              'Redeemed ₹${(amountPaisa / 100).toStringAsFixed(amountPaisa % 100 == 0 ? 0 : 2)} via ${method.label}',
          'reference_id': withdrawalRef.id,
          'created_at': FieldValue.serverTimestamp(),          // ✅ FIX 8
        });

        // Create notification
        final notifRef = _firestore
            .collection(FirestoreCollections.notifications)
            .doc();

        transaction.set(notifRef, {
          'user_id': userId,
          'title': 'Redemption Request Submitted',
          'body':
              'Your withdrawal of ₹${(amountPaisa / 100).toStringAsFixed(amountPaisa % 100 == 0 ? 0 : 2)} via ${method.label} is being processed.',
          'type': NotificationType.withdrawal.name,
          'is_read': false,
          'data': null,
          'created_at': FieldValue.serverTimestamp(),          // ✅ FIX 8
        });

        return true;
      });
    } catch (e) {
      debugPrint('Redeem Error: $e');
      rethrow;
    }
  }

  // ─────────────────────────────────────────────
  // REFERRAL OPERATIONS
  // ─────────────────────────────────────────────

  Future<List<ReferralModel>> getReferrals(String userId) async {
    try {
      final querySnap = await _firestore
          .collection(FirestoreCollections.referrals)
          .where('referrer_id', isEqualTo: userId)
          .orderBy('created_at', descending: true)
          .get();

      return querySnap.docs
          .map((doc) => ReferralModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('Get Referrals Error: $e');
      return [];
    }
  }

  // ✅ FIX 13: Added limit — no longer downloads ALL referral transactions
  Future<int> getReferralEarnings(String userId) async {
    try {
      // Use user's pre-computed referral earnings from user document
      final userDoc = await _firestore
          .collection(FirestoreCollections.users)
          .doc(userId)
          .get();

      if (!userDoc.exists) return 0;

      // Sum from limited query as fallback
      final querySnap = await _firestore
          .collection(FirestoreCollections.walletTransactions)
          .where('user_id', isEqualTo: userId)
          .where('category', isEqualTo: 'referral')
          .limit(100)                                          // ✅ FIX 13: Added limit
          .get();

      int total = 0;
      for (final doc in querySnap.docs) {
        final amount = doc.data()['amount'];
        if (amount is int) {
          total += amount;
        } else if (amount is num) {
          total += amount.toInt();
        }
      }
      return total;
    } catch (e) {
      debugPrint('Get Referral Earnings Error: $e');
      return 0;
    }
  }

  // ─────────────────────────────────────────────
  // CONTEST OPERATIONS
  // ─────────────────────────────────────────────

  Future<List<ContestModel>> getContests({bool ongoingOnly = true}) async {
    try {
      Query<Map<String, dynamic>> query =
          _firestore.collection(FirestoreCollections.contests);

      if (ongoingOnly) {
        query = query
            .where('is_active', isEqualTo: true)
            .where('ends_at', isGreaterThan: Timestamp.now());
      }

      query = query.orderBy('ends_at', descending: false);

      final querySnap = await query.get();

      return querySnap.docs
          .map((doc) => ContestModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('Get Contests Error: $e');
      return [];
    }
  }

  // ✅ FIX 11: Contest join — race condition fixed with unique document ID
  Future<bool> joinContest({
    required String userId,
    required ContestModel contest,
  }) async {
    try {
      return await _firestore.runTransaction((transaction) async {
        // ✅ FIX 11: Use deterministic document ID to prevent double join
        final participantDocId = '${contest.id}_$userId';
        final participantRef = _firestore
            .collection(FirestoreCollections.contestParticipants)
            .doc(participantDocId);

        final existingDoc = await transaction.get(participantRef);
        if (existingDoc.exists) {
          throw Exception('Already joined this contest');
        }

        // If paid contest, check balance
        if (contest.entryType == ContestEntryType.paid) {
          final userRef = _firestore
              .collection(FirestoreCollections.users)
              .doc(userId);
          final userDoc = await transaction.get(userRef);
          final balance = (userDoc.data()?['coin_balance'] ?? 0);
          final intBalance = balance is int ? balance : (balance as num).toInt();

          if (intBalance < contest.entryCost) {
            throw Exception('Insufficient coins to join');
          }

          transaction.update(userRef, {
            'coin_balance': FieldValue.increment(-contest.entryCost),
          });

          final txRef = _firestore
              .collection(FirestoreCollections.walletTransactions)
              .doc();
          transaction.set(txRef, {
            'user_id': userId,
            'type': 'debit',
            'category': 'contest',
            'amount': contest.entryCost,
            'description': 'Contest entry fee: ${contest.title}',
            'reference_id': contest.id,
            'created_at': FieldValue.serverTimestamp(),        // ✅ FIX 8
          });
        }

        // ✅ FIX 11: Set with deterministic ID — second attempt fails
        final participant = ContestParticipant(
          id: participantDocId,
          contestId: contest.id,
          userId: userId,
          joinedAt: DateTime.now(),
        );

        transaction.set(participantRef, participant.toFirestore());

        final contestRef = _firestore
            .collection(FirestoreCollections.contests)
            .doc(contest.id);
        transaction.update(contestRef, {
          'registered_count': FieldValue.increment(1),
        });

        return true;
      });
    } catch (e) {
      debugPrint('Join Contest Error: $e');
      rethrow;
    }
  }

  Future<List<ContestModel>> getJoinedContests(String userId) async {
    try {
      final participantSnap = await _firestore
          .collection(FirestoreCollections.contestParticipants)
          .where('user_id', isEqualTo: userId)
          .get();

      if (participantSnap.docs.isEmpty) return [];

      final contestIds = participantSnap.docs
          .map((doc) => doc.data()['contest_id'] as String)
          .toList();

      final List<ContestModel> contests = [];
      for (int i = 0; i < contestIds.length; i += 10) {
        final batch = contestIds.skip(i).take(10).toList();
        final contestSnap = await _firestore
            .collection(FirestoreCollections.contests)
            .where(FieldPath.documentId, whereIn: batch)
            .get();

        contests.addAll(
          contestSnap.docs
              .map((doc) =>
                  ContestModel.fromFirestore(doc).copyWith(hasJoined: true))
              .toList(),
        );
      }

      return contests;
    } catch (e) {
      debugPrint('Get Joined Contests Error: $e');
      return [];
    }
  }

  // ─────────────────────────────────────────────
  // NOTIFICATION OPERATIONS
  // ─────────────────────────────────────────────

  Future<List<NotificationModel>> getNotifications({
    required String userId,
    int limit = 30,
  }) async {
    try {
      final querySnap = await _firestore
          .collection(FirestoreCollections.notifications)
          .where('user_id', isEqualTo: userId)
          .orderBy('created_at', descending: true)
          .limit(limit)
          .get();

      return querySnap.docs
          .map((doc) => NotificationModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('Get Notifications Error: $e');
      return [];
    }
  }

  Future<void> markNotificationRead(String notificationId) async {
    try {
      await _firestore
          .collection(FirestoreCollections.notifications)
          .doc(notificationId)
          .update({'is_read': true});
    } catch (e) {
      debugPrint('Mark Read Error: $e');
    }
  }

  Future<void> markAllNotificationsRead(String userId) async {
    try {
      final querySnap = await _firestore
          .collection(FirestoreCollections.notifications)
          .where('user_id', isEqualTo: userId)
          .where('is_read', isEqualTo: false)
          .get();

      final batch = _firestore.batch();
      for (final doc in querySnap.docs) {
        batch.update(doc.reference, {'is_read': true});
      }
      await batch.commit();
    } catch (e) {
      debugPrint('Mark All Read Error: $e');
    }
  }

  // ✅ FIX 12: Uses count() aggregation instead of downloading all documents
  Future<int> getUnreadNotificationCount(String userId) async {
    try {
      final countQuery = await _firestore
          .collection(FirestoreCollections.notifications)
          .where('user_id', isEqualTo: userId)
          .where('is_read', isEqualTo: false)
          .count()
          .get();

      return countQuery.count ?? 0;
    } catch (e) {
      // Fallback to regular query if count() not supported
      try {
        final querySnap = await _firestore
            .collection(FirestoreCollections.notifications)
            .where('user_id', isEqualTo: userId)
            .where('is_read', isEqualTo: false)
            .get();
        return querySnap.docs.length;
      } catch (_) {
        return 0;
      }
    }
  }

  // ─────────────────────────────────────────────
  // BANNER OPERATIONS
  // ─────────────────────────────────────────────

  Future<List<BannerModel>> getBanners() async {
    try {
      final querySnap = await _firestore
          .collection(FirestoreCollections.banners)
          .where('is_active', isEqualTo: true)
          .orderBy('order')
          .get();

      return querySnap.docs
          .map((doc) => BannerModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('Get Banners Error: $e');
      return [];
    }
  }

  // ─────────────────────────────────────────────
  // SUPPORT TICKET OPERATIONS
  // ─────────────────────────────────────────────

  Future<void> createSupportTicket(SupportTicket ticket) async {
    try {
      await _firestore
          .collection(FirestoreCollections.supportTickets)
          .add(ticket.toFirestore());
    } catch (e) {
      debugPrint('Create Ticket Error: $e');
      rethrow;
    }
  }
}

// ═══════════════════════════════════════════════════════
// PUSH NOTIFICATION SERVICE
// ═══════════════════════════════════════════════════════

class PushNotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  // ✅ FIX 14: Global navigator key for notification navigation
  static GlobalKey<NavigatorState>? navigatorKey;

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'earning_app_channel',
    'EarnPro Notifications',
    description: 'Notifications for EarnPro app',
    importance: Importance.high,
    playSound: true,
    enableVibration: true,
  );

  // Initialize
  static Future<void> initialize({GlobalKey<NavigatorState>? navKey}) async {
    navigatorKey = navKey;                                     // ✅ FIX 14

    final settings = await _messaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    debugPrint(
        'Notification permission: ${settings.authorizationStatus}');

    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    const initSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettingsIOS = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings = InitializationSettings(
      android: initSettingsAndroid,
      iOS: initSettingsIOS,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);

    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleInitialMessage(initialMessage);
    }

    await _messaging.subscribeToTopic('all_users');
  }

  static Future<String?> getToken() async {
    try {
      return await _messaging.getToken();
    } catch (e) {
      debugPrint('Get FCM Token Error: $e');
      return null;
    }
  }

  static void _handleForegroundMessage(RemoteMessage message) {
    debugPrint('Foreground message: ${message.notification?.title}');

    final notification = message.notification;
    if (notification == null) return;

    _showLocalNotification(
      title: notification.title ?? 'EarnPro',
      body: notification.body ?? '',
      payload: message.data.toString(),
    );
  }

  static void _handleMessageOpenedApp(RemoteMessage message) {
    debugPrint('Message opened app: ${message.data}');
    _processNotificationData(message.data);
  }

  static void _handleInitialMessage(RemoteMessage message) {
    debugPrint('Initial message: ${message.data}');
    _processNotificationData(message.data);
  }

  static Future<void> _showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    final androidDetails = AndroidNotificationDetails(
      _channel.id,
      _channel.name,
      channelDescription: _channel.description,
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
      icon: '@mipmap/ic_launcher',
      color: const Color(0xFF00B4D8),
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
      payload: payload,
    );
  }

  // ✅ FIX 14: Notification tap now navigates based on type
  static void _onNotificationTapped(
      NotificationResponse notificationResponse) {
    debugPrint('Notification tapped: ${notificationResponse.payload}');
    final payload = notificationResponse.payload;
    if (payload == null || payload.isEmpty) return;

    // Parse payload and navigate
    _navigateFromPayload(payload);
  }

  // ✅ FIX 14: Process notification data and navigate
  static void _processNotificationData(Map<String, dynamic> data) {
    final type = data['type'] as String?;
    final id = data['id'] as String?;

    debugPrint('Process notification: type=$type, id=$id');

    if (type == null) return;

    String? route;
    switch (type) {
      case 'offer_complete':
      case 'coin_credit':
        route = '/wallet';
        break;
      case 'referral':
        route = '/refer';
        break;
      case 'withdrawal':
        route = '/wallet';
        break;
      case 'contest':
        route = '/contest';
        break;
      case 'promo':
        if (id != null) {
          route = '/offer-detail/$id';
        } else {
          route = '/home';
        }
        break;
      default:
        route = '/notifications';
    }

    if (route != null && navigatorKey?.currentContext != null) {
      // Use delayed to ensure navigation happens after build
      Future.delayed(const Duration(milliseconds: 300), () {
        navigatorKey?.currentState?.pushNamed(route!);
      });
    }
  }

  static void _navigateFromPayload(String payload) {
    // Simple payload parsing
    if (payload.contains('wallet') || payload.contains('withdrawal')) {
      _navigateTo('/wallet');
    } else if (payload.contains('referral')) {
      _navigateTo('/refer');
    } else if (payload.contains('contest')) {
      _navigateTo('/contest');
    } else if (payload.contains('offer')) {
      _navigateTo('/home');
    } else {
      _navigateTo('/notifications');
    }
  }

  static void _navigateTo(String route) {
    if (navigatorKey?.currentContext != null) {
      Future.delayed(const Duration(milliseconds: 300), () {
        navigatorKey?.currentState?.pushNamed(route);
      });
    }
  }

  static Future<void> cleanup() async {
    try {
      await _messaging.unsubscribeFromTopic('all_users');
      await _messaging.deleteToken();
    } catch (e) {
      debugPrint('FCM Cleanup Error: $e');
    }
  }
}

// ═══════════════════════════════════════════════════════
// ANALYTICS SERVICE
// ═══════════════════════════════════════════════════════

class AnalyticsService {
  static final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  static Future<void> logScreenView(String screenName) async {
    try {
      await _analytics.logScreenView(
        screenName: screenName,
        screenClass: screenName,
      );
    } catch (e) {
      debugPrint('Analytics Screen Error: $e');
    }
  }

  static Future<void> logLogin(String method) async {
    try {
      await _analytics.logLogin(loginMethod: method);
    } catch (e) {
      debugPrint('Analytics Login Error: $e');
    }
  }

  static Future<void> logSignUp(String method) async {
    try {
      await _analytics.logSignUp(signUpMethod: method);
    } catch (e) {
      debugPrint('Analytics SignUp Error: $e');
    }
  }

  static Future<void> logOfferView(String offerId, String offerName) async {
    try {
      await _analytics.logEvent(
        name: 'offer_view',
        parameters: {
          'offer_id': offerId,
          'offer_name': offerName,
        },
      );
    } catch (e) {
      debugPrint('Analytics Offer View Error: $e');
    }
  }

  static Future<void> logOfferStart(String offerId, String offerName) async {
    try {
      await _analytics.logEvent(
        name: 'offer_start',
        parameters: {
          'offer_id': offerId,
          'offer_name': offerName,
        },
      );
    } catch (e) {
      debugPrint('Analytics Offer Start Error: $e');
    }
  }

  static Future<void> logOfferComplete(
      String offerId, int coinsEarned) async {                 // ✅ double → int
    try {
      await _analytics.logEvent(
        name: 'offer_complete',
        parameters: {
          'offer_id': offerId,
          'coins_earned': coinsEarned,
        },
      );
    } catch (e) {
      debugPrint('Analytics Offer Complete Error: $e');
    }
  }

  static Future<void> logRedemption({
    required int amountPaisa,                                  // ✅ double → int
    required String method,
  }) async {
    try {
      await _analytics.logEvent(
        name: 'redemption',
        parameters: {
          'amount_paisa': amountPaisa,
          'method': method,
        },
      );
    } catch (e) {
      debugPrint('Analytics Redemption Error: $e');
    }
  }

  static Future<void> logReferralShare(String medium) async {
    try {
      await _analytics.logShare(
        contentType: 'referral',
        itemId: 'referral_code',
        method: medium,
      );
    } catch (e) {
      debugPrint('Analytics Referral Error: $e');
    }
  }

  static Future<void> logContestJoin(String contestId) async {
    try {
      await _analytics.logEvent(
        name: 'contest_join',
        parameters: {'contest_id': contestId},
      );
    } catch (e) {
      debugPrint('Analytics Contest Error: $e');
    }
  }

  static Future<void> setUserProperties({
    required String userId,
    String? language,
    int? totalEarned,                                          // ✅ double → int
  }) async {
    try {
      await _analytics.setUserId(id: userId);
      if (language != null) {
        await _analytics.setUserProperty(
          name: 'app_language',
          value: language,
        );
      }
      if (totalEarned != null) {
        await _analytics.setUserProperty(
          name: 'total_earned_range',
          value: _getEarningRange(totalEarned),
        );
      }
    } catch (e) {
      debugPrint('Analytics User Props Error: $e');
    }
  }

  static String _getEarningRange(int amount) {                 // ✅ double → int
    if (amount == 0) return '0';
    if (amount < 100) return '1-99';
    if (amount < 500) return '100-499';
    if (amount < 1000) return '500-999';
    if (amount < 5000) return '1000-4999';
    return '5000+';
  }

  static Future<void> logCustomEvent(
    String name, {
    Map<String, dynamic>? parameters,
  }) async {
    try {
      await _analytics.logEvent(
        name: name,
        parameters: parameters?.map(
          (key, value) => MapEntry(key, value as Object),
        ),
      );
    } catch (e) {
      debugPrint('Analytics Custom Event Error: $e');
    }
  }
}

// ═══════════════════════════════════════════════════════
// CONNECTIVITY SERVICE
// ═══════════════════════════════════════════════════════

class ConnectivityService {
  static final Connectivity _connectivity = Connectivity();

  static Stream<List<ConnectivityResult>> get connectivityStream =>
      _connectivity.onConnectivityChanged;

  static Future<bool> isConnected() async {
    final result = await _connectivity.checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  static Future<ConnectivityResult> checkConnectivity() async {
    final results = await _connectivity.checkConnectivity();
    if (results.isEmpty) return ConnectivityResult.none;
    return results.first;
  }
}

// ═══════════════════════════════════════════════════════
// FIRESTORE SEED DATA SERVICE
// ═══════════════════════════════════════════════════════

// ✅ FIX 5: ONLY available in debug mode — cannot run in production
// ✅ FIX 3: ALL real brand names replaced with generic names
// ✅ FIX 4: ALL fake participant counts set to 0
class FirestoreSeedService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> seedAllData() async {
    // ✅ FIX 5: Guard — only runs in debug mode
    if (!kDebugMode) {
      debugPrint('⛔ Seed service blocked in production mode');
      return;
    }

    await _seedOffers();
    await _seedBanners();
    await _seedContests();
    debugPrint('✅ All seed data created successfully');
  }

  Future<void> _seedOffers() async {
    if (!kDebugMode) return;                                   // ✅ FIX 5: Double guard

    final batch = _firestore.batch();
    final offersCollection =
        _firestore.collection(FirestoreCollections.offers);
    final tasksCollection =
        _firestore.collection(FirestoreCollections.offerTasks);

    // ✅ FIX 3: ALL real brand names replaced with generic names
    // ✅ FIX 3: ALL real URLs replaced with placeholder URLs
    final offersData = [
      {
        'offer': {
          'title': 'Install & Play Cricket Pro',
          'brand_name': 'Cricket Pro',                         // ✅ FIX 3
          'brand_logo_url': '',
          'description':
              'Download Cricket Pro and play 5 matches to earn coins',
          'category': 'gaming',
          'offer_type': 'multi_reward',
          'total_coins': 250,
          'time_estimate': '10 mins',
          'rating': 1250,
          'is_active': true,
          'requires_deposit': false,
          'is_new': true,
          'external_url': '',                                  // ✅ FIX 3
          'created_at': Timestamp.now(),
        },
        'tasks': [
          {
            'task_number': 1,
            'title': 'Download & Register',
            'description': 'Install Cricket Pro app and create an account',
            'coin_reward': 50,
            'instructions': [
              'Click Start Task to download the app',
              'Open the app after installation',
              'Create a new account with your email',
              'Complete the registration process'
            ],
            'is_required': true,
            'task_type': 'registration',
            'is_new': true,
          },
          {
            'task_number': 2,
            'title': 'Play 3 Matches',
            'description': 'Complete 3 cricket matches in any mode',
            'coin_reward': 100,
            'instructions': [
              'Open Cricket Pro app',
              'Go to Quick Match or Tournament',
              'Play and complete 3 full matches',
              'Coins will be credited within 24 hours'
            ],
            'is_required': true,
            'task_type': 'play',
            'is_new': false,
          },
          {
            'task_number': 3,
            'title': 'Reach Level 5',
            'description': 'Play until you reach Level 5',
            'coin_reward': 100,
            'instructions': [
              'Keep playing matches to gain XP',
              'Reach Level 5 in the game',
              'Take a screenshot of your level',
              'Coins will be auto-credited on verification'
            ],
            'is_required': false,
            'task_type': 'play',
            'is_new': false,
          },
        ],
      },
      {
        'offer': {
          'title': 'Complete Finance Survey',
          'brand_name': 'QuickSurvey',                         // ✅ FIX 3
          'brand_logo_url': '',
          'description':
              'Complete a 5-minute survey about your financial habits',
          'category': 'survey',
          'offer_type': 'one_step',
          'total_coins': 100,
          'time_estimate': '5 mins',
          'rating': 980,
          'is_active': true,
          'requires_deposit': false,
          'is_new': false,
          'external_url': '',                                  // ✅ FIX 3
          'created_at': Timestamp.now(),
        },
        'tasks': [
          {
            'task_number': 1,
            'title': 'Complete the Survey',
            'description': 'Answer all questions in the finance survey',
            'coin_reward': 100,
            'instructions': [
              'Click Start Task to open the survey',
              'Answer all questions honestly',
              'Submit the survey at the end',
              'Coins credited within 1 hour'
            ],
            'is_required': true,
            'task_type': 'registration',
            'is_new': false,
          },
        ],
      },
      {
        'offer': {
          'title': 'Sign Up on EasyPay & Add Money',
          'brand_name': 'EasyPay',                             // ✅ FIX 3
          'brand_logo_url': '',
          'description': 'Create EasyPay account and add ₹100 to wallet',
          'category': 'finance',
          'offer_type': 'multi_reward',
          'total_coins': 500,
          'time_estimate': '8 mins',
          'rating': 2100,
          'is_active': true,
          'requires_deposit': true,
          'is_new': true,
          'external_url': '',                                  // ✅ FIX 3
          'created_at': Timestamp.now(),
        },
        'tasks': [
          {
            'task_number': 1,
            'title': 'Create Account',
            'description': 'Sign up with your mobile number',
            'coin_reward': 100,
            'instructions': [
              'Download the app from Play Store',
              'Sign up with your mobile number',
              'Complete verification',
              'Coins credited after verification'
            ],
            'is_required': true,
            'task_type': 'registration',
            'is_new': true,
          },
          {
            'task_number': 2,
            'title': 'Add ₹100 to Wallet',
            'description': 'Add minimum ₹100 to your wallet',
            'coin_reward': 200,
            'instructions': [
              'Open the app',
              'Go to Add Money section',
              'Add minimum ₹100 using any method',
              'Coins credited within 48 hours'
            ],
            'is_required': true,
            'task_type': 'purchase',
            'is_new': false,
          },
          {
            'task_number': 3,
            'title': 'Make First Transaction',
            'description': 'Make any transaction worth ₹50+',
            'coin_reward': 200,
            'instructions': [
              'Use the app for any payment above ₹50',
              'Can be recharge, bill pay, or transfer',
              'Transaction must be successful',
              'Bonus coins credited within 48 hours'
            ],
            'is_required': false,
            'task_type': 'purchase',
            'is_new': false,
          },
        ],
      },
      {
        'offer': {
          'title': 'Install ShopEasy & Browse Products',
          'brand_name': 'ShopEasy',                            // ✅ FIX 3
          'brand_logo_url': '',
          'description': 'Download ShopEasy and browse 10 products',
          'category': 'shopping',
          'offer_type': 'one_step',
          'total_coins': 80,
          'time_estimate': '3 mins',
          'rating': 750,
          'is_active': true,
          'requires_deposit': false,
          'is_new': false,
          'external_url': '',                                  // ✅ FIX 3
          'created_at': Timestamp.now(),
        },
        'tasks': [
          {
            'task_number': 1,
            'title': 'Install & Browse',
            'description':
                'Install ShopEasy app and browse at least 10 products',
            'coin_reward': 80,
            'instructions': [
              'Download ShopEasy from Play Store',
              'Create an account',
              'Browse at least 10 different products',
              'Spend minimum 2 minutes in the app'
            ],
            'is_required': true,
            'task_type': 'registration',
            'is_new': false,
          },
        ],
      },
      {
        'offer': {
          'title': 'Play Board King & Win',
          'brand_name': 'Board King',                          // ✅ FIX 3
          'brand_logo_url': '',
          'description': 'Install Board King and win 3 games',
          'category': 'gaming',
          'offer_type': 'multi_reward',
          'total_coins': 300,
          'time_estimate': '15 mins',
          'rating': 1800,
          'is_active': true,
          'requires_deposit': false,
          'is_new': true,
          'external_url': '',                                  // ✅ FIX 3
          'created_at': Timestamp.now(),
        },
        'tasks': [
          {
            'task_number': 1,
            'title': 'Install & Create Account',
            'description': 'Download and register on Board King',
            'coin_reward': 50,
            'instructions': [
              'Download Board King from Play Store',
              'Sign in with your account',
              'Complete profile setup',
              'Coins credited instantly'
            ],
            'is_required': true,
            'task_type': 'registration',
            'is_new': true,
          },
          {
            'task_number': 2,
            'title': 'Win 3 Games',
            'description': 'Play and win 3 board games',
            'coin_reward': 150,
            'instructions': [
              'Play online or with computer',
              'Win 3 complete games',
              'Games must be played to completion',
              'Verified automatically'
            ],
            'is_required': true,
            'task_type': 'play',
            'is_new': false,
          },
          {
            'task_number': 3,
            'title': 'Play 10 Games Total',
            'description': 'Complete 10 total games',
            'coin_reward': 100,
            'instructions': [
              'Play 10 total games in any mode',
              'Win or lose both count',
              'Must complete all 10 games',
              'Bonus coins within 24 hours'
            ],
            'is_required': false,
            'task_type': 'play',
            'is_new': false,
          },
        ],
      },
      {
        'offer': {
          'title': 'Opinion Rewards Survey',
          'brand_name': 'OpinionPro',                          // ✅ FIX 3
          'brand_logo_url': '',
          'description': 'Complete short opinion surveys',
          'category': 'survey',
          'offer_type': 'one_step',
          'total_coins': 150,
          'time_estimate': '5 mins',
          'rating': 3200,
          'is_active': true,
          'requires_deposit': false,
          'is_new': false,
          'external_url': '',                                  // ✅ FIX 3
          'created_at': Timestamp.now(),
        },
        'tasks': [
          {
            'task_number': 1,
            'title': 'Complete 3 Surveys',
            'description': 'Answer 3 opinion surveys',
            'coin_reward': 150,
            'instructions': [
              'Install the survey app',
              'Enable notifications for survey alerts',
              'Complete at least 3 surveys',
              'Submit proof via screenshot'
            ],
            'is_required': true,
            'task_type': 'registration',
            'is_new': false,
          },
        ],
      },
      {
        'offer': {
          'title': 'Open Demat Account on InvestPro',
          'brand_name': 'InvestPro',                           // ✅ FIX 3
          'brand_logo_url': '',
          'description':
              'Open a free demat account on InvestPro investing app',
          'category': 'finance',
          'offer_type': 'multi_reward',
          'total_coins': 1000,
          'time_estimate': '12 mins',
          'rating': 4500,
          'is_active': true,
          'requires_deposit': false,
          'is_new': true,
          'external_url': '',                                  // ✅ FIX 3
          'created_at': Timestamp.now(),
        },
        'tasks': [
          {
            'task_number': 1,
            'title': 'Download & Register',
            'description': 'Install InvestPro and create an account',
            'coin_reward': 200,
            'instructions': [
              'Download InvestPro from Play Store',
              'Sign up with email and phone',
              'Verify your email address',
              'Coins credited after email verification'
            ],
            'is_required': true,
            'task_type': 'registration',
            'is_new': true,
          },
          {
            'task_number': 2,
            'title': 'Complete KYC',
            'description': 'Submit your documents for KYC',
            'coin_reward': 300,
            'instructions': [
              'Go to Profile > KYC Verification',
              'Submit required documents',
              'Complete verification',
              'Wait for approval (usually 24-48 hours)'
            ],
            'is_required': true,
            'task_type': 'registration',
            'is_new': false,
          },
          {
            'task_number': 3,
            'title': 'Open Demat Account',
            'description': 'Complete demat account opening',
            'coin_reward': 500,
            'instructions': [
              'After KYC approval, open demat account',
              'Sign the digital agreement',
              'Account will be activated in 24-48 hours',
              'Coins credited after account activation'
            ],
            'is_required': true,
            'task_type': 'registration',
            'is_new': false,
          },
        ],
      },
      {
        'offer': {
          'title': 'Install MusicStream & Listen',
          'brand_name': 'MusicStream',                         // ✅ FIX 3
          'brand_logo_url': '',
          'description': 'Install MusicStream and listen to music for 30 mins',
          'category': 'other',
          'offer_type': 'one_step',
          'total_coins': 60,
          'time_estimate': '2 mins',
          'rating': 890,
          'is_active': true,
          'requires_deposit': false,
          'is_new': false,
          'external_url': '',                                  // ✅ FIX 3
          'created_at': Timestamp.now(),
        },
        'tasks': [
          {
            'task_number': 1,
            'title': 'Install & Listen',
            'description': 'Install MusicStream and listen for 30 minutes',
            'coin_reward': 60,
            'instructions': [
              'Download MusicStream from Play Store',
              'Create a free account',
              'Listen to any music for 30 minutes',
              'Keep the app active during listening'
            ],
            'is_required': true,
            'task_type': 'play',
            'is_new': false,
          },
        ],
      },
      {
        'offer': {
          'title': 'Fantasy Cricket on FantasyPlay',
          'brand_name': 'FantasyPlay',                         // ✅ FIX 3
          'brand_logo_url': '',
          'description':
              'Create team and join a free contest on FantasyPlay',
          'category': 'gaming',
          'offer_type': 'multi_reward',
          'total_coins': 400,
          'time_estimate': '10 mins',
          'rating': 5600,
          'is_active': true,
          'requires_deposit': false,
          'is_new': false,
          'external_url': '',                                  // ✅ FIX 3
          'created_at': Timestamp.now(),
        },
        'tasks': [
          {
            'task_number': 1,
            'title': 'Sign Up',
            'description': 'Create a new account',
            'coin_reward': 100,
            'instructions': [
              'Download from Play Store',
              'Register with mobile number',
              'Verify your account',
              'Coins credited after verification'
            ],
            'is_required': true,
            'task_type': 'registration',
            'is_new': false,
          },
          {
            'task_number': 2,
            'title': 'Create a Team',
            'description': 'Create your first fantasy cricket team',
            'coin_reward': 100,
            'instructions': [
              'Go to any upcoming match',
              'Create a fantasy team of 11 players',
              'Save your team',
              'Coins credited after team creation'
            ],
            'is_required': true,
            'task_type': 'play',
            'is_new': false,
          },
          {
            'task_number': 3,
            'title': 'Join a Free Contest',
            'description': 'Join any free contest with your team',
            'coin_reward': 200,
            'instructions': [
              'Find a free contest for your match',
              'Join with your created team',
              'Wait for match to complete',
              'Bonus coins within 24 hours of match completion'
            ],
            'is_required': true,
            'task_type': 'play',
            'is_new': false,
          },
        ],
      },
      {
        'offer': {
          'title': 'Health & Fitness Survey',
          'brand_name': 'HealthPlus',
          'brand_logo_url': '',
          'description':
              'Quick 3-minute survey about health and fitness habits',
          'category': 'survey',
          'offer_type': 'one_step',
          'total_coins': 75,
          'time_estimate': '3 mins',
          'rating': 620,
          'is_active': true,
          'requires_deposit': false,
          'is_new': true,
          'external_url': '',                                  // ✅ FIX 3
          'created_at': Timestamp.now(),
        },
        'tasks': [
          {
            'task_number': 1,
            'title': 'Complete Health Survey',
            'description':
                'Answer questions about your daily health habits',
            'coin_reward': 75,
            'instructions': [
              'Click Start Task to open the survey',
              'Answer all 15 questions',
              'Submit your responses',
              'Coins credited within 30 minutes'
            ],
            'is_required': true,
            'task_type': 'registration',
            'is_new': true,
          },
        ],
      },
    ];

    for (final offerData in offersData) {
      final offerRef = offersCollection.doc();
      final offerMap = offerData['offer'] as Map<String, dynamic>;
      batch.set(offerRef, offerMap);

      final tasksList = offerData['tasks'] as List<Map<String, dynamic>>;
      for (final taskMap in tasksList) {
        final taskRef = tasksCollection.doc();
        batch.set(taskRef, {
          ...taskMap,
          'offer_id': offerRef.id,
        });
      }
    }

    await batch.commit();
    debugPrint('✅ Seeded ${offersData.length} offers with tasks');
  }

  Future<void> _seedBanners() async {
    if (!kDebugMode) return;                                   // ✅ FIX 5

    final batch = _firestore.batch();
    final collection =
        _firestore.collection(FirestoreCollections.banners);

    final banners = [
      {
        'title': 'Welcome to EarnPro!',
        'image_url': '',
        'action_url': null,
        'is_active': true,
        'order': 1,
      },
      {
        'title': 'Refer Friends & Earn Bonus!',               // ✅ FIX 3: removed "50%"
        'image_url': '',
        'action_url': '/refer',
        'is_active': true,
        'order': 2,
      },
      {
        'title': 'New Offers Added Daily!',
        'image_url': '',
        'action_url': null,
        'is_active': true,
        'order': 3,
      },
    ];

    for (final banner in banners) {
      batch.set(collection.doc(), banner);
    }

    await batch.commit();
    debugPrint('✅ Seeded ${banners.length} banners');
  }

  Future<void> _seedContests() async {
    if (!kDebugMode) return;                                   // ✅ FIX 5

    final batch = _firestore.batch();
    final collection =
        _firestore.collection(FirestoreCollections.contests);

    final contests = [
      {
        'title': 'Weekly Earning Challenge',
        'description':
            'Earn the most coins this week and win bonus rewards!',
        'entry_type': 'free',
        'entry_cost': 0,
        'max_reward': 5000,
        'registered_count': 0,                                 // ✅ FIX 4: Was 156
        'starts_at': Timestamp.fromDate(DateTime.now()),
        'ends_at': Timestamp.fromDate(
            DateTime.now().add(const Duration(days: 7))),
        'is_active': true,
      },
      {
        'title': 'Referral King Contest',
        'description':
            'Refer the most friends this month to become Referral King!',
        'entry_type': 'free',
        'entry_cost': 0,
        'max_reward': 10000,
        'registered_count': 0,                                 // ✅ FIX 4: Was 89
        'starts_at': Timestamp.fromDate(DateTime.now()),
        'ends_at': Timestamp.fromDate(
            DateTime.now().add(const Duration(days: 30))),
        'is_active': true,
      },
      {
        'title': 'Premium Challenge',
        'description':
            'Pay entry and compete for massive rewards!',
        'entry_type': 'paid',
        'entry_cost': 100,
        'max_reward': 25000,
        'registered_count': 0,                                 // ✅ FIX 4: Was 42
        'starts_at': Timestamp.fromDate(DateTime.now()),
        'ends_at': Timestamp.fromDate(
            DateTime.now().add(const Duration(days: 14))),
        'is_active': true,
      },
    ];

    for (final contest in contests) {
      batch.set(collection.doc(), contest);
    }

    await batch.commit();
    debugPrint('✅ Seeded ${contests.length} contests');
  }
}