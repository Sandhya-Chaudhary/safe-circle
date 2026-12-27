import 'package:flutter/material.dart';
import 'package:safe_circle_app/core/formatters.dart';
import 'package:safe_circle_app/widgets/app_card.dart';
import 'package:safe_circle_app/widgets/circle_hero.dart';
import 'package:safe_circle_app/widgets/sos_button.dart';
import 'package:safe_circle_app/widgets/trip_tile.dart';
import '../../models/models.dart';
import '../../services/services.dart';
import '../../core/theme.dart';
import '../trips/active_trip.dart';
import '../tracking/track.dart';

class DashboardPage extends StatefulWidget {
  final void Function(int) onGo;
  const DashboardPage({super.key, required this.onGo});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  String _name = '';
  List<Contact> _contacts = [];
  List<Trip> _history = [];
  Trip? _active;
  int _totalTrips = 0;
  int _safeTrips = 0;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final u = await AuthService.getUser();
    final c = await ContactService.getContacts();
    final h = await TripService.getHistory();
    final a = await TripService.getActiveTrip();
    final stats = await TripService.getStats();
    if (!mounted) return;
    setState(() {
      _name = (u?['name'] as String?) ?? 'there';
      _contacts = c;
      _history = h;
      _active = a;
      _loaded = true;
      _totalTrips = stats['total'] ?? 0;
      _safeTrips = stats['safe'] ?? 0;
    });
  }

  Future<void> _sos() async {
    if (_contacts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add someone to your circle first, in the Circle tab.'),
        ),
      );
      return;
    }
    final ok = await confirmSos(context);
    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'SOS sent to ${_contacts.length} people in your circle (demo).',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const Center(child: CircularProgressIndicator());
    final first = _name.trim().split(' ').first;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        Text(
          'Hi, $first',
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: C.ink,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Your circle is looking out for you.',
          style: TextStyle(color: C.sub),
        ),
        const SizedBox(height: 16),
        _hero(),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _Stat(
                value: '${_contacts.length}',
                label: 'In your circle',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Stat(value: '$_safeTrips', label: 'Safe arrivals'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Stat(value: '$_totalTrips', label: 'Trips taken'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Row(
            children: [
              SosButton(size: 78, onTap: _sos),
              const SizedBox(width: 8),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Need help right now?',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: C.ink,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Press SOS to alert everyone in your circle.',
                      style: TextStyle(color: C.sub),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Row(
            children: [
              const Icon(Icons.share_location_rounded, color: C.ink2, size: 32),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Following someone?',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: C.ink,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Enter their trip code to see where they are.',
                      style: TextStyle(color: C.sub, fontSize: 13),
                    ),
                  ],
                ),
              ),
              FilledButton(
                onPressed: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const TrackPage())),
                child: const Text('Track'),
              ),
            ],
          ),
        ),
        if (_history.isNotEmpty) ...[
          const SizedBox(height: 24),
          const Text(
            'Recent trips',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: C.ink,
            ),
          ),
          const SizedBox(height: 10),
          for (final t in _history.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TripTile(trip: t),
            ),
        ],
      ],
    );
  }

  Widget _hero() {
    final active = _active;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [C.ink, C.ink2],
        ),
      ),
      child: Column(
        children: [
          CircleHero(names: _contacts.map((c) => c.name).toList(), size: 230),
          const SizedBox(height: 12),
          Text(
            active == null ? 'You are not on a trip' : 'Trip in progress',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            active == null
                ? 'Start a trip and your circle will know when to expect you.'
                : '${active.destination}, arrive by ${fmtTime(active.arrival)}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: C.amber,
                foregroundColor: C.ink,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: active == null
                  ? () => widget.onGo(1)
                  : () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ActiveTripPage(trip: active),
                        ),
                      );
                      _load();
                    },
              child: Text(
                active == null ? 'Start a safe trip' : 'Open trip',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: C.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: C.sub, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
