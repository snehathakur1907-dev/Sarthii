/// Turns what a person types as "email or mobile number" into the form the
/// backend accepts (AUTH_API.md): a trimmed, lower-case email, or a
/// canonical E.164 mobile number. Prepared for the API adapter (3I.2C);
/// the server still validates (libphonenumber) and remains the authority.
sealed class NormalizedIdentifier {
  const NormalizedIdentifier();
}

final class EmailIdentifier extends NormalizedIdentifier {
  const EmailIdentifier(this.email);

  final String email;
}

final class MobileIdentifier extends NormalizedIdentifier {
  const MobileIdentifier(this.e164);

  /// For example `+9779812345678`.
  final String e164;
}

/// Not an email and not a mobile number the app can convert.
final class InvalidIdentifier extends NormalizedIdentifier {
  const InvalidIdentifier();
}

abstract final class IdentifierNormalizer {
  static const nepalCountryCode = '977';

  /// The backend's own email check (auth.validator.js).
  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final _e164 = RegExp(r'^\+[1-9][0-9]{1,14}$');

  /// Nepal mobile allocations accepted by the backend's libphonenumber
  /// metadata. A broad `96/97/98` check is not enough: for example `989…`
  /// is not currently a valid mobile prefix and the server rejects it.
  /// Local, 977, +977 and 00977 forms are accepted; harmless separators may
  /// appear between digits.
  static final _nepalMobile = RegExp(
    r'^(?:96[0-3]|97[0-2]|97[4-6]|98[0-2]|98[4-6]|988)[0-9]{7}$',
  );

  static NormalizedIdentifier normalize(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return const InvalidIdentifier();
    if (trimmed.contains('@')) {
      final email = trimmed.toLowerCase();
      return email.length <= 254 && _email.hasMatch(email)
          ? EmailIdentifier(email)
          : const InvalidIdentifier();
    }
    final compact = trimmed.replaceAll(RegExp(r'[\s\-().]'), '');
    final String candidate;
    if (compact.startsWith('+')) {
      candidate = compact;
    } else if (compact.startsWith('00')) {
      candidate = '+${compact.substring(2)}';
    } else if (_nepalMobile.hasMatch(compact)) {
      candidate = '+$nepalCountryCode$compact';
    } else if (compact.startsWith(nepalCountryCode) &&
        _nepalMobile.hasMatch(compact.substring(3))) {
      candidate = '+$compact';
    } else {
      return const InvalidIdentifier();
    }
    if (!_e164.hasMatch(candidate)) return const InvalidIdentifier();
    // A Nepali number must be a mobile number, not a landline.
    if (candidate.startsWith('+$nepalCountryCode') &&
        !_nepalMobile.hasMatch(candidate.substring(4))) {
      return const InvalidIdentifier();
    }
    return MobileIdentifier(candidate);
  }
}
