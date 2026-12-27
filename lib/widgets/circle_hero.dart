import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:safe_circle_app/core/formatters.dart';
import 'package:safe_circle_app/core/theme.dart';

class _RingsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    for (int i = 1; i <= 3; i++) {
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white.withValues(alpha: 0.10 + 0.04 * (3 - i));
      canvas.drawCircle(c, size.width / 2 * i / 3.2, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// The signature element: you in the middle, your trusted people around you.
class CircleHero extends StatelessWidget {
  final List<String> names;
  final double size;
  const CircleHero({super.key, required this.names, this.size = 230});

  @override
  Widget build(BuildContext context) {
    final shown = names.take(6).toList();
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(size: Size(size, size), painter: _RingsPainter()),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: C.amber,
              boxShadow: [BoxShadow(color: C.amber.withValues(alpha: 0.45), blurRadius: 24)],
            ),
            child: const Icon(Icons.shield_rounded, size: 36, color: C.ink),
          ),
          for (int i = 0; i < shown.length; i++)
            Positioned(
              left: size / 2 + size * 0.36 * math.cos(2 * math.pi * i / shown.length - math.pi / 2) - 20,
              top: size / 2 + size * 0.36 * math.sin(2 * math.pi * i / shown.length - math.pi / 2) - 20,
              child: CircleAvatar(
                radius: 20,
                backgroundColor: Colors.white,
                child: Text(
                  initials(shown[i]),
                  style: const TextStyle(color: C.ink, fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
            ),
        ],
      ),
    );
  }
}







