import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/constants/app_artwork.dart';
import 'package:sarthi/theme/app_spacing.dart';
import 'package:sarthi/widgets/picture_card.dart';
import 'package:sarthi/widgets/picture_card_grid.dart';

import '../helpers/pump_sarthi.dart';

void main() {
  PictureCard card(String label, AppArtwork artwork, [VoidCallback? onTap]) =>
      PictureCard(
        key: ValueKey(label),
        artwork: artwork,
        label: label,
        onTap: onTap ?? () {},
      );

  testWidgets('one button named by its label, at least 180 dp high', (
    tester,
  ) async {
    var taps = 0;
    await pumpSarthi(tester, card('Home', AppArtwork.place, () => taps++));

    expect(find.text('Home'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Home')),
      isSemantics(label: 'Home', isButton: true),
    );
    // The picture is decorative: its own description is not announced.
    expect(find.bySemanticsLabel('Map pin'), findsNothing);
    expect(
      tester.getSize(find.byType(PictureCard)).height,
      greaterThanOrEqualTo(AppSpacing.pictureCardMinHeight),
    );
    await tester.tap(find.byType(PictureCard));
    expect(taps, 1);
    await expectAccessibleGuidelines(tester);
  });

  testWidgets('unconfirmed artwork shows its temporary icon', (tester) async {
    await pumpSarthi(tester, card('Market', AppArtwork.market));
    expect(find.byType(Image), findsNothing);
    expect(find.byIcon(AppArtwork.market.placeholderIcon!), findsOneWidget);
  });

  testWidgets('grid puts two equal cards per row on the Figma frame', (
    tester,
  ) async {
    await pumpSarthi(
      tester,
      PictureCardGrid(
        cards: [
          card('Home', AppArtwork.home),
          card('Work / Centre', AppArtwork.centre),
          card('Market', AppArtwork.market),
        ],
      ),
    );
    final home = tester.getRect(find.byKey(const ValueKey('Home')));
    final centre = tester.getRect(find.byKey(const ValueKey('Work / Centre')));
    final market = tester.getRect(find.byKey(const ValueKey('Market')));

    expect(home.width, closeTo(184, 0.01));
    expect(centre.top, home.top);
    expect(centre.height, home.height);
    expect(centre.left - home.right, closeTo(PictureCardGrid.gap, 0.01));
    // An odd last card keeps half width rather than stretching.
    expect(market.top, greaterThan(home.bottom));
    expect(market.width, closeTo(184, 0.01));
    await expectAccessibleGuidelines(tester);
  });

  testWidgets('English grid uses one column at 320 dp and 2x text', (
    tester,
  ) async {
    await pumpSarthi(
      tester,
      PictureCardGrid(
        cards: [
          card('Home', AppArtwork.home),
          card('Work / Centre', AppArtwork.centre),
        ],
      ),
      size: narrowPhone,
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    final first = tester.getRect(find.byKey(const ValueKey('Home')));
    final second = tester.getRect(find.byKey(const ValueKey('Work / Centre')));
    expect(second.top, greaterThan(first.bottom));
    expect(first.width, closeTo(second.width, 0.01));
  });

  testWidgets('Nepali grid keeps whole words and stays on screen at 2x', (
    tester,
  ) async {
    await pumpSarthi(
      tester,
      PictureCardGrid(
        cards: [
          card('घर', AppArtwork.home),
          card('काम / केन्द्र', AppArtwork.centre),
        ],
      ),
      language: 'ne',
      size: narrowPhone,
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    for (final label in ['घर', 'काम / केन्द्र']) {
      final rect = tester.getRect(find.byKey(ValueKey(label)));
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(narrowPhone.width));
      // No word is wider than its card's text area.
      final text = tester.getRect(find.text(label));
      expect(text.width, lessThanOrEqualTo(rect.width));
    }
  });

  testWidgets('a selected card has a tick, a thick border and says so', (
    tester,
  ) async {
    await pumpSarthi(
      tester,
      PictureCard(
        artwork: AppArtwork.place,
        label: 'Other place',
        selected: true,
        onTap: () {},
      ),
    );
    expect(find.byKey(const Key('picture-card-selected')), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Other place')),
      isSemantics(label: 'Other place', isButton: true, isSelected: true),
    );
    await expectAccessibleGuidelines(tester);
  });

  testWidgets('an unselected choice has no tick', (tester) async {
    await pumpSarthi(
      tester,
      PictureCard(
        artwork: AppArtwork.place,
        label: 'Other place',
        selected: false,
        onTap: () {},
      ),
    );
    expect(find.byKey(const Key('picture-card-selected')), findsNothing);
  });
}
