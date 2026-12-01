import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/constants/app_artwork.dart';
import 'package:sarthi/widgets/role_selection_cards.dart';

import '../helpers/pump_sarthi.dart';

void main() {
  const traveller = Key('role-traveller');
  const caretaker = Key('role-caretaker');

  testWidgets('Traveller and Caretaker side by side with temporary icons', (
    tester,
  ) async {
    final taps = <String>[];
    await pumpSarthi(
      tester,
      RoleSelectionCards(
        onTraveller: () => taps.add('traveller'),
        onCaretaker: () => taps.add('caretaker'),
      ),
    );

    expect(
      tester.getSemantics(find.text('Traveller')),
      isSemantics(label: 'Traveller', isButton: true),
    );
    expect(
      tester.getSemantics(find.text('Caretaker')),
      isSemantics(label: 'Caretaker', isButton: true),
    );
    expect(find.byIcon(AppArtwork.traveller.placeholderIcon!), findsOneWidget);
    expect(find.byIcon(AppArtwork.caretaker.placeholderIcon!), findsOneWidget);
    expect(
      tester.getRect(find.byKey(traveller)).top,
      tester.getRect(find.byKey(caretaker)).top,
    );

    await tester.tap(find.byKey(traveller));
    await tester.tap(find.byKey(caretaker));
    expect(taps, ['traveller', 'caretaker']);
    await expectAccessibleGuidelines(tester);
  });

  testWidgets('Nepali labels fit at 320 dp and 2x text', (tester) async {
    await pumpSarthi(
      tester,
      RoleSelectionCards(onTraveller: () {}, onCaretaker: () {}),
      language: 'ne',
      size: narrowPhone,
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('यात्री'), findsOneWidget);
    expect(find.text('हेरचाहकर्ता'), findsOneWidget);
  });
}
