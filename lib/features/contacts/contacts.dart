import 'package:flutter/material.dart';
import 'package:safe_circle_app/core/formatters.dart';
import 'package:safe_circle_app/widgets/app_card.dart';
import 'package:safe_circle_app/widgets/gradient_button.dart';
import '../../models/models.dart';
import '../../services/services.dart';
import '../../core/theme.dart';

class ContactsPage extends StatefulWidget {
  const ContactsPage({super.key});

  @override
  State<ContactsPage> createState() => _ContactsPageState();
}

class _ContactsPageState extends State<ContactsPage> {
  List<Contact> _contacts = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final c = await ContactService.getContacts();
    if (!mounted) return;
    setState(() {
      _contacts = c;
      _loaded = true;
    });
  }

  Future<void> _add() async {
    final c = await showModalBottomSheet<Contact>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const AddContactSheet(),
    );
    if (c == null) return;
    try {
      await ContactService.addContact(c);
      await _load();
    } catch (_) {
      _showError(
        'Could not save the contact. Check your internet and try again.',
      );
    }
  }

  Future<void> _remove(int i) async {
    try {
      await ContactService.deleteContact(_contacts[i].id);
      await _load();
    } catch (_) {
      _showError('Could not delete the contact. Try again.');
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const Center(child: CircularProgressIndicator());

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        const Text(
          'Your circle',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: C.ink,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'People who are told when you travel, arrive, or need help.',
          style: TextStyle(color: C.sub),
        ),
        const SizedBox(height: 16),
        GradientButton(
          text: 'Add someone',
          icon: Icons.person_add_alt_1_rounded,
          onTap: _add,
        ),
        const SizedBox(height: 16),
        if (_contacts.isEmpty)
          const AppCard(
            padding: EdgeInsets.all(28),
            child: Column(
              children: [
                Icon(Icons.groups_rounded, size: 48, color: C.ink2),
                SizedBox(height: 12),
                Text(
                  'No one here yet',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: C.ink,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Add family or friends who should know when you travel.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: C.sub),
                ),
              ],
            ),
          )
        else
          for (int i = 0; i < _contacts.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: C.ink2.withValues(alpha: 0.12),
                      child: Text(
                        initials(_contacts[i].name),
                        style: const TextStyle(
                          color: C.ink2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _contacts[i].name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              color: C.ink,
                            ),
                          ),
                          Text(
                            _contacts[i].phone,
                            style: const TextStyle(color: C.sub),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: C.sos,
                      ),
                      onPressed: () => _remove(i),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

class AddContactSheet extends StatefulWidget {
  const AddContactSheet({super.key});

  @override
  State<AddContactSheet> createState() => _AddContactSheetState();
}

class _AddContactSheetState extends State<AddContactSheet> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Add to your circle',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: C.ink,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Name',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone number',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              validator: (v) {
                final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                return digits.length < 10
                    ? 'Enter a 10 digit phone number'
                    : null;
              },
            ),
            const SizedBox(height: 20),
            GradientButton(
              text: 'Save',
              onTap: () {
                if (_form.currentState!.validate()) {
                  Navigator.of(
                    context,
                  ).pop(Contact(_name.text.trim(), _phone.text.trim()));
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
