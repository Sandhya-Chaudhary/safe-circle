import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:safe_circle_app/core/formatters.dart';
import 'package:safe_circle_app/widgets/app_card.dart';
import 'package:safe_circle_app/widgets/gradient_button.dart';
import '../../services/services.dart';
import '../../core/theme.dart';

// Screen 1: type the trip code
class TrackPage extends StatefulWidget {
  const TrackPage({super.key});

  @override
  State<TrackPage> createState() => _TrackPageState();
}

class _TrackPageState extends State<TrackPage> {
  final _code = TextEditingController();
  String? _err;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _go() {
    final code = _code.text.trim().toUpperCase();
    if (code.length != 6) {
      setState(() => _err = 'The code has 6 characters, like K7PX2M.');
      return;
    }
    setState(() => _err = null);
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => LiveMapPage(code: code)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Track a trip')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Enter the code your friend or family member shared with you.',
            style: TextStyle(color: C.sub, fontSize: 15),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _code,
            textCapitalization: TextCapitalization.characters,
            maxLength: 6,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: 6,
            ),
            decoration: InputDecoration(
              labelText: 'Trip code',
              errorText: _err,
              prefixIcon: const Icon(Icons.pin_outlined),
            ),
          ),
          const SizedBox(height: 12),
          GradientButton(
            text: 'Track',
            icon: Icons.share_location_rounded,
            onTap: _go,
          ),
        ],
      ),
    );
  }
}

// Screen 2: the live map
class LiveMapPage extends StatefulWidget {
  final String code;
  const LiveMapPage({super.key, required this.code});

  @override
  State<LiveMapPage> createState() => _LiveMapPageState();
}

class _LiveMapPageState extends State<LiveMapPage> {
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sub;
  final MapController _map = MapController();
  Map<String, dynamic>? _data;
  bool _loading = true;
  bool _missing = false;
  bool _mapReady = false;
  bool _follow = false; // true = camera follows the traveller
  bool _fitted = false;
  LatLng? _lastPoint;
  LatLng? _lastDest;
  String? _error;
  String? _prevStatus;

