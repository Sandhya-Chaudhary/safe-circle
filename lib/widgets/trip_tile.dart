import 'package:flutter/material.dart';
import 'package:safe_circle_app/core/formatters.dart';
import 'package:safe_circle_app/core/theme.dart';
import 'package:safe_circle_app/models/trip.dart';
import 'package:safe_circle_app/widgets/app_card.dart';

class TripTile extends StatelessWidget {
  final Trip trip;
  const TripTile({super.key, required this.trip});

  @override
  Widget build(BuildContext context) {
    final color = statusColor(trip.status);
    final n = trip.contacts.length;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.14)),
            child: Icon(statusIcon(trip.status), color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(trip.destination,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: C.ink)),
                const SizedBox(height: 2),
                Text('Arrive by ${fmtTime(trip.arrival)}, $n ${n == 1 ? 'contact' : 'contacts'} watching',
                    style: const TextStyle(color: C.sub, fontSize: 13)),
              ],
            ),
          ),
          Text(statusLabel(trip.status),
              style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12)),
        ],
      ),
    );
  }
}