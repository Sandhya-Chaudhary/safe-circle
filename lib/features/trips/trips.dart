import 'dart:math';
import 'package:flutter/material.dart';
import 'package:safe_circle_app/features/trips/active_trip.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:safe_circle_app/widgets/app_card.dart';
import 'package:safe_circle_app/widgets/gradient_button.dart';
import 'package:safe_circle_app/widgets/trip_tile.dart';
import '../../services/geo.dart';
import '../../models/models.dart';
import '../../../services/services.dart';
import '../../core/theme.dart';

// 6-character code, e.g. K7PX2M. Letters that look alike (0/O, 1/I) are left out.
String _makeCode() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final r = Random();
  return List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
}

class TripsPage extends StatefulWidget {
  const TripsPage({super.key});

  @override
  State<TripsPage> createState() => _TripsPageState();
}

class _TripsPageState extends State<TripsPage> {
  final _dest = TextEditingController();
  TimeOfDay? _time;
  List<Contact> _contacts = [];
  final Set<String> _sel = {};
  Trip? _active;
  List<Trip> _history = [];
  String? _err;
  List<Place> _results = [];
  Place? _picked;
  bool _searching = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _dest.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final c = await ContactService.getContacts();
    final h = await TripService.getHistory();
    final a = await TripService.getActiveTrip();
    if (!mounted) return;
    setState(() {
      _contacts = c;
      _history = h;
      _active = a;
      _loaded = true;
    });
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        DateTime.now().add(const Duration(minutes: 30)),
      ),
    );
    if (t != null) setState(() => _time = t);
  }

  Future<void> _start() async {
    final dest = _dest.text.trim();
    if (dest.isEmpty) {
      setState(() => _err = 'Enter where you are going.');
      return;
    }
    if (_picked == null) {
      setState(
        () => _err =
            'Tap the search icon and choose your destination from the list.',
      );
      return;
    }
    if (_time == null) {
      setState(() => _err = 'Pick the time you expect to arrive.');
      return;
    }
    final now = DateTime.now();
    final arrival = DateTime(
      now.year,
      now.month,
      now.day,
      _time!.hour,
      _time!.minute,
    );
    if (!arrival.isAfter(now)) {
      setState(() => _err = 'Arrival time must be later today, after now.');
      return;
    }
    if (_sel.isEmpty) {
      setState(() => _err = 'Choose at least one person from your circle.');
      return;
    }
    if (!await AuthService.hasConsent()) {
      final ok = await _askConsent();
      if (!ok || !mounted) return;
      try {
        await AuthService.saveConsent();
      } catch (_) {}
    }

    final trip = Trip(
      destination: dest,
      arrival: arrival,
      started: now,
      contacts: _sel.toList(),
      code: _makeCode(),
      destLat: _picked!.point.latitude,
      destLng: _picked!.point.longitude,
    );
    await TripService.saveActiveTrip(trip);
    if (!mounted) return;
    setState(() {
      _err = null;
      _dest.clear();
      _time = null;
      _sel.clear();
      _picked = null;
      _results = [];
    });
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ActiveTripPage(trip: trip, announce: true),
      ),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const Center(child: CircularProgressIndicator());

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        const Text(
          'Plan a safe trip',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: C.ink,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Tell your circle where you are headed and when you will arrive.',
          style: TextStyle(color: C.sub),
        ),
        const SizedBox(height: 16),
        if (_active != null)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'You are already on a trip to ${_active!.destination}.',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: C.ink,
                  ),
                ),
                const SizedBox(height: 12),
                GradientButton(
                  text: 'Open trip',
                  icon: Icons.route_rounded,
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ActiveTripPage(trip: _active!),
                      ),
                    );
                    _load();
                  },
                ),
              ],
            ),
          )
        else
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _dest,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                  onChanged: (_) {
                    if (_picked != null || _results.isNotEmpty) {
                      setState(() {
                        _picked = null;
                        _results = [];
                      });
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Where are you going?',
                    prefixIcon: const Icon(Icons.place_outlined),
                    suffixIcon: _searching
                        ? const Padding(
                            padding: EdgeInsets.all(14),
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : IconButton(
                            icon: const Icon(Icons.search_rounded),
                            onPressed: _search,
                          ),
                  ),
                ),
                if (_picked != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          color: C.safe,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _picked!.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: C.safe, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  for (final p in _results)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.location_on_outlined,
                        color: C.ink2,
                      ),
                      title: Text(
                        p.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => setState(() {
                        _picked = p;
                        _results = [];
                      }),
                    ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: _pickTime,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: C.line),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.access_time_rounded, color: C.sub),
                        const SizedBox(width: 12),
                        Text(
                          _time == null
                              ? 'Expected arrival time'
                              : 'Arrive by ${_time!.format(context)}',
                          style: TextStyle(
                            color: _time == null ? C.sub : C.ink,
                            fontWeight: _time == null
                                ? FontWeight.normal
                                : FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Who should watch this trip?',
                  style: TextStyle(fontWeight: FontWeight.w700, color: C.ink),
                ),
                const SizedBox(height: 8),
                if (_contacts.isEmpty)
                  const Text(
                    'Your circle is empty. Add people in the Circle tab first.',
                    style: TextStyle(color: C.sub),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: _contacts
                        .map(
                          (c) => FilterChip(
                            label: Text(c.name),
                            selected: _sel.contains(c.name),
                            onSelected: (v) {
                              setState(() {
                                if (v) {
                                  _sel.add(c.name);
                                } else {
                                  _sel.remove(c.name);
                                }
                              });
                            },
                          ),
                        )
                        .toList(),
                  ),
                if (_err != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _err!,
                    style: const TextStyle(
                      color: C.sos,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                GradientButton(
                  text: 'Start trip',
                  icon: Icons.play_arrow_rounded,
                  onTap: _start,
                ),
              ],
            ),
          ),
        const SizedBox(height: 24),
        const Text(
          'Past trips',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: C.ink,
          ),
        ),
        const SizedBox(height: 10),
        if (_history.isEmpty)
          const Text(
            'No trips yet. Finished trips will show up here.',
            style: TextStyle(color: C.sub),
          )
        else
          for (final t in _history)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TripTile(trip: t),
            ),
      ],
    );
  }

  Future<void> _search() async {
    final q = _dest.text.trim();
    if (q.length < 3) {
      setState(
        () => _err = 'Type at least 3 letters, then tap the search icon.',
      );
      return;
    }
    setState(() {
      _searching = true;
      _err = null;
      _results = [];
      _picked = null;
    });
    // use the last known position to rank nearby places first (may be null)
    LatLng? near;
    try {
      final p = await Geolocator.getLastKnownPosition();
      if (p != null) near = LatLng(p.latitude, p.longitude);
    } catch (_) {}
    final r = await searchPlaces(q, near: near);
    if (!mounted) return;
    setState(() {
      _searching = false;
      _results = r;
      if (r.isEmpty) {
        _err =
            'No place found. Try a more specific name, like "Ghaziabad, Uttar Pradesh".';
      }
    });
  }

  Future<bool> _askConsent() async {
    final r = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Before your first trip'),
        content: const SingleChildScrollView(
          child: Text(
            'While a trip is running, Safe Circle shares this with anyone who has your trip code:\n\n'
            '• your name\n'
            '• your destination and arrival time\n'
            '• your live location\n\n'
            'Only share the code with people you trust.\n\n'
            'Sharing stops when you end the trip. The live copy is removed shortly after '
            'you arrive safely. If you miss your check-in, it stays for up to a day so '
            'your circle can see it.\n\n'
            'Alerts open in your SMS app, and you choose whether to tap Send. '
            'The app also keeps a notification on while it shares your location.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('I understand, continue'),
          ),
        ],
      ),
    );
    return r == true;
  }
}
