import '../models/account_link.dart';
import '../models/linked_caretaker.dart';
import '../models/linked_traveller.dart';
import '../models/signed_in_account.dart';
import '../models/user_role.dart';
import 'account_link_service.dart';
import 'api_client.dart';

class ApiAccountLinkService implements AccountLinkService {
  ApiAccountLinkService(this._client);

  final ApiClient _client;
  LinkCode? _currentCode;

  @override
  bool get isLocalOnly => false;

  @override
  Future<LinkCodeResult> createCode(SignedInAccount traveller) async {
    if (traveller.role != UserRole.traveller) return const LinkCodeNotAllowed();
    try {
      final reply = await _client.post('/api/links/codes', body: const {});
      final value = reply['linkCode'];
      if (value is! Map ||
          value['code'] is! String ||
          value['expiresAt'] is! String) {
        throw const ApiFailure(ApiErrorKind.serviceFailed);
      }
      final expiresAt = DateTime.tryParse(value['expiresAt'] as String);
      if (expiresAt == null) throw const ApiFailure(ApiErrorKind.serviceFailed);
      final code = LinkCode(
        code: value['code'] as String,
        travellerId: traveller.id,
        expiresAt: expiresAt,
      );
      _currentCode = code;
      return LinkCodeCreated(code);
    } on ApiFailure catch (failure) {
      if (failure.code == 'LINK_CODE_GENERATION_RATE_LIMITED' ||
          failure.kind == ApiErrorKind.rateLimited) {
        return const LinkCodeRateLimited();
      }
      if (failure.kind == ApiErrorKind.forbidden) {
        return const LinkCodeNotAllowed();
      }
      return const LinkCodeUnavailable();
    }
  }

  @override
  Future<LinkCode?> currentCode(String travellerId) async {
    final code = _currentCode;
    return code?.travellerId == travellerId ? code : null;
  }

  @override
  Future<LinkRequestResult> requestLink({
    required SignedInAccount caretaker,
    required String code,
  }) async {
    if (caretaker.role != UserRole.caretaker) {
      return const LinkRequestNotAllowed();
    }
    try {
      final reply = await _client.post(
        '/api/links/requests',
        body: {'code': code},
      );
      final request = reply['linkRequest'];
      if (request is! Map ||
          request['id'] is! String ||
          request['traveller'] is! Map) {
        throw const ApiFailure(ApiErrorKind.serviceFailed);
      }
      final traveller = request['traveller'] as Map;
      return LinkRequestSent(
        AccountLink(
          id: request['id'] as String,
          travellerId: _string(traveller['id']),
          travellerName: _string(traveller['displayName']),
          caretakerId: caretaker.id,
          caretakerName: caretaker.name,
          status: LinkStatus.pending,
        ),
      );
    } on ApiFailure catch (failure) {
      return switch (failure.code) {
        'LINK_CODE_INVALID' => const LinkCodeInvalid(),
        'LINK_REQUEST_ALREADY_PENDING' => const LinkAlreadyPending(''),
        'LINK_ALREADY_ACTIVE' => const LinkAlreadyActive(''),
        'LINK_CODE_SUBMISSION_RATE_LIMITED' => const LinkRequestRateLimited(),
        _ when failure.kind == ApiErrorKind.rateLimited =>
          const LinkRequestRateLimited(),
        _ when failure.kind == ApiErrorKind.forbidden =>
          const LinkRequestNotAllowed(),
        _ => const LinkRequestUnavailable(),
      };
    }
  }

  @override
  Future<List<AccountLink>> pendingForTraveller(String travellerId) async =>
      _pending(travellerId: travellerId);

  @override
  Future<List<AccountLink>> requestsFromCaretaker(String caretakerId) async =>
      _pending(caretakerId: caretakerId);

  Future<List<AccountLink>> _pending({
    String? travellerId,
    String? caretakerId,
  }) async {
    final items = await _allPages('/api/links/requests/pending');
    return items
        .map((item) {
          final other = _map(item['otherAccount']);
          if (travellerId != null) {
            return AccountLink(
              id: _string(item['id']),
              travellerId: travellerId,
              travellerName: '',
              caretakerId: _string(other['id']),
              caretakerName: _string(other['displayName']),
              status: LinkStatus.pending,
            );
          }
          return AccountLink(
            id: _string(item['id']),
            travellerId: _string(other['id']),
            travellerName: _string(other['displayName']),
            caretakerId: caretakerId!,
            caretakerName: '',
            status: LinkStatus.pending,
          );
        })
        .toList(growable: false);
  }

  @override
  Future<LinkDecisionResult> approve({
    required SignedInAccount traveller,
    required String linkId,
  }) async => _decide(traveller, linkId, 'approve', LinkStatus.active);

  @override
  Future<LinkDecisionResult> decline({
    required SignedInAccount traveller,
    required String linkId,
  }) async => _decide(traveller, linkId, 'decline', LinkStatus.declined);

  @override
  Future<LinkDecisionResult> cancelRequest({
    required SignedInAccount caretaker,
    required String requestId,
  }) async {
    try {
      await _client.post(
        '/api/links/requests/$requestId/cancel',
        body: const {},
      );
      return LinkDeclined(
        AccountLink(
          id: requestId,
          travellerId: '',
          travellerName: '',
          caretakerId: caretaker.id,
          caretakerName: caretaker.name,
          status: LinkStatus.declined,
        ),
      );
    } on ApiFailure catch (failure) {
      if (failure.code == 'LINK_REQUEST_NOT_FOUND' ||
          failure.code == 'LINK_REQUEST_NOT_PENDING') {
        return const LinkDecisionNotPending();
      }
      return const LinkDecisionUnavailable();
    }
  }

