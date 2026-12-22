import 'package:flutter/material.dart' hide Interval;
import 'package:flutter/semantics.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/models/date/interval.dart';
import 'package:pass_emploi_app/pages/demarche/create_demarche_form_page.dart';
import 'package:pass_emploi_app/pages/mon_suivi_page.dart';
import 'package:pass_emploi_app/pages/user_action/create/create_user_action_form_page.dart';
import 'package:pass_emploi_app/presentation/mon_suivi/mon_suivi_view_model.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/onboarding/ft_ia_showcase.dart';

import '../dsl/app_state_dsl.dart';

void main() {
  for (final milo in [true, false]) {
    final form = milo ? CreateUserActionFormPage : CreateDemarcheFormPage;
    for (final (entry, offset) in [('Bouton de création', null), ('Hier', -1), ('Aujourd’hui', 0), ('Demain', 1)]) {
      testWidgets(
        '$entry ouvre $form',
        (tester) async {
          final state = milo ? givenState().loggedInMiloUser() : givenState().loggedInPoleEmploiUser();
          final now = DateTime.now();
          final interval = Interval(
            now.subtract(const Duration(days: 10)),
            now.add(const Duration(days: 14)),
          );
          await tester.pumpWidget(
            StoreProvider<AppState>(
              store: state.monSuivi(interval: interval).spyStore(),
              child: MaterialApp(
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                supportedLocales: const [Locale('fr', 'FR')],
                home: FtIaShowcaseWrapper(child: MonSuiviPage()),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final label = milo ? Strings.addAnAction : Strings.addADemarche;
          if (offset != null) {
            final date = MonSuiviDay.fromDateTime(DateTime(now.year, now.month, now.day + offset));
            if (offset < 0) {
              await tester.drag(find.byType(CustomScrollView), const Offset(0, 250));
              await tester.pumpAndSettle();
            }
            final day = find.text(date.number);
            final data = tester.getSemantics(day).getSemanticsData();
            expect(data.flagsCollection.isButton, isTrue);
            expect(data.hasAction(SemanticsAction.tap), isTrue);
            expect(data.label, contains(date.name));
            expect(data.label, contains(date.number));
            expect(data.label, contains(date.month));
            expect(data.label, contains(label));
            await tester.tap(day);
          } else {
            await tester.tap(find.text(label).hitTestable().first);
          }
          await tester.pumpAndSettle();
          expect(find.byType(form), findsOneWidget);
        },
      );
    }
  }
}
