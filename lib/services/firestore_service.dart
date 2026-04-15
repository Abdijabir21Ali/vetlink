import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _uid => _auth.currentUser!.uid;

  // Get current user data
  Future<Map<String, dynamic>?> getUserData() async {
    try {
      final doc = await _db.collection('users').doc(_uid).get();
      return doc.data();
    } catch (e) {
      return null;
    }
  }

  // ─── LIVESTOCK ───────────────────────────────────────────

  Future<Map<String, dynamic>> addLivestock({
    required String animalType,
    required String breed,
    required String quantity,
    required String price,
    required String location,
    required String age,
    required String description,
    String? imagePath,
  }) async {
    try {
      final userDoc = await _db.collection('users').doc(_uid).get();
      final ownerPhone = userDoc.data()!['phone'];
      final ownerName = userDoc.data()!['fullName'];

      await _db.collection('livestock').add({
        'ownerId': _uid,
        'ownerName': ownerName,
        'ownerPhone': ownerPhone,
        'animalType': animalType,
        'breed': breed,
        'quantity': quantity,
        'price': price,
        'location': location,
        'age': age,
        'description': description,
        'imagePath': imagePath ?? '',
        'healthVerified': false,
        'healthStatus': 'Not Checked',
        'createdAt': FieldValue.serverTimestamp(),
        'isListed': true,
      });
      return {'success': true};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Stream<QuerySnapshot> getMyLivestock() {
    return _db
        .collection('livestock')
        .where('ownerId', isEqualTo: _uid)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot> getAllLivestock() {
    return _db
        .collection('livestock')
        .where('isListed', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<void> deleteLivestock(String docId) async {
    await _db.collection('livestock').doc(docId).delete();
  }

  // ─── SAVED LISTINGS ──────────────────────────────────────

  Future<void> saveListing(String listingId) async {
    await _db
        .collection('users')
        .doc(_uid)
        .collection('saved')
        .doc(listingId)
        .set({'savedAt': FieldValue.serverTimestamp()});
  }

  Future<void> unsaveListing(String listingId) async {
    await _db
        .collection('users')
        .doc(_uid)
        .collection('saved')
        .doc(listingId)
        .delete();
  }

  Stream<QuerySnapshot> getSavedListings() {
    return _db
        .collection('users')
        .doc(_uid)
        .collection('saved')
        .orderBy('savedAt', descending: true)
        .snapshots();
  }

  Future<bool> isListingSaved(String listingId) async {
    final doc = await _db
        .collection('users')
        .doc(_uid)
        .collection('saved')
        .doc(listingId)
        .get();
    return doc.exists;
  }

  // ─── HEALTH RECORDS ──────────────────────────────────────

  Future<Map<String, dynamic>> addHealthRecord({
    required String livestockId,
    required String animalName,
    required String ownerId,
    required String ownerName,
    required String diagnosis,
    required String treatment,
    required String healthStatus,
    required String nextVisit,
  }) async {
    try {
      final vetDoc = await _db.collection('users').doc(_uid).get();
      final vetName = vetDoc.data()!['fullName'];

      // Add health record
      await _db.collection('healthRecords').add({
        'livestockId': livestockId,
        'animalName': animalName,
        'ownerId': ownerId,
        'ownerName': ownerName,
        'vetId': _uid,
        'vetName': vetName,
        'diagnosis': diagnosis,
        'treatment': treatment,
        'healthStatus': healthStatus,
        'nextVisit': nextVisit,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Update livestock health status
      await _db.collection('livestock').doc(livestockId).update({
        'healthVerified': true,
        'healthStatus': healthStatus,
        'lastCheckedBy': vetName,
        'lastCheckedAt': FieldValue.serverTimestamp(),
      });

      // Send notification to pastoralist
      await sendNotification(
        userId: ownerId,
        title: 'Health Record Updated',
        body: 'Dr. $vetName has updated the health record for $animalName',
        type: 'health',
      );

      return {'success': true};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // Get health records for a specific livestock
  Stream<QuerySnapshot> getLivestockHealthRecords(String livestockId) {
    return _db
        .collection('healthRecords')
        .where('livestockId', isEqualTo: livestockId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Get all health records for vet
  Stream<QuerySnapshot> getVetHealthRecords() {
    return _db
        .collection('healthRecords')
        .where('vetId', isEqualTo: _uid)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Get health records for pastoralist's animals
  Stream<QuerySnapshot> getMyAnimalsHealthRecords() {
    return _db
        .collection('healthRecords')
        .where('ownerId', isEqualTo: _uid)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // ─── NOTIFICATIONS ───────────────────────────────────────

  Future<void> sendNotification({
    required String userId,
    required String title,
    required String body,
    required String type,
  }) async {
    await _db.collection('users').doc(userId).collection('notifications').add({
      'title': title,
      'body': body,
      'type': type,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Get my notifications
  Stream<QuerySnapshot> getMyNotifications() {
    return _db
        .collection('users')
        .doc(_uid)
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Get unread count
  Stream<QuerySnapshot> getUnreadNotifications() {
    return _db
        .collection('users')
        .doc(_uid)
        .collection('notifications')
        .where('isRead', isEqualTo: false)
        .snapshots();
  }

  // Mark notification as read
  Future<void> markNotificationRead(String notifId) async {
    await _db
        .collection('users')
        .doc(_uid)
        .collection('notifications')
        .doc(notifId)
        .update({'isRead': true});
  }

  // Mark all as read
  Future<void> markAllNotificationsRead() async {
    final batch = _db.batch();
    final unread = await _db
        .collection('users')
        .doc(_uid)
        .collection('notifications')
        .where('isRead', isEqualTo: false)
        .get();
    for (var doc in unread.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  // ─── VET REQUESTS ────────────────────────────────────────

  Future<Map<String, dynamic>> sendVetRequest({
    required String animalType,
    required String quantity,
    required String location,
    required String symptoms,
    required String preferredDate,
    required String preferredTime,
  }) async {
    try {
      final userDoc = await _db.collection('users').doc(_uid).get();
      final userName = userDoc.data()!['fullName'];
      final userPhone = userDoc.data()!['phone'];

      final ref = await _db.collection('vetRequests').add({
        'pastoralistId': _uid,
        'pastoralistName': userName,
        'pastoralistPhone': userPhone,
        'animalType': animalType,
        'quantity': quantity,
        'location': location,
        'symptoms': symptoms,
        'preferredDate': preferredDate,
        'preferredTime': preferredTime,
        'status': 'Pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Notify all vets
      final vets = await _db
          .collection('users')
          .where('role', isEqualTo: 'Vet')
          .where('isApproved', isEqualTo: true)
          .get();

      for (var vet in vets.docs) {
        await sendNotification(
          userId: vet.id,
          title: 'New Vet Request',
          body: '$userName needs a vet for $animalType on $preferredDate',
          type: 'request',
        );
      }

      return {'success': true};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Stream<QuerySnapshot> getMyVetRequests() {
    return _db
        .collection('vetRequests')
        .where('pastoralistId', isEqualTo: _uid)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot> getAllVetRequests() {
    return _db
        .collection('vetRequests')
        .where('status', isEqualTo: 'Pending')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<void> acceptVetRequest(String docId) async {
    final vetDoc = await _db.collection('users').doc(_uid).get();
    final vetName = vetDoc.data()!['fullName'];
    final vetPhone = vetDoc.data()!['phone'];

    final requestDoc = await _db.collection('vetRequests').doc(docId).get();
    final pastoralistId = requestDoc.data()!['pastoralistId'];
    final animalType = requestDoc.data()!['animalType'];

    await _db.collection('vetRequests').doc(docId).update({
      'status': 'Accepted',
      'vetId': _uid,
      'vetName': vetName,
      'vetPhone': vetPhone,
      'acceptedAt': FieldValue.serverTimestamp(),
    });

    // Notify pastoralist
    await sendNotification(
      userId: pastoralistId,
      title: 'Vet Request Accepted!',
      body:
          'Dr. $vetName accepted your request for $animalType. They will call you shortly.',
      type: 'request',
    );
  }

  Future<void> rejectVetRequest(String docId) async {
    final requestDoc = await _db.collection('vetRequests').doc(docId).get();
    final pastoralistId = requestDoc.data()!['pastoralistId'];

    await _db.collection('vetRequests').doc(docId).update({
      'status': 'Rejected',
      'rejectedAt': FieldValue.serverTimestamp(),
    });

    await sendNotification(
      userId: pastoralistId,
      title: 'Vet Request Update',
      body: 'Your vet request was not accepted. Please try again.',
      type: 'request',
    );
  }

  Stream<QuerySnapshot> getVetAppointments() {
    return _db
        .collection('vetRequests')
        .where('vetId', isEqualTo: _uid)
        .where('status', isEqualTo: 'Accepted')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // ─── EMERGENCY ───────────────────────────────────────────

  Future<Map<String, dynamic>> sendEmergencyAlert({
    required String description,
    required String location,
    required String quantity,
  }) async {
    try {
      final userDoc = await _db.collection('users').doc(_uid).get();
      final userName = userDoc.data()!['fullName'];
      final userPhone = userDoc.data()!['phone'];

      await _db.collection('emergencies').add({
        'pastoralistId': _uid,
        'pastoralistName': userName,
        'pastoralistPhone': userPhone,
        'description': description,
        'location': location,
        'quantity': quantity,
        'status': 'Active',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Notify all vets immediately
      final vets = await _db
          .collection('users')
          .where('role', isEqualTo: 'Vet')
          .where('isApproved', isEqualTo: true)
          .get();

      for (var vet in vets.docs) {
        await sendNotification(
          userId: vet.id,
          title: '🚨 EMERGENCY ALERT',
          body: '$userName needs emergency help at $location. Call: $userPhone',
          type: 'emergency',
        );
      }

      return {'success': true, 'phone': userPhone};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Stream<QuerySnapshot> getActiveEmergencies() {
    return _db
        .collection('emergencies')
        .where('status', isEqualTo: 'Active')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // ─── ADMIN ───────────────────────────────────────────────

  Stream<QuerySnapshot> getAllUsers() {
    return _db
        .collection('users')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot> getPendingVets() {
    return _db
        .collection('users')
        .where('role', isEqualTo: 'Vet')
        .where('isApproved', isEqualTo: false)
        .snapshots();
  }

  Future<void> approveVet(String userId) async {
    await _db.collection('users').doc(userId).update({'isApproved': true});
  }

  Future<void> deleteUser(String userId) async {
    await _db.collection('users').doc(userId).delete();
  }

  Future<void> deleteListing(String docId) async {
    await _db.collection('livestock').doc(docId).delete();
  }

  // ─── CALLING ─────────────────────────────────────────────

  static Future<void> callNumber(String phone) async {
    if (phone.isEmpty) return;
    final Uri uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }
}