  Future<LinkDecisionResult> _decide(
    SignedInAccount traveller,
    String requestId,
    String action,
    LinkStatus status,
  ) async {
    try {
      final reply = await _client.post(
        '/api/links/requests/$requestId/$action',
        body: const {},
      );
      final item = reply[action == 'approve' ? 'link' : 'linkRequest'];
      if (item is! Map) throw const ApiFailure(ApiErrorKind.serviceFailed);
      final caretakerValue = item['caretaker'];
      final caretaker = caretakerValue is Map
          ? caretakerValue
          : const <String, Object?>{};
      final link = AccountLink(
        id: _string(item['id']),
        travellerId: traveller.id,
        travellerName: traveller.name,
        caretakerId: caretaker['id'] is String ? caretaker['id'] as String : '',
        caretakerName: caretaker['displayName'] is String
            ? caretaker['displayName'] as String
            : '',
        status: status,
      );
      return status == LinkStatus.active
          ? LinkApproved(link)
          : LinkDeclined(link);
    } on ApiFailure catch (failure) {
      if (failure.code == 'LINK_REQUEST_NOT_FOUND' ||
          failure.code == 'LINK_REQUEST_NOT_PENDING') {
        return const LinkDecisionNotPending();
      }
      return const LinkDecisionUnavailable();
    }
  }

  @override
  Future<List<LinkedCaretaker>> linkedCaretakers(String travellerId) async {
    final links = await _activeLinks();
    return links
        .where((item) => item.role == UserRole.caretaker)
        .map((item) => LinkedCaretaker(id: item.id, name: item.name))
        .toList(growable: false);
  }

  @override
  Future<List<LinkedTraveller>> linkedTravellers(String caretakerId) async {
    final links = await _activeLinks();
    return links
        .where((item) => item.role == UserRole.traveller)
        .map((item) => LinkedTraveller(id: item.id, name: item.name))
        .toList(growable: false);
  }

  Future<List<({String linkId, String id, String name, UserRole role})>>
  _activeLinks() async {
    final items = await _allPages('/api/links');
    return items
        .map((item) {
          final other = _map(item['otherAccount']);
          final roleName = _string(other['role']);
          final role = UserRole.values
              .where((value) => value.name == roleName)
              .firstOrNull;
          if (role == null) throw const ApiFailure(ApiErrorKind.serviceFailed);
          return (
            linkId: _string(item['id']),
            id: _string(other['id']),
            name: _string(other['displayName']),
            role: role,
          );
        })
        .toList(growable: false);
  }

  @override
  Future<UnlinkResult> unlink({
    required SignedInAccount account,
    required String otherId,
  }) async {
    try {
      final links = await _activeLinks();
      final target = links.where((item) => item.id == otherId).firstOrNull;
      if (target == null) return const UnlinkNotLinked();
      await _client.post('/api/links/${target.linkId}/unlink', body: const {});
      return Unlinked(
        AccountLink(
          id: target.linkId,
          travellerId: account.role == UserRole.traveller
              ? account.id
              : target.id,
          travellerName: account.role == UserRole.traveller
              ? account.name
              : target.name,
          caretakerId: account.role == UserRole.caretaker
              ? account.id
              : target.id,
          caretakerName: account.role == UserRole.caretaker
              ? account.name
              : target.name,
          status: LinkStatus.declined,
        ),
      );
    } on ApiFailure catch (failure) {
      if (failure.code == 'LINK_NOT_FOUND' ||
          failure.code == 'LINK_NOT_ACTIVE') {
        return const UnlinkNotLinked();
      }
      return const UnlinkUnavailable();
    }
  }

  @override
  Future<ContactResult> contactFor({
    required SignedInAccount account,
    required String otherId,
  }) async {
    if (account.role != UserRole.traveller) return const ContactNoNumber();
    try {
      final reply = await _client.get('/api/links/$otherId/contact');
      final contact = _map(reply['contact']);
      final number = contact['phoneNumber'];
      if (number == null) return const ContactNoNumber();
      if (number is! String || number.trim().isEmpty) {
        return const ContactUnavailable();
      }
      return ContactNumber(number);
    } on ApiFailure catch (failure) {
      if (failure.code == 'LINK_NOT_FOUND') return const ContactNotLinked();
      return const ContactUnavailable();
    }
  }

  Future<List<Map>> _allPages(String path) async {
    final all = <Map>[];
    String? cursor;
    do {
      final reply = await _client.get(
        path,
        query: {'limit': 50, 'afterId': ?cursor},
      );
      final items = reply['items'];
      if (items is! List || items.any((item) => item is! Map)) {
        throw const ApiFailure(ApiErrorKind.serviceFailed);
      }
      all.addAll(items.cast<Map>());
      final next = reply['nextAfterId'];
      if (next != null && next is! String) {
        throw const ApiFailure(ApiErrorKind.serviceFailed);
      }
      cursor = next as String?;
    } while (cursor != null);
    return all;
  }

  static Map _map(Object? value) {
    if (value is! Map) throw const ApiFailure(ApiErrorKind.serviceFailed);
    return value;
  }

  static String _string(Object? value) {
    if (value is! String || value.isEmpty) {
      throw const ApiFailure(ApiErrorKind.serviceFailed);
    }
    return value;
  }
}
