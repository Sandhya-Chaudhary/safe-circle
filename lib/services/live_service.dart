import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/models.dart';

// The live copy of a trip that trackers watch: liveTrips/{share code}
class LiveService {
  static DocumentReference<Map<String, dynamic>> _ref(String code) =>
      FirebaseFirestore.instance.collection('liveTrips').doc(code);

  // Called when a trip starts. If the document already exists (the trip is being
  // resumed), it is left alone so the position and status are not reset.
  static Future<void> startLive(Trip t) async {
    final ref = _ref(t.code);
    final existing = await ref.get();
    if (existing.exists) return;

    final u = FirebaseAuth.instance.currentUser!;
    await ref.set({
      'ownerUid': u.uid,
      'name': u.displayName ?? 'Traveller',
      'destination': t.destination,
      'arrival': t.arrival.toIso8601String(),
      'status': 'active',
      if (t.destLat != null) 'destLat': t.destLat,
      if (t.destLng != null) 'destLng': t.destLng,
      'updatedAt': FieldValue.serverTimestamp(),
      'expireAt': Timestamp.fromDate(DateTime.now().add(const Duration(days: 2))),
    });
  }

  // Called every time the phone has a new position.
  static Future<void> updateLive(String code, double lat, double lng) async {
    await _ref(code).update({
      'lat': lat,
      'lng': lng,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Called when the trip ends: the tracker sees the final status.
  static Future<void> endLive(String code, String status) async {
    await _ref(code).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
      'expireAt': Timestamp.fromDate(DateTime.now().add(const Duration(hours: 24))),
    });
  }

  // Changes only the status, e.g. to 'sos', while the trip keeps running.
  static Future<void> setLiveStatus(String code, String status) async {
    await _ref(code)
        .update({'status': status, 'updatedAt': FieldValue.serverTimestamp()});
  }

  static Future<void> setLiveDestination(String code, double lat, double lng) async {
    await _ref(code).update({'destLat': lat, 'destLng': lng});
  }

  static Future<void> deleteLive(String code) async {
    await _ref(code).delete();
  }

  // Real-time feed of one live trip. Emits a new value whenever it changes.
  static Stream<DocumentSnapshot<Map<String, dynamic>>> liveStream(String code) =>
      _ref(code).snapshots();
}