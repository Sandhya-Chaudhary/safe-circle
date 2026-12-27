import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/material.dart';
import 'package:safe_circle_app/core/formatters.dart';
import 'package:safe_circle_app/widgets/app_card.dart';
import 'package:safe_circle_app/widgets/gradient_button.dart';
import 'package:safe_circle_app/widgets/sos_button.dart';
import '../../models/models.dart';
import '../../services/services.dart';
import '../../core/theme.dart';
import '../../services/sms.dart';

class ActiveTripPage extends StatefulWidget {
  final Trip trip;
  final bool announce; // true only when the trip has just been started
  const ActiveTripPage({super.key, required this.trip, this.announce = false});

  @override
  State<ActiveTripPage> createState() => _ActiveTripPageState();
}

class _ActiveTripPageState extends State<ActiveTripPage> {
  Timer? _timer;
  Duration _left = Duration.zero;
  Duration _total = const Duration(seconds: 1);
  bool _done = false;
  bool _sosSent = false;
  final List<String> _alerts = [];
  StreamSubscription<Position>? _posSub;
  String _locStatus = 'Starting location sharing...';

  @override
  void initState() {
    super.initState();
    final t = widget.trip;
    final total = t.arrival.difference(t.started);
    if (total.inSeconds > 0) _total = total;
    final left = t.arrival.difference(DateTime.now());
    _left = left.isNegative ? Duration.zero : left;
    _alerts.add(
      'Trip started. Share the code with ${t.contacts.join(', ')} so they can follow your trip.',
    );
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    _startSharing();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _posSub?.cancel();
    super.dispose();
  }

  void _tick() {
    final left = widget.trip.arrival.difference(DateTime.now());
    if (left.inSeconds <= 0) {
      _finish('missed');
      return;
    }
    setState(() => _left = left);
  }

