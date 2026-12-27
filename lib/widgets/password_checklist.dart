import 'package:flutter/material.dart';
import 'package:safe_circle_app/core/theme.dart';

class PasswordChecklist extends StatelessWidget {
  final String password;
  const PasswordChecklist({super.key, required this.password});

  @override
  Widget build(BuildContext context) {
    final rules = <String, bool>{
      'At least 8 characters': password.length >= 8,
      'One uppercase letter (A-Z)': RegExp(r'[A-Z]').hasMatch(password),
      'One lowercase letter (a-z)': RegExp(r'[a-z]').hasMatch(password),
      'One number (0-9)': RegExp(r'[0-9]').hasMatch(password),
      'One special character (! @ # % &)': RegExp(r'[^A-Za-z0-9\s]').hasMatch(password),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: rules.entries
          .map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Icon(
                    e.value ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                    size: 18,
                    color: e.value ? C.safe : C.sub,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    e.key,
                    style: TextStyle(fontSize: 13, color: e.value ? C.safe : C.sub),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}
