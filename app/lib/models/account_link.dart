/// Where a caretaker–traveller link stands. Only [active] links give the
/// caretaker any access; a pending or declined link gives none.
enum LinkStatus { pending, active, declined }

/// A link between one traveller and one caretaker. It starts pending when
/// a caretaker enters the traveller's code, and becomes active only when
/// the traveller approves.
class AccountLink {
  const AccountLink({
    required this.id,
    required this.travellerId,
    required this.travellerName,
    required this.caretakerId,
    required this.caretakerName,
    required this.status,
    this.travellerPhone,
    this.caretakerPhone,
  });

  final String id;
  final String travellerId;
  final String travellerName;
  final String caretakerId;
  final String caretakerName;
  final LinkStatus status;

  /// The mobile number each person signed up with, when they used one;
  /// shown and dialled only to the other side of an active link (3H.2).
  final String? travellerPhone;
  final String? caretakerPhone;

  AccountLink withStatus(LinkStatus value) => AccountLink(
    id: id,
    travellerId: travellerId,
    travellerName: travellerName,
    caretakerId: caretakerId,
    caretakerName: caretakerName,
    status: value,
    travellerPhone: travellerPhone,
    caretakerPhone: caretakerPhone,
  );
}

/// A temporary, single-use code a traveller gives a caretaker (L03).
class LinkCode {
  const LinkCode({
    required this.code,
    required this.travellerId,
    required this.expiresAt,
  });

  /// Shown as "SAR-7K3M-P9Q2" (the backend format, D53: eight Crockford
  /// Base32 characters); entered with or without "SAR", spaces, dashes or
  /// capitals.
  final String code;
  final String travellerId;
  final DateTime expiresAt;

  /// How long a new code works.
  static const lifetime = Duration(minutes: 10);

  bool isExpired(DateTime now) => !now.isBefore(expiresAt);

  /// The characters a code is made of: Crockford Base32, which leaves out
  /// I, L, O and U so codes are easy to read aloud and type.
  static const alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

  /// "SAR-7K3M-P9Q2", "sar 7k3m p9q2" and "7K3MP9Q2" all become "7K3MP9Q2".
  static String normalize(String input) {
    final compact = input.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
    return compact.startsWith('SAR') ? compact.substring(3) : compact;
  }
}