  Future<void> _finish(String status) async {
    if (_done) return;
    _done = true;
    _timer?.cancel();
    await _posSub?.cancel();
    try {
      if (widget.trip.code.isNotEmpty) {
        await LiveService.endLive(
          widget.trip.code,
          status == 'sos' ? 'safe' : status,
        );
      }
    } catch (_) {}

    final t = widget.trip;
    t.status = status;
    await TripService.addHistory(t);
    await TripService.clearActiveTrip();
    if (!mounted) return;

    String title;
    String msg;
    if (status == 'missed') {
      title = 'Check-in missed';
      msg =
          'You did not mark yourself safe in time. Tap Alert my circle to message them.';
    } else if (status == 'sos') {
      title = 'Trip ended';
      msg =
          'Your SOS was marked on this trip. Tap the button below to tell your circle you are safe now.';
    } else {
      title = 'You arrived safely';
      msg = 'Tap the button below to tell your circle you made it.';
    }

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(msg),
        actions: [
          if (status == 'missed')
            TextButton(
              onPressed: () => sendAlertSms(t, AlertType.missed),
              child: const Text('Alert my circle'),
            ),
          if (status == 'safe' || status == 'sos')
            TextButton(
              onPressed: () => sendAlertSms(t, AlertType.arrived),
              child: const Text('Tell my circle I am safe'),
            ),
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

  Future<void> _sos() async {
    final ok = await confirmSos(context);
    if (!ok || !mounted) return;

    setState(() {
      _sosSent = true;
      _alerts.add(
        'SOS marked at ${fmtTime(DateTime.now())}. Anyone tracking your trip can see it.',
      );
    });

    try {
      if (widget.trip.code.isNotEmpty) {
        await LiveService.setLiveStatus(widget.trip.code, 'sos');
      }
    } catch (_) {}

    final opened = await sendAlertSms(widget.trip, AlertType.sos);
    if (!mounted) return;
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not open the SMS app. Call or message your circle directly.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.trip;
    final urgent = _left.inMinutes < 5;
    final ringColor = urgent ? C.sos : C.safe;
    final progress = (_left.inSeconds / _total.inSeconds)
        .clamp(0.0, 1.0)
        .toDouble();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Active trip'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          AppCard(
            child: Row(
              children: [
                const Icon(Icons.place_rounded, color: C.ink2),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.destination,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: C.ink,
                        ),
                      ),
                      Text(
                        'Arrive by ${fmtTime(t.arrival)}',
                        style: const TextStyle(color: C.sub),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: SizedBox(
              width: 240,
              height: 240,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 240,
                    height: 240,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 14,
                      backgroundColor: C.line,
                      valueColor: AlwaysStoppedAnimation<Color>(ringColor),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        urgent ? 'Check in soon' : 'Time left',
                        style: TextStyle(
                          color: urgent ? C.sos : C.sub,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        fmtDur(_left),
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          color: C.ink,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Share your trip',
                  style: TextStyle(fontWeight: FontWeight.w800, color: C.ink),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        t.code,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 4,
                          color: C.ink2,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded),
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(
                            text:
                                'Track my trip on Safe Circle. Code: ${t.code}',
                          ),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Copied. Paste it in WhatsApp or SMS.',
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                Text(
                  _locStatus,
                  style: const TextStyle(color: C.sub, fontSize: 13),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => sendAlertSms(t, AlertType.start),
                  icon: const Icon(Icons.sms_outlined),
                  label: const Text('Message my circle'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Watching your trip',
                  style: TextStyle(fontWeight: FontWeight.w800, color: C.ink),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 14,
                  runSpacing: 8,
                  children: t.contacts
                      .map(
                        (n) => Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: C.ink2.withValues(alpha: 0.12),
                              child: Text(
                                initials(n),
                                style: const TextStyle(
                                  color: C.ink2,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(n),
                          ],
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GradientButton(
            text: 'I arrived safely',
            icon: Icons.check_circle_rounded,
            colors: const [C.safe, Color(0xFF059669)],
            onTap: () => _finish(_sosSent ? 'sos' : 'safe'),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Row(
              children: [
                SosButton(size: 64, onTap: _sos),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'In danger? Press SOS to alert your circle right away.',
                    style: TextStyle(color: C.sub),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Alerts sent',
                  style: TextStyle(fontWeight: FontWeight.w800, color: C.ink),
                ),
                const SizedBox(height: 10),
                for (final a in _alerts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.notifications_active_rounded,
                          size: 18,
                          color: C.amber,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(a, style: const TextStyle(fontSize: 13)),
                        ),
                      ],
                    ),
                  ),
                const Text(
                  'Alerts open in your SMS app. Tap Send to deliver them.',
                  style: TextStyle(color: C.sub, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _setLoc(String s) {
    if (mounted) setState(() => _locStatus = s);
  }

  Future<void> _startSharing() async {
    final t = widget.trip;
    if (t.code.isEmpty) {
      _setLoc('This trip has no share code. Finish it and start a new trip.');
      return;
    }
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _setLoc('Turn on location (GPS) on your phone to share your trip.');
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        _setLoc(
          'Location permission is off, so your circle cannot see where you are.',
        );
        return;
      }

      await LiveService.startLive(t);

      // one position right away, so the map is not empty
      final first = await Geolocator.getCurrentPosition();
      await LiveService.updateLive(t.code, first.latitude, first.longitude);

      // then a new position every time you move about 15 metres
      final LocationSettings settings =
          defaultTargetPlatform == TargetPlatform.android
          ? AndroidSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 15,
              foregroundNotificationConfig: const ForegroundNotificationConfig(
                notificationTitle: 'Safe Circle trip in progress',
                notificationText:
                    'Sharing your live location with your circle.',
                notificationChannelName: 'Trip sharing',
              ),
            )
          : const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 15,
            );
      if (!mounted || _done) return;

      _posSub = Geolocator.getPositionStream(locationSettings: settings).listen(
        (p) {
          LiveService.updateLive(
            t.code,
            p.latitude,
            p.longitude,
          ).catchError((_) {});
        },
      );
      _setLoc('Sharing your live location');

      if (widget.announce) {
        await Future.delayed(const Duration(milliseconds: 800));
        final opened = await sendAlertSms(t, AlertType.start);
        if (!opened && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Could not open the SMS app. Tell your circle about this trip yourself.',
              ),
            ),
          );
        }
      }
    } catch (_) {
      _setLoc('Could not start location sharing. Check your internet and GPS.');
    }
  }
}
