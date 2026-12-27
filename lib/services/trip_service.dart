import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';
import 'live_service.dart';
import 'refs.dart';

// The active trip, the trip history and the lifetime counters.
class TripService {
  static const int maxHistory = 10; // how many past trips to keep

  // ---- active trip: users/{uid}/activeTrip/current ----
  static DocumentReference<Map<String, dynamic>> get _activeRef =>
      userDoc().collection('activeTrip').doc('current');

  static Future<Trip?> getActiveTrip() async {
    final d = await _activeRef.get();
    if (!d.exists) return null;
    return Trip.fromJson(d.data()!);
  }

  static Future<void> saveActiveTrip(Trip t) async {
    await _activeRef.set(t.toJson());
  }

  static Future<void> clearActiveTrip() async {
    await _activeRef.delete();
  }

  // ---- history: users/{uid}/trips/{id} ----
  static CollectionReference<Map<String, dynamic>> get _tripsRef =>
      userDoc().collection('trips');

  static Future<List<Trip>> getHistory() async {
    final snap = await _tripsRef.orderBy('createdAt', descending: true).get();
    return snap.docs.map((d) => Trip.fromJson(d.data())).toList();
  }

  static Future<void> addHistory(Trip t) async {
    await _tripsRef.add({...t.toJson(), 'createdAt': FieldValue.serverTimestamp()});
    await _bumpStats(t.status);
    await _pruneHistory();
  }

  // Keeps the newest [maxHistory] trips and deletes the older ones.
  static Future<void> _pruneHistory() async {
    try {
      final snap = await _tripsRef.orderBy('createdAt', descending: true).get();
      if (snap.docs.length <= maxHistory) return;
      for (final d in snap.docs.skip(maxHistory)) {
        final code = (d.data()['code'] as String?) ?? '';
        if (code.isNotEmpty) {
          try {
            await LiveService.deleteLive(code);
          } catch (_) {}
        }
        await d.reference.delete();
      }
    } catch (_) {}
  }

  // Deletes live documents of trips that ended as "missed" more than 24 hours ago.
  static Future<void> cleanupOldLive() async {
    try {
      final history = await getHistory();
      final cutoff = DateTime.now().subtract(const Duration(hours: 24));
      for (final t in history.take(20)) {
        if (t.code.isEmpty || t.status != 'missed') continue;
        if (t.arrival.isAfter(cutoff)) continue;
        try {
          await LiveService.deleteLive(t.code);
        } catch (_) {}
      }
    } catch (_) {}
  }

  // ---- lifetime counters (on users/{uid}) ----
  // Adds one to the counters. The first time, it starts from the trips
  // already in history, so older trips are not lost.
  static Future<void> _bumpStats(String status) async {
    try {
      final doc = await userDoc().get();
      if (!doc.exists || doc.data()?['tripsTotal'] == null) {
        final h = await getHistory(); // already includes the new trip
        await userDoc().set({
          'tripsTotal': h.length,
          'tripsSafe': h.where((x) => x.status == 'safe').length,
        }, SetOptions(merge: true));
        return;
      }
      await userDoc().update({
        'tripsTotal': FieldValue.increment(1),
        if (status == 'safe') 'tripsSafe': FieldValue.increment(1),
      });
    } catch (_) {}
  }

  static Future<Map<String, int>> getStats() async {
    try {
      final m = (await userDoc().get()).data();
      if (m != null && m['tripsTotal'] is num) {
        return {
          'total': (m['tripsTotal'] as num).toInt(),
          'safe': ((m['tripsSafe'] ?? 0) as num).toInt(),
        };
      }
    } catch (_) {}
    final h = await getHistory();
    return {'total': h.length, 'safe': h.where((t) => t.status == 'safe').length};
  }
}