import 'package:flutter/material.dart';
import 'package:safe_circle_app/core/formatters.dart';
import 'package:safe_circle_app/features/auth/login.dart';
import 'package:safe_circle_app/widgets/app_card.dart';
import '../../../services/services.dart';
import '../../core/theme.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String _name = '';
  String _email = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final u = await AuthService.getUser();
    if (!mounted) return;
    setState(() {
      _name = (u?['name'] as String?) ?? '';
      _email = (u?['email'] as String?) ?? '';
    });
  }

  Future<void> _logout() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        const Text(
          'Profile',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: C.ink,
          ),
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: C.ink,
                child: Text(
                  initials(_name),
                  style: const TextStyle(
                    color: C.amber,
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        color: C.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(_email, style: const TextStyle(color: C.sub)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'How Safe Circle works',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                  color: C.ink,
                ),
              ),
              SizedBox(height: 14),
              _Step(
                icon: Icons.route_rounded,
                title: 'Plan a trip',
                text:
                    'Set your destination, arrival time, and who is watching.',
              ),
              _Step(
                icon: Icons.visibility_rounded,
                title: 'Your circle follows along',
                text:
                    'They are told when you start and if you do not check in on time.',
              ),
              _Step(
                icon: Icons.check_circle_rounded,
                title: 'Tap when you arrive',
                text: 'Or press SOS any time to alert everyone at once.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _logout,
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Log out'),
          style: OutlinedButton.styleFrom(
            foregroundColor: C.sos,
            side: const BorderSide(color: C.sos),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  const _Step({required this.icon, required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: C.ink2.withValues(alpha: 0.12),
            ),
            child: Icon(icon, color: C.ink2, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: C.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(text, style: const TextStyle(color: C.sub, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
