import 'package:geolocator/geolocator.dart';
import 'package:safe_circle_app/core/formatters.dart';
import 'package:safe_circle_app/services/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';

enum AlertType { start, sos, missed, arrived }

// Opens the phone's SMS app with the message already written.
// The user still has to tap Send. Returns false if nothing could be opened.
Future<bool> sendAlertSms(Trip trip, AlertType type) async {
  // the trip only stores contact names, so look up their phone numbers
  final all = await ContactService.getContacts();
  final numbers = all
      .where((c) => trip.contacts.contains(c.name))
      .map((c) => c.phone.replaceAll(RegExp(r'[^\d+]'), ''))
      .where((p) => p.isNotEmpty)
      .toList();
  if (numbers.isEmpty) return false;

  String body;
  if (type == AlertType.start) {
    body =
        'Hi, I have started my trip to ${trip.destination}. '
        'I plan to arrive by ${fmtTime(trip.arrival)}.\n'
        'Follow me live in Safe Circle with code ${trip.code}.';
  } else if (type == AlertType.arrived) {
    body =
        'I have reached ${trip.destination} safely. Thank you for watching over me.';
  } else {
    // SOS and missed check-in: add a maps link if we can get a position quickly
    String where = '';
    try {
      final p = await Geolocator.getCurrentPosition().timeout(
        const Duration(seconds: 8),
      );
      where =
          '\nMy location: https://www.google.com/maps?q=${p.latitude},${p.longitude}';
    } catch (_) {}

    final text = type == AlertType.sos
        ? 'SOS! I need help.'
        : 'I have not checked in on time. Please try to reach me.';
    body =
        '$text\nTrip to ${trip.destination}.'
        '\nTrack me live in Safe Circle with code ${trip.code}.$where';
  }

  final uri = Uri.parse(
    'sms:${numbers.join(',')}?body=${Uri.encodeComponent(body)}',
  );
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
