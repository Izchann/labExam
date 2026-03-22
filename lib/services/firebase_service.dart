import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Auth
  static FirebaseAuth get auth => _auth;
  static User? get currentUser => _auth.currentUser;
  static bool get isAuthenticated => _auth.currentUser != null;

  // Firestore
  static FirebaseFirestore get firestore => _firestore;

  // Register user
  static Future<UserCredential> registerUser(
    String email,
    String password,
  ) async {
    return await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  // Login user
  static Future<UserCredential> loginUser(
    String email,
    String password,
  ) async {
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  // Logout user
  static Future<void> logoutUser() async {
    await _auth.signOut();
  }

  // Save user profile
  static Future<void> saveUserProfile(String uid, Map<String, dynamic> data) async {
    await _firestore.collection('users').doc(uid).set(
          data,
          SetOptions(merge: true),
        );
  }

  // Get user profile
  static Future<DocumentSnapshot> getUserProfile(String uid) async {
    return await _firestore.collection('users').doc(uid).get();
  }

  // Update user profile
  static Future<void> updateUserProfile(String uid, Map<String, dynamic> data) async {
    await _firestore.collection('users').doc(uid).update(data);
  }

  // ====== PROFILE PICTURE METHODS ======
  
  /// Update user's profile picture URL
  static Future<void> updateProfilePicture(String uid, String imageUrl) async {
    await updateUserProfile(uid, {
      'profilePictureUrl': imageUrl,
      'profilePictureUpdatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Get user's profile picture URL
  static Future<String?> getProfilePictureUrl(String uid) async {
    try {
      final doc = await getUserProfile(uid);
      return doc.get('profilePictureUrl') as String?;
    } catch (e) {
      return null;
    }
  }

  // ====== GALLERY METHODS ======

  /// Add media item to user's gallery
  static Future<String> addMediaToGallery({
    required String uid,
    required String mediaUrl,
    required String mediaType, // 'image' or 'video'
    String? caption,
  }) async {
    final docRef = await _firestore
        .collection('users')
        .doc(uid)
        .collection('gallery')
        .add({
          'mediaUrl': mediaUrl,
          'mediaType': mediaType,
          'caption': caption ?? '',
          'uploadedAt': FieldValue.serverTimestamp(),
        });
    return docRef.id;
  }

  /// Get all media items from user's gallery (paginated)
  static Stream<QuerySnapshot> getGalleryStream(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .collection('gallery')
        .orderBy('uploadedAt', descending: true)
        .snapshots();
  }

  /// Get paginated gallery items
  static Future<List<Map<String, dynamic>>> getGalleryItems(
    String uid, {
    int limit = 20,
    DocumentSnapshot? startAfter,
  }) async {
    Query query = _firestore
        .collection('users')
        .doc(uid)
        .collection('gallery')
        .orderBy('uploadedAt', descending: true)
        .limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final querySnapshot = await query.get();
    return querySnapshot.docs
        .map((doc) => {
          'id': doc.id,
          ...doc.data() as Map<String, dynamic>,
        })
        .toList();
  }

  /// Update media caption
  static Future<void> updateMediaCaption(
    String uid,
    String mediaId,
    String caption,
  ) async {
    await _firestore
        .collection('users')
        .doc(uid)
        .collection('gallery')
        .doc(mediaId)
        .update({'caption': caption});
  }

  /// Delete media item from gallery
  static Future<void> deleteMediaFromGallery(String uid, String mediaId) async {
    await _firestore
        .collection('users')
        .doc(uid)
        .collection('gallery')
        .doc(mediaId)
        .delete();
  }

  /// Get total count of media items in gallery
  static Future<int> getGalleryCount(String uid) async {
    final snapshot = await _firestore
        .collection('users')
        .doc(uid)
        .collection('gallery')
        .count()
        .get();
    return snapshot.count ?? 0;
  }
}
