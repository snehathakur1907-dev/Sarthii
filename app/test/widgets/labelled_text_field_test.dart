import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/widgets/labelled_text_field.dart';

import '../helpers/pump_sarthi.dart';

void main() {
  EditableText editable(WidgetTester tester) =>
      tester.widget<EditableText>(find.byType(EditableText));

  testWidgets('label is visible and read with the field', (tester) async {
    await pumpSarthi(tester, const LabelledTextField(label: 'Email'));

    expect(find.text('Email'), findsOneWidget);
    expect(
      tester.getSemantics(find.byType(TextField)),
      isSemantics(label: 'Email', isTextField: true),
    );
    expect(find.byKey(const Key('password-visibility')), findsNothing);
    expect(editable(tester).obscureText, false);
  });

  testWidgets('password starts hidden and the toggle shows and hides it', (
    tester,
  ) async {
    await pumpSarthi(
      tester,
      const LabelledTextField(label: 'Password', isPassword: true),
    );
    final toggle = find.byKey(const Key('password-visibility'));

    expect(editable(tester).obscureText, true);
    expect(find.text('Show password'), findsOneWidget);
    expect(find.byIcon(Icons.visibility), findsOneWidget);
    expect(tester.getSize(toggle).height, greaterThanOrEqualTo(48));

    await tester.tap(toggle);
    await tester.pump();
    expect(editable(tester).obscureText, false);
    expect(find.text('Hide password'), findsOneWidget);
    expect(find.byIcon(Icons.visibility_off), findsOneWidget);

    await tester.tap(toggle);
    await tester.pump();
    expect(editable(tester).obscureText, true);
    await expectAccessibleGuidelines(tester);
  });

  testWidgets('error shows with an icon in a live region', (tester) async {
    await pumpSarthi(
      tester,
      const LabelledTextField(label: 'Email', errorText: 'Please check this.'),
    );
    expect(find.text('Please check this.'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Please check this.')),
      isSemantics(isLiveRegion: true),
    );
  });

  testWidgets('Nepali password field fits at 320 dp and 2x text', (
    tester,
  ) async {
    await pumpSarthi(
      tester,
      const LabelledTextField(
        label: 'पासवर्ड',
        isPassword: true,
        errorText: 'कृपया जाँचेर फेरि प्रयास गर्नुहोस्।',
      ),
      language: 'ne',
      size: narrowPhone,
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('पासवर्ड देखाउनुहोस्'), findsOneWidget);
  });
}
