import 'package:flutter/material.dart';
import 'package:safe_circle_app/core/theme.dart';

class SosButton extends StatefulWidget {
  final double size;
  final VoidCallback onTap;
  const SosButton({super.key, this.size = 90, required this.onTap});

  @override
  State<SosButton> createState() => _SosButtonState();
}

class _SosButtonState extends State<SosButton> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final v = _c.value;
        return SizedBox(
          width: s * 1.6,
          height: s * 1.6,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: s * (1 + 0.55 * v),
                height: s * (1 + 0.55 * v),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: C.sos.withValues(alpha: 0.28 * (1 - v)),
                ),
              ),
              child!,
            ],
          ),
        );
      },
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          width: s,
          height: s,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFB7185), C.sos],
            ),
            boxShadow: [
              BoxShadow(color: C.sos.withValues(alpha: 0.4), blurRadius: 16, offset: const Offset(0, 6)),
            ],
          ),
          child: Center(
            child: Text(
              'SOS',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: s * 0.28,
                letterSpacing: 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<bool> confirmSos(BuildContext context) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Send SOS alert?'),
      content: const Text('Everyone in your circle will be told you need help right now.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: C.sos),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Send SOS'),
        ),
      ],
    ),
  );
  return r == true;
}



