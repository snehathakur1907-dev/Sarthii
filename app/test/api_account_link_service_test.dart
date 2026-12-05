import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/config/app_config.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/services/account_link_service.dart';
import 'package:sarthi/services/api_account_link_service.dart';
import 'package:sarthi/services/api_client.dart';

class _LinkClient extends ApiClient {
  _LinkClient()
    : super(
        AppConfig(
          apiBaseUrl: 'http://localhost:3000',
          isProduction: false,
          mode: AppMode.development,
        ),
      );

  Map<String, dynamic>? reply;
  ApiFailure? failure;
  final paths = <String>[];

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, Object>? query,
    bool authenticated = true,
  }) async {
    paths.add(path);
    if (failure case final value?) throw value;
    return reply ?? (throw StateError('Missing reply'));
  }
}

const traveller = SignedInAccount(
  id: '5',
  role: UserRole.traveller,
  name: 'Traveller',
);
const caretaker = SignedInAccount(
  id: '9',
  role: UserRole.caretaker,
  name: 'Caretaker',
);

void main() {
  test(
    'linked caretaker contact maps a saved number and no-number state',
    () async {
      final client = _LinkClient()
        ..reply = {
          'contact': {'phoneNumber': '+9779898000000'},
        };
      final service = ApiAccountLinkService(client);

      final available = await service.contactFor(
        account: traveller,
        otherId: '9',
      );
      expect(available, isA<ContactNumber>());
      expect((available as ContactNumber).phoneNumber, '+9779898000000');
      expect(client.paths, ['/api/links/9/contact']);

      client.reply = {
        'contact': {'phoneNumber': null},
      };
      expect(
        await service.contactFor(account: traveller, otherId: '9'),
        isA<ContactNoNumber>(),
      );
    },
  );

  test(
    'contact lookup preserves role and link authorization outcomes',
    () async {
      final client = _LinkClient();
      final service = ApiAccountLinkService(client);

      expect(
        await service.contactFor(account: caretaker, otherId: '5'),
        isA<ContactNoNumber>(),
      );
      expect(client.paths, isEmpty);

      client.failure = const ApiFailure(
        ApiErrorKind.notFound,
        code: 'LINK_NOT_FOUND',
      );
      expect(
        await service.contactFor(account: traveller, otherId: '9'),
        isA<ContactNotLinked>(),
      );

      client.failure = const ApiFailure(ApiErrorKind.serviceFailed);
      expect(
        await service.contactFor(account: traveller, otherId: '9'),
        isA<ContactUnavailable>(),
      );
    },
  );
}
