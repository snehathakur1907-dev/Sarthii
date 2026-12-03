import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:sarthi/mock/mock_account_link_service.dart';
import 'package:sarthi/models/linked_caretaker.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/providers/speech_controller.dart';
import 'package:sarthi/services/account_link_service.dart';
import 'package:sarthi/services/flutter_tts_speech_service.dart';
import 'package:sarthi/services/speech_service.dart';

import 'helpers/fake_speech_call.dart';

/// Stands in for the native engine; proves only the adapter's logic.
class _FakeTts extends FlutterTts {
  final languages = <String>{'en-US'};
  final calls = <String>[];
  bool throws = false;

  @override
  Future<dynamic> isLanguageAvailable(String language) async {
    if (throws) throw PlatformException(code: 'tts');
    return languages.contains(language);
  }

  @override
  Future<dynamic> isLanguageInstalled(String language) async =>
      languages.contains(language);

  @override
  Future<dynamic> setLanguage(String language) async =>
      calls.add('lang:$language');

  @override
  Future<dynamic> setSpeechRate(double rate) async => 1;

  @override
  Future<dynamic> speak(String text, {bool focus = false}) async {
    calls.add('speak:$text');
    return 1;
  }

  @override
  Future<dynamic> stop() async => calls.add('stop');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FlutterTtsSpeechService', () {
    test('speaks in the app language, after stopping', () async {
      final tts = _FakeTts();
      final service = FlutterTtsSpeechService(tts);
      expect(
        await service.speak('Hello', languageCode: 'en'),
        SpeechResult.started,
      );
      expect(tts.calls, ['stop', 'lang:en-US', 'speak:Hello']);
    });

    test('a missing voice is reported, not spoken', () async {
      final tts = _FakeTts();
      expect(
        await FlutterTtsSpeechService(tts).speak('नमस्ते', languageCode: 'ne'),
        SpeechResult.languageUnavailable,
      );
      expect(tts.calls.where((c) => c.startsWith('speak')), isEmpty);
      tts.languages.add('ne-NP');
      expect(
        await FlutterTtsSpeechService(tts).speak('नमस्ते', languageCode: 'ne'),
        SpeechResult.started,
      );
    });

    test('engine errors are reported as failed', () async {
      final tts = _FakeTts()..throws = true;
      expect(
        await FlutterTtsSpeechService(tts).speak('Hi', languageCode: 'en'),
        SpeechResult.failed,
      );
    });
  });

  test('SpeechController: one speech, stopped or finished', () async {
    final fake = FakeSpeechService();
    final speech = SpeechController(fake);
    expect(await speech.speak('One', 'en'), SpeechResult.started);
    expect(speech.speaking, isTrue);
    fake.finish();
    expect(speech.speaking, isFalse);
    await speech.speak('Two', 'en');
    await speech.stop();
    expect((speech.speaking, fake.stops), (false, 1));
    fake.unavailable.add('ne');
    expect(await speech.speak('Three', 'ne'), SpeechResult.languageUnavailable);
    expect(speech.speaking, isFalse);
  });

  group('contact numbers come only from active links', () {
    const traveller = SignedInAccount(
      id: 't1',
      role: UserRole.traveller,
      name: 'Asha',
      identifier: '98-0000-1234',
    );
    const carer = SignedInAccount(
      id: 'c1',
      role: UserRole.caretaker,
      name: 'Carer',
      identifier: '9800005678',
    );
    const emailCarer = SignedInAccount(
      id: 'c2',
      role: UserRole.caretaker,
      name: 'Mail',
      identifier: 'carer@example.com',
    );

    Future<void> link(
      MockAccountLinkService links,
      SignedInAccount caretaker,
    ) async {
      final code =
          ((await links.createCode(traveller)) as LinkCodeCreated).code.code;
      final request = await links.requestLink(
        caretaker: caretaker,
        code: code,
      ) as LinkRequestSent;
      await links.approve(traveller: traveller, linkId: request.link.id);
    }

    test('mobile sign-ups give numbers both ways; email gives none', () async {
      final links = MockAccountLinkService();
      // Pending: no number yet.
      final code =
          ((await links.createCode(traveller)) as LinkCodeCreated).code.code;
      await links.requestLink(caretaker: carer, code: code);
      expect(
        await links.contactFor(account: carer, otherId: 't1'),
        isA<ContactNotLinked>(),
      );
      final pending = (await links.pendingForTraveller('t1')).single;
      await links.approve(traveller: traveller, linkId: pending.id);

      expect(
        (await links.contactFor(
          account: traveller,
          otherId: 'c1',
        ) as ContactNumber).phoneNumber,
        '9800005678',
      );
      expect(
        (await links.contactFor(
          account: carer,
          otherId: 't1',
        ) as ContactNumber).phoneNumber,
        '9800001234',
      );
      await link(links, emailCarer);
      expect(
        await links.contactFor(account: traveller, otherId: 'c2'),
        isA<ContactNoNumber>(),
      );
    });

    test('strangers and removed links get nothing', () async {
      final links = MockAccountLinkService.byTraveller(
        const {
          't1': [LinkedCaretaker(id: 'c1', name: 'Carer')],
        },
        phones: const {'c1': '9800005678', 't1': '9800001234'},
      );
      const stranger = SignedInAccount(
        id: 'c9',
        role: UserRole.caretaker,
        name: 'X',
      );
      expect(
        await links.contactFor(account: stranger, otherId: 't1'),
        isA<ContactNotLinked>(),
      );
      links.removeLink('c1', 't1');
      expect(
        await links.contactFor(account: traveller, otherId: 'c1'),
        isA<ContactNotLinked>(),
      );
    });
  });
}
