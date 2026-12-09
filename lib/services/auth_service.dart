import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Web phone auth uses RecaptchaVerifier
  Future<ConfirmationResult> sendOtpWeb(String phoneNumber) async {
    return await _auth.signInWithPhoneNumber(phoneNumber);
  }

  Future<UserCredential?> confirmOtp(ConfirmationResult result, String otp) async {
    return await result.confirm(otp);
  }

  Stream<UserModel?> getUserProfileStream(String uid) {
    return _db.collection('users').doc(uid).snapshots().map(
          (s) => s.exists ? UserModel.fromFirestore(s) : null,
        );
  }

  Future<UserModel?> getUserProfile(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromFirestore(doc);
  }

  Future<void> createUserProfile({
    required String uid,
    required String name,
    required String phone,
    String? email,
  }) async {
    final referralCode = _generateReferralCode(name);
    await _db.collection('users').doc(uid).set({
      'name': name,
      'phone': phone,
      'email': email,
      'photoUrl': null,
      'walletBalance': 0.0,
      'loyaltyPoints': 0,
      'createdAt': FieldValue.serverTimestamp(),
      'isActive': true,
      'referralCode': referralCode,
      'totalOrders': 0,
      'defaultAddressId': null,
    });
  }

  Future<void> updateUserProfile({
    required String uid,
    String? name,
    String? email,
  }) async {
    final updates = <String, dynamic>{};
    if (name != null) updates['name'] = name;
    if (email != null) updates['email'] = email;
    if (updates.isNotEmpty) await _db.collection('users').doc(uid).update(updates);
  }

  // ── Google Auth (Web — uses signInWithPopup) ────────────────────────────────────
  Future<UserCredential?> signInWithGoogle() async {
    final provider = GoogleAuthProvider()
      ..addScope('email')
      ..addScope('profile');
    final userCredential = await _auth.signInWithPopup(provider);
    final user = userCredential.user!;
    final doc = await _db.collection('users').doc(user.uid).get();
    if (!doc.exists) {
      await createUserProfile(
        uid: user.uid,
        name: user.displayName ?? 'User',
        phone: user.phoneNumber ?? '',
        email: user.email,
      );
    }
    await _db.collection('users').doc(user.uid).update({
      if (user.photoURL != null) 'photoUrl': user.photoURL,
      if (user.email != null) 'email': user.email,
    });
    return userCredential;
  }

  Future<void> signOut() async => await _auth.signOut();

  String _generateReferralCode(String name) {
    final prefix = name.length >= 3
        ? name.substring(0, 3).toUpperCase()
        : name.toUpperCase();
    final suffix = const Uuid().v4().substring(0, 5).toUpperCase();
    return '$prefix$suffix';
  }

  Future<void> addAddress(String uid, AddressModel address) async {
    final addressId = const Uuid().v4();
    final newAddress = AddressModel(
      id: addressId,
      label: address.label,
      fullAddress: address.fullAddress,
      landmark: address.landmark,
      city: address.city,
      state: address.state,
      pincode: address.pincode,
      name: address.name,
      contact: address.contact,
      latitude: 0,
      longitude: 0,
      isDefault: address.isDefault,
    );
    await _db.collection('users').doc(uid).update({
      'addresses': FieldValue.arrayUnion([newAddress.toMap()]),
      if (address.isDefault) 'defaultAddressId': addressId,
    });
  }

  Future<void> deleteAddress(String uid, String addressId) async {
    final doc = await _db.collection('users').doc(uid).get();
    final data = doc.data() as Map<String, dynamic>;
    final addresses = (data['addresses'] as List<dynamic>? ?? [])
        .map((a) => AddressModel.fromMap(a))
        .where((a) => a.id != addressId)
        .map((a) => a.toMap())
        .toList();
    await _db.collection('users').doc(uid).update({'addresses': addresses});
  }

  Future<void> setDefaultAddress(String uid, String addressId) async {
    await _db.collection('users').doc(uid).update({'defaultAddressId': addressId});
  }
}
