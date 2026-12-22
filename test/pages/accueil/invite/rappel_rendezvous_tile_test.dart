import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pass_emploi_app/pages/accueil/invite/rappel_rendezvous_tile.dart';
import 'package:pass_emploi_app/ui/strings.dart';

import '../../../doubles/fixtures.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));
  testWidgets('annonce le rappel dans un seul bouton à 200 % sur petit écran', (tester) async {
    final rdv = mockRendezvous(date: DateTime(2030, 9, 25, 14, 30), title: 'Point mensuel', organism: 'Mission Locale');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: SizedBox(
              width: 288,
              child: SingleChildScrollView(child: RappelRendezvousTile((rendezvous: rdv, isSession: false))),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('14h30 · Mission Locale'), findsOneWidget);
    final button = find.bySemanticsLabel(RegExp(Strings.accueilRendezvousSection));
    expect(button, findsOneWidget);
    expect(
      tester.getSemantics(button),
      matchesSemantics(
        label: 'Ton prochain rendez-vous. Point mensuel. mercredi 25 septembre. 14 heures 30. Mission Locale',
        isButton: true,
        hasTapAction: true,
      ),
    );
  });
}
