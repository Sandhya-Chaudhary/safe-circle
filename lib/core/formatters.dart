import 'package:flutter/material.dart';
import 'theme.dart';

String fmtTime(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m ${d.hour >= 12 ? 'PM' : 'AM'}';
}

String fmtDur(Duration d) {
  if (d.isNegative) d = Duration.zero;
  final h = d.inHours.toString().padLeft(2, '0');
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$h:$m:$s';
}

String initials(String name) {
  final p = name.trim().split(RegExp(r'\s+'));
  if (p.isEmpty || p.first.isEmpty) return '?';
  if (p.length == 1) return p.first[0].toUpperCase();
  return (p.first[0] + p.last[0]).toUpperCase();
}

Color statusColor(String s) {
  switch (s) {
    case 'safe':
      return C.safe;
    case 'sos':
      return C.sos;
    case 'missed':
      return const Color(0xFFF59E0B);
    default:
      return C.ink2;
  }
}

String statusLabel(String s) {
  switch (s) {
    case 'safe':
      return 'Arrived safely';
    case 'sos':
      return 'SOS was sent';
    case 'missed':
      return 'Check-in missed';
    default:
      return 'In progress';
  }
}

IconData statusIcon(String s) {
  switch (s) {
    case 'safe':
      return Icons.check_circle_rounded;
    case 'sos':
      return Icons.warning_rounded;
    case 'missed':
      return Icons.schedule_rounded;
    default:
      return Icons.route_rounded;
  }
}

