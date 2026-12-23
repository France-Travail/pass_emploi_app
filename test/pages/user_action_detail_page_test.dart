import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/models/user_action.dart';
import 'package:pass_emploi_app/pages/user_action/user_action_detail_page.dart';
import 'package:pass_emploi_app/presentation/user_action/user_action_state_source.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';

import '../doubles/fixtures.dart';
import '../dsl/app_state_dsl.dart';

void main() {
  for (final (brand, state, qualified, status) in [
    ('CEJ', givenState(), false, UserActionStatus.IN_PROGRESS),
    ('CEJ', givenState(), false, UserActionStatus.DONE),
    ('CEJ', givenState(), true, UserActionStatus.DONE),
    ('BRSA', givenPassEmploiState(), false, UserActionStatus.IN_PROGRESS),
  ]) {
    testWidgets(
      '$brand - Gérer mon action ouvre les options autorisées ($status, qualifiée = $qualified)',
      (tester) async {
        tester.view.physicalSize = const Size(320, 480);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final action = mockUserAction(
          id: '42',
          status: status,
          content: 'Relancer ma candidature',
          qualificationStatus: qualified
              ? UserActionQualificationStatus.QUALIFIEE
              : UserActionQualificationStatus.A_QUALIFIER,
        );
        final store = state.monSuivi(monSuivi: mockMonSuivi(actions: [action])).store();
        await tester.pumpWidget(
          StoreProvider<AppState>(
            store: store,
            child: MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
                child: child!,
              ),
              home: const Scaffold(),
            ),
          ),
        );
        UserActionDetailPage.show(
          tester.element(find.byType(Scaffold)),
          action.id,
          UserActionStateSource.monSuivi,
        );
        await tester.pumpAndSettle();

        expect(find.text(Strings.moreActions), findsNothing);
        final manage = find.text('Gérer mon action');
        await tester.ensureVisible(manage);
        await tester.pumpAndSettle();
        expect(
          tester.getSemantics(manage),
          isSemantics(isButton: true, hasTapAction: true),
        );
        await tester.tap(manage);
        await tester.pumpAndSettle();

        expect(tester.getSemantics(find.text('Gérer cette action')).headingLevel, 1);
        expect(find.text(Strings.duplicate), findsOneWidget);
        expect(find.byIcon(Icons.content_copy_rounded), findsOneWidget);
        expect(find.byIcon(DsfrIcons.designEditLine), qualified ? findsNothing : findsOneWidget);
        expect(
          find.text(Strings.userActionBottomSheetEdit),
          qualified ? findsNothing : findsOneWidget,
        );
        final delete = find.text(Strings.userActionBottomSheetDelete);
        if (qualified || status == UserActionStatus.DONE) {
          expect(delete, findsNothing);
        } else {
          await tester.ensureVisible(delete);
          await tester.pumpAndSettle();
          expect(delete.hitTestable(), findsOneWidget);
        }
      },
    );
  }
}
