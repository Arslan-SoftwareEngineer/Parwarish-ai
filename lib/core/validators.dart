/// Form validation shared by every screen. Each returns null when valid.
class Validators {
  static String? required(String? v, [String field = 'This field']) =>
      (v == null || v.trim().isEmpty) ? '$field is required' : null;

  static String? name(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Name is required';
    if (t.length < 2) return 'Name is too short';
    if (t.length > 60) return 'Name is too long';
    if (RegExp(r'[0-9<>{}@#$%^*=+]').hasMatch(t)) return 'Use letters only';
    return null;
  }

  static String? email(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Email is required';
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$').hasMatch(t) ? null : 'Please enter a valid email address';
  }

  /// Often the first ones tried by someone guessing.
  static const _common = {'password', 'passw0rd', 'qwerty', 'abcd', 'abc', 'pakistan', 'iloveyou', 'admin', 'welcome', 'parwarish', 'letmein'};

  /// Rules for new passwords only; sign-in must accept older ones.
  static String? newPassword(String? v, {String? email}) {
    final t = v ?? '';
    if (t.length < 8) return 'Use at least 8 characters';
    if (t.length > 128) return 'Use fewer than 128 characters';
    if (!RegExp(r'[A-Za-z]').hasMatch(t) || !RegExp(r'\d').hasMatch(t)) return 'Include a letter and a number';
    final bare = t.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
    if (_common.contains(bare) || _common.contains(t.toLowerCase().replaceAll(RegExp(r'\d+$'), ''))) return 'This password is too easy to guess';
    final own = (email ?? '').split('@').first.toLowerCase();
    if (own.length >= 4 && t.toLowerCase().contains(own)) return 'Do not use your email in your password';
    return null;
  }

  /// 0 (unusable) to 3 (strong), for the meter under a new password.
  static int passwordStrength(String v, {String? email}) {
    if (newPassword(v, email: email) != null) return 0;
    final mixed = RegExp(r'[a-z]').hasMatch(v) && RegExp(r'[A-Z]').hasMatch(v);
    final symbol = RegExp(r'[^A-Za-z0-9]').hasMatch(v);
    final extra = (v.length >= 12 ? 1 : 0) + (mixed ? 1 : 0) + (symbol ? 1 : 0);
    return extra >= 2 ? 3 : 1 + extra;
  }

  /// Pakistani mobile numbers: 03XXXXXXXXX or +923XXXXXXXXX.
  static String? phone(String? v) {
    final t = (v ?? '').replaceAll(RegExp(r'[\s-]'), '');
    if (t.isEmpty) return 'Phone number is required';
    return RegExp(r'^(\+92|0)3\d{9}$').hasMatch(t) ? null : 'Use a number like 03001234567';
  }

  static String? registrationNo(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Registration number is required';
    return RegExp(r'^[A-Za-z0-9][A-Za-z0-9\-/ ]{3,29}$').hasMatch(t) ? null : 'Enter the number as printed on your certificate';
  }

  static String? pin(String? v) {
    final t = v ?? '';
    if (!RegExp(r'^\d{4}$').hasMatch(t)) return 'Enter 4 digits';
    if (RegExp(r'^(\d)\1{3}$').hasMatch(t) || t == '1234') return 'Choose a PIN that is harder to guess';
    return null;
  }

  /// Children supported by the app are 2 to 12 years old.
  static String? childBirthDate(DateTime? dob, DateTime now) {
    if (dob == null) return 'Choose the date of birth';
    final years = ageInYears(dob, now);
    if (dob.isAfter(now) || years < 2 || years > 12) return 'The child should be between 2 and 12 years old';
    return null;
  }

  static int ageInYears(DateTime dob, DateTime now) =>
      now.year - dob.year - ((now.month < dob.month || (now.month == dob.month && now.day < dob.day)) ? 1 : 0);
}
