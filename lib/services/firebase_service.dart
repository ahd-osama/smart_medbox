import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import '../models/dose_log.dart';
import '../models/medicine_slot.dart';
import 'dart:convert';

class FirebaseService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;
  String? get uid => _auth.currentUser?.uid; 

  // -------------------- AUTHENTICATION --------------------

  Future<UserCredential> signIn(String email, String password) async {
    return await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );
  }

  Future<UserCredential> signUp(String email, String password) async {
    return await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  // -------------------- CLOUD FIRESTORE --------------------

  DocumentReference<Map<String, dynamic>>? get _userDoc {
    final id = uid;
    if (id == null) return null;
    return _db.collection('users').doc(id);
  }

  /// Check if user already completed first-time setup
  Future<bool> isSetupCompleted() async {
    final docRef = _userDoc;
    if (docRef == null) return false;
    final snap = await docRef.get();
    if (!snap.exists) return false;
    return (snap.data()?['setupCompleted'] as bool?) ?? false;
  }

  /// Save full box setup or profile updates to Firestore
  Future<void> saveBoxState({
    required String userName,
    required bool setupCompleted,
    required List<MedicineSlot> slots,
    required String familyName,
    required String familyContact,
    String? profileImageUrl,
  }) async {
    final docRef = _userDoc;
    if (docRef == null) return;

    await docRef.set({
      'userName': userName,
      'setupCompleted': setupCompleted,
      'familyName': familyName,
      'familyContact': familyContact,
      if (profileImageUrl != null) 'profileImageUrl': profileImageUrl,
      'slots': slots.map((s) => s.toJson()).toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Load user's box data from Firestore
  Future<Map<String, dynamic>?> loadUserData() async {
    final docRef = _userDoc;
    if (docRef == null) return null;
    final snap = await docRef.get();
    return snap.data();
  }


  /// Save a dose or refill event to Firestore subcollection
  Future<void> addDoseLog(DoseLog log) async {
    final docRef = _userDoc;
    if (docRef == null) return;
    await docRef.collection('dose_logs').doc(log.id).set(log.toJson());
  }

  /// Load recent dose logs from Firestore
  Future<List<DoseLog>> loadDoseLogs() async {
    final docRef = _userDoc;
    if (docRef == null) return [];
    final query = await docRef
        .collection('dose_logs')
        .orderBy('timestamp', descending: true)
        .limit(30)
        .get();
    return query.docs.map((d) => DoseLog.fromJson(d.data())).toList();
  }

  // -------------------- FIREBASE STORAGE --------------------

  /// Upload user avatar photo directly to Cloud Firestore as a compressed Base64 string
  Future<String> uploadProfilePhoto(XFile imageFile) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Not signed in');

    try {
      print('START: Converting image to Base64...');
      final bytes = await imageFile.readAsBytes();
      
      // Convert to Base64 data string
      final base64String = 'data:image/jpeg;base64,${base64Encode(bytes)}';

      print('SUCCESS: Saving Base64 string to Firestore...');
      await _db.collection('users').doc(user.uid).set({
        'profileImageUrl': base64String,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      print('SUCCESS: Saved to Firestore!');
      return base64String;
    } catch (e) {
      print('ERROR in uploadProfilePhoto: $e');
      rethrow;
    }
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> userDocumentStream() {
    final docRef = _userDoc;
    if (docRef == null) {
      return const Stream.empty();
    }
    return docRef.snapshots();
  }
}
