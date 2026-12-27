import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';
import 'refs.dart';

// The user's circle: users/{uid}/contacts
class ContactService {
  static CollectionReference<Map<String, dynamic>> get _ref =>
      userDoc().collection('contacts');

  static Future<List<Contact>> getContacts() async {
    final snap = await _ref.orderBy('createdAt').get();
    return snap.docs.map((d) => Contact.fromJson(d.data(), d.id)).toList();
  }

  static Future<void> addContact(Contact c) async {
    await _ref.add({...c.toJson(), 'createdAt': FieldValue.serverTimestamp()});
  }

  static Future<void> deleteContact(String id) async {
    await _ref.doc(id).delete();
  }
}