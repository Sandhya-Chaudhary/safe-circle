String? validateEmail(String? v) {
  final e = (v ?? '').trim();
  if (e.isEmpty) return 'Enter your email address';
  final ok = RegExp(r'^[\w.+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$').hasMatch(e);
  if (!ok) return 'Enter a valid email, like name@example.com';
  return null;
}
// Password rules used when creating an account.
String? validatePassword(String? v) {
  final p = v ?? '';
  if (p.isEmpty) return 'Enter a password';
  if (p.length < 8) return 'Use at least 8 characters';
  if (!RegExp(r'[A-Z]').hasMatch(p)) return 'Add an uppercase letter (A-Z)';
  if (!RegExp(r'[a-z]').hasMatch(p)) return 'Add a lowercase letter (a-z)';
  if (!RegExp(r'[0-9]').hasMatch(p)) return 'Add a number (0-9)';
  if (!RegExp(r'[^A-Za-z0-9\s]').hasMatch(p)) return 'Add a special character like ! @ # %';
  return null;
}
