import '../l10n/strings.dart';
/// Validation functions for forms. Each returns an error message or null if OK.
class Validators {
  Validators._();

  static String? required(String? v, [String field = 'This field']) {
    if (v == null || v.trim().isEmpty) {
      return t('{field} is required', {'field': t(field)});
    }
    return null;
  }

  static String? name(String? v) {
    final r = required(v, t('Name'));
    if (r != null) return r;
    if (v!.trim().length < 2) return t('Name must be at least 2 letters');
    return null;
  }

  /// New name of a trip: not empty and not too long for the cards.
  static String? tripName(String? v) {
    final r = required(v, 'Trip name');
    if (r != null) return r;
    if (v!.trim().length > 40) return t('Use at most 40 characters');
    return null;
  }

  static String? email(String? v) {
    final r = required(v, t('Email'));
    if (r != null) return r;
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v!.trim());
    return ok ? null : t('Enter a valid email, like name@mail.com');
  }

  static String? password(String? v) {
    final r = required(v, t('Password'));
    if (r != null) return r;
    if (v!.length < 6) return t('Password must be at least 6 characters');
    return null;
  }

  /// Time in 24h format: 09:00, 16:30
  static String? time(String? v) {
    final r = required(v, t('Time'));
    if (r != null) return r;
    final ok = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(v!.trim());
    return ok ? null : t('Use HH:MM, like 14:30');
  }

  static String? cost(String? v) {
    final r = required(v, t('Cost'));
    if (r != null) return r;
    final n = double.tryParse(v!.trim());
    if (n == null) return t('Enter a number');
    if (n < 0) return t('Cost can\'t be negative');
    if (n > 1000000) return t('That looks too high');
    return null;
  }

  static String? duration(String? v) {
    final r = required(v, t('Duration'));
    if (r != null) return r;
    final n = double.tryParse(v!.trim());
    if (n == null || n <= 0) return t('Enter hours, like 1.5');
    if (n > 24) return t('Max 24 hours');
    return null;
  }
}