  @override
  void initState() {
    super.initState();
    _sub = LiveService.liveStream(widget.code).listen(
      (snap) {
        if (!mounted) return;
        if (!snap.exists) {
          setState(() {
            _loading = false;
            _missing = true;
          });
          return;
        }
        final d = snap.data()!;
        final s = d['status'] as String?;

        // the traveller marked themselves safe: close the map for the tracker too
        if (s == 'safe') {
          _arrived((d['name'] as String?) ?? 'Your contact');
          return;
        }

        if (_prevStatus != null &&
            s != _prevStatus &&
            (s == 'sos' || s == 'missed')) {
          HapticFeedback.heavyImpact();
        }
        _prevStatus = s;

        setState(() {
          _loading = false;
          _missing = false;
          _data = d;
        });
        final lat = d['lat'];
        final lng = d['lng'];
        final dLat = d['destLat'];
        final dLng = d['destLng'];
        if (lat is num && lng is num) {
          _lastPoint = LatLng(lat.toDouble(), lng.toDouble());
          _lastDest = (dLat is num && dLng is num)
              ? LatLng(dLat.toDouble(), dLng.toDouble())
              : null;
          if (_mapReady) {
            if (!_fitted && _lastDest != null) {
              _fitBoth(); // first time the flag is known: show both
              _fitted = true;
            } else if (_follow) {
              _map.move(_lastPoint!, _map.camera.zoom);
            }
          }
        }
      },
      onError: (_) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _error =
              'Could not load this trip. Check your internet and try again.';
        });
      },
    );
  }

  Future<void> _arrived(String name) async {
    _sub?.cancel();
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text('$name is safe'),
        content: const Text(
          'The trip has ended, so live tracking is now closed.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  // Zooms the map so the traveller and the destination flag are both visible.
  void _fitBoth() {
    final p = _lastPoint;
    final d = _lastDest;
    if (p == null || !_mapReady) return;
    if (d == null) {
      _map.move(p, 16);
      return;
    }
    _map.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds(p, d),
        padding: const EdgeInsets.all(70),
      ),
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Live trip')),
      body: _body(),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return _Message(_error!);
    if (_missing) {
      return _Message(
        'No trip found for code ${widget.code}. Check the code and try again.',
      );
    }

    final d = _data!;
    final name = (d['name'] as String?) ?? 'Traveller';
    final status = (d['status'] as String?) ?? 'active';
    final dest = (d['destination'] as String?) ?? '';
    final arrival = DateTime.tryParse((d['arrival'] as String?) ?? '');
    final updated = (d['updatedAt'] as Timestamp?)?.toDate();
    final lat = d['lat'];
    final lng = d['lng'];

    if (lat is! num || lng is! num) {
      return _Message('Waiting for $name to share their location...');
    }
    final point = LatLng(lat.toDouble(), lng.toDouble());
    final color = statusColor(status);

    final dLat = d['destLat'];
    final dLng = d['destLng'];
    final LatLng? destPoint = (dLat is num && dLng is num)
        ? LatLng(dLat.toDouble(), dLng.toDouble())
        : null;
    String? away;
    if (destPoint != null) {
      final m = const Distance().distance(point, destPoint);
      away = m >= 1000
          ? '${(m / 1000).toStringAsFixed(1)} km from destination'
          : '${m.round()} m from destination';
    }

    return Stack(
      children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter: point,
            initialZoom: 16,
            onMapReady: () {
              _mapReady = true;
              _fitBoth();
              _fitted = _lastDest != null;
            },
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.safe_circle_app',
            ),
            if (destPoint != null)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: [point, destPoint],
                    strokeWidth: 3,
                    color: C.ink2.withValues(alpha: 0.6),
                    pattern: StrokePattern.dashed(segments: const [10, 8]),
                  ),
                ],
              ),

            MarkerLayer(
              markers: [
                Marker(
                  point: point,
                  width: 56,
                  height: 56,
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: C.ink2,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: C.ink2.withValues(alpha: 0.4),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.navigation_rounded,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (destPoint != null)
                  Marker(
                    point: destPoint,
                    width: 48,
                    height: 48,
                    child: const Icon(
                      Icons.flag_rounded,
                      color: C.sos,
                      size: 40,
                    ),
                  ),
              ],
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingActionButton.small(
                  heroTag: null,
                  backgroundColor: Colors.white,
                  onPressed: () {
                    setState(() => _follow = false);
                    _fitBoth();
                  },
                  child: const Icon(Icons.flag_rounded, color: C.sos),
                ),
                const SizedBox(height: 10),
                FloatingActionButton.small(
                  heroTag: null,
                  backgroundColor: Colors.white,
                  onPressed: () {
                    setState(() => _follow = true);
                    if (_lastPoint != null) _map.move(_lastPoint!, 16);
                  },
                  child: Icon(
                    Icons.my_location_rounded,
                    color: _follow ? C.ink2 : C.sub,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (status == 'sos' || status == 'missed')
          Positioned(
            top: 12,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: status == 'sos' ? C.sos : const Color(0xFFF59E0B),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_rounded, color: Colors.white),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      status == 'sos'
                          ? '$name sent an SOS. Try to call them now.'
                          : '$name did not check in on time. Try to reach them.',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: C.ink,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        statusLabel(status),
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  arrival == null
                      ? 'Going to $dest'
                      : 'Going to $dest, arrive by ${fmtTime(arrival)}',
                  style: const TextStyle(color: C.sub),
                ),
                if (away != null)
                  Text(
                    away,
                    style: const TextStyle(
                      color: C.ink2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                if (updated != null)
                  Text(
                    'Last update at ${fmtTime(updated)}',
                    style: const TextStyle(color: C.sub, fontSize: 12),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  final String text;
  const _Message(this.text);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: C.sub, fontSize: 16),
        ),
      ),
    );
  }
}
