import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// The document of the logged-in user: users/{uid}.
// Contacts, trips and the active trip are stored under it.
DocumentReference<Map<String, dynamic>> userDoc() {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  return FirebaseFirestore.instance.collection('users').doc(uid);
}