import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/constants/app_artwork.dart';
import 'package:sarthi/theme/app_spacing.dart';
import 'package:sarthi/widgets/illustration_panel.dart';

import '../helpers/pump_sarthi.dart';

void main() {
  const approved = {
    AppArtwork.place,
    AppArtwork.bus,
    AppArtwork.done,
    AppArtwork.help,
  };

  test('only confirmed artwork has an asset; none is a pending file', () {
    for (final artwork in AppArtwork.values) {
      expect(artwork.isOriginalArtwork, approved.contains(artwork));
      final path = artwork.assetPath;
      if (path == null) {
        expect(artwork.placeholderIcon, isNotNull);
        continue;
      }
      expect(path, startsWith('assets/images/artwork_'));
      expect(path, isNot(contains('pending')));
      final file = path.split('/').last;
      for (final variant in [
        path,
        'assets/images/2.0x/$file',
        'assets/images/3.0x/$file',
      ]) {
        expect(File(variant).existsSync(), true, reason: variant);
      }
    }
  });

  test('approved artwork is registered in pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final artwork in approved) {
      expect(pubspec, contains('- ${artwork.assetPath}'));
    }
  });

  for (final artwork in approved) {
    testWidgets('${artwork.name} loads at 140 dp in a 190 dp panel', (
      tester,
    ) async {
      await pumpSarthi(tester, IllustrationPanel(artwork: artwork));
      final image = find.byType(Image);
      await tester.runAsync(
        () => precacheImage(
          tester.widget<Image>(image).image,
          tester.element(image),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(image), const Size.square(140));
      expect(
        tester.getSize(find.byType(IllustrationPanel)).height,
        greaterThanOrEqualTo(AppSpacing.illustrationPanelHeight),
      );
    });
  }

  testWidgets('pending artwork shows a temporary icon, not a file', (
    tester,
  ) async {
    await pumpSarthi(tester, const IllustrationPanel(artwork: AppArtwork.home));
    expect(find.byType(Image), findsNothing);
    expect(find.byIcon(AppArtwork.home.placeholderIcon!), findsOneWidget);
    expect(find.bySemanticsLabel('Home'), findsOneWidget);
  });

  testWidgets('labelled in both languages; decorative has no label', (
    tester,
  ) async {
    await pumpSarthi(tester, const IllustrationPanel(artwork: AppArtwork.bus));
    expect(
      tester.getSemantics(find.byType(IllustrationPanel)),
      isSemantics(label: 'Blue microbus', isImage: true),
    );

    await pumpSarthi(
      tester,
      const IllustrationPanel(artwork: AppArtwork.bus),
      language: 'ne',
    );
    expect(find.bySemanticsLabel('निलो माइक्रोबस'), findsOneWidget);

    await pumpSarthi(
      tester,
      const IllustrationPanel(artwork: AppArtwork.bus, decorative: true),
    );
    expect(find.bySemanticsLabel('Blue microbus'), findsNothing);
  });

  testWidgets('artwork scales down on a very narrow panel', (tester) async {
    await pumpSarthi(
      tester,
      const SizedBox(
        width: 100,
        child: IllustrationPanel(artwork: AppArtwork.done),
      ),
    );
    expect(tester.takeException(), isNull);
    // FittedBox scales by transform, so measure the painted rectangle.
    expect(tester.getRect(find.byType(Image)).width, lessThan(140));
  });
}
