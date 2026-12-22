import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/login/login_state.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_actions.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_state.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/pages/onboarding_questionnaire/onboarding_questionnaire_entry.dart';
import 'package:pass_emploi_app/pages/onboarding_questionnaire/onboarding_questionnaire_page.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/animation_durations.dart';
import 'package:pass_emploi_app/ui/strings.dart';

import '../../doubles/fixtures.dart';
import '../../doubles/spies.dart';

void main() {
  AppState state({required bool resumedFromApp, LoginMode loginMode = LoginMode.INVITE, Brand brand = Brand.cej}) {
    return AppState.initialState(configuration: configuration(brand: brand)).copyWith(
      loginState: LoginSuccessState(mockUser(loginMode: loginMode)),
      onboardingQuestionnaireState: OnboardingQuestionnaireSuccessState(
        finished: false,
        resumedFromApp: resumedFromApp,
        answers: const OnboardingQuestionnaireAnswers(),
      ),
    );
  }

  Future<StoreSpy> pump(WidgetTester tester, AppState appState, {bool editMode = false}) async {
    final store = StoreSpy.withState(appState);
    await tester.pumpWidget(
      StoreProvider<AppState>(
        store: store,
        child: MaterialApp(home: OnboardingQuestionnairePage(editMode: editMode)),
      ),
    );
    await tester.pumpAndSettle();
    // Laisse passer le délai de l'annonce Android pour ne laisser aucun timer en attente.
    await tester.pump(const Duration(seconds: 1));
    return store;
  }

  List<String> captureAnnonces(WidgetTester tester, {List<int>? focusIds}) {
    final annonces = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockDecodedMessageHandler<dynamic>(SystemChannels.accessibility, (message) async {
      final map = message as Map;
      if (map['type'] == 'focus') focusIds?.add(map['nodeId'] as int);
      if (map['type'] == 'announce') annonces.add((map['data'] as Map)['message'] as String);
      return null;
    });
    addTearDown(() => messenger.setMockDecodedMessageHandler<dynamic>(SystemChannels.accessibility, null));
    return annonces;
  }

  group('Report des questions', () {
    const badge = Strings.onboardingQuestionnaireIndispensable;
    for (final size in [const Size(320, 568), const Size(568, 320)]) {
      testWidgets('à 200 % sur $size, toute la question et ses actions restent accessibles', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final store = await pump(tester, state(resumedFromApp: false));

        Future<void> reveal(Finder target) async {
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          expect(target.hitTestable(), findsOneWidget);
        }

        for (var step = 1; step <= 8; step++) {
          final heading = find.text(Strings.onboardingQuestionnaireStepOf(step, 8));
          expect(heading.hitTestable(), findsOneWidget);
          if (step == 5) {
            await reveal(find.text(Strings.onboardingQuestionnaireObjectifsSubtitle));
            await reveal(find.text(badge.toUpperCase()));
            for (final objectif in QuestionnaireObjectif.values) {
              await reveal(find.text(objectif.label));
            }
            await tester.tap(find.text(QuestionnaireObjectif.values.last.label));
            await tester.pumpAndSettle();
            expect(heading.hitTestable(), findsNothing);
          }
          final next = find.text(step == 5 ? Strings.onboardingQuestionnaireContinue : 'Plus tard');
          await reveal(next);
          await tester.tap(next);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }

        expect(store.dispatchedActions.whereType<OnboardingQuestionnaireCompleteAction>(), hasLength(1));
      });
    }

    testWidgets('seuls la situation et les objectifs portent le badge « Indispensable »', (tester) async {
      final store = await pump(tester, state(resumedFromApp: false));
      final questions = {
        4: Strings.onboardingQuestionnaireSituationTitle,
        5: Strings.onboardingQuestionnaireObjectifsTitle,
      };

      for (var step = 1; step <= 8; step++) {
        final question = questions[step];
        expect(find.text(badge.toUpperCase()), question == null ? findsNothing : findsOneWidget);
        if (question != null) {
          final node = tester.getSemantics(find.bySemanticsLabel('$badge, $question'));
          expect(node.getSemanticsData().flagsCollection.isButton, isFalse);
        } else {
          expect(find.bySemanticsLabel(RegExp(badge)), findsNothing);
        }
        await tester.tap(find.text('Plus tard'));
        await tester.pumpAndSettle();
      }

      expect(store.dispatchedActions.whereType<OnboardingQuestionnaireCompleteAction>(), hasLength(1));
    });

    for (final editMode in [false, true]) {
      testWidgets(editMode ? 'édition du profil inchangée' : 'pass emploi inchangé', (tester) async {
        final brand = editMode ? Brand.cej : Brand.passEmploi;
        await pump(tester, state(resumedFromApp: false, brand: brand), editMode: editMode);

        for (var i = 0; i < 3; i++) {
          await tester.tap(find.text(Strings.onboardingQuestionnaireSkip));
          await tester.pumpAndSettle();
        }

        expect(find.text(Strings.onboardingQuestionnaireSituationTitle), findsOneWidget);
        expect(find.text(badge.toUpperCase()), findsNothing);
        expect(find.text('Plus tard'), findsNothing);
      });
    }
  });

  group('Retour à la première étape', () {
    testWidgets("ferme le questionnaire sans déconnexion quand il a été rouvert depuis l'app", (tester) async {
      final store = await pump(tester, state(resumedFromApp: true));

      await tester.tap(find.byType(IconButton));
      await tester.pump();

      expect(store.dispatchedActions.whereType<OnboardingQuestionnaireCloseResumedAction>(), hasLength(1));
      expect(store.dispatchedActions.whereType<RequestLogoutAction>(), isEmpty);
    });

    testWidgets('demande confirmation avant de déconnecter quand le routeur impose le questionnaire', (tester) async {
      final store = await pump(tester, state(resumedFromApp: false));

      await tester.tap(find.byType(IconButton));
      await tester.pumpAndSettle();

      expect(find.text(Strings.onboardingQuestionnaireLogoutTitle), findsOneWidget);
      expect(find.text(Strings.onboardingQuestionnaireLogoutConfirm), findsOneWidget);
      expect(find.text(Strings.onboardingQuestionnaireLogoutCancel), findsOneWidget);
      expect(store.dispatchedActions.whereType<RequestLogoutAction>(), isEmpty);
      expect(store.dispatchedActions.whereType<OnboardingQuestionnaireCloseResumedAction>(), isEmpty);
    });

    testWidgets('déconnecte quand la confirmation est acceptée', (tester) async {
      final store = await pump(tester, state(resumedFromApp: false));

      await tester.tap(find.byType(IconButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.onboardingQuestionnaireLogoutConfirm));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));

      expect(store.dispatchedActions.whereType<RequestLogoutAction>(), hasLength(1));
    });

    testWidgets('reste sur la première étape quand la confirmation est annulée', (tester) async {
      final store = await pump(tester, state(resumedFromApp: false));

      await tester.tap(find.byType(IconButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.onboardingQuestionnaireLogoutCancel));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text(Strings.onboardingQuestionnaireLogoutTitle), findsNothing);
      expect(find.text(Strings.onboardingQuestionnairePrenomTitle), findsWidgets);
      expect(store.dispatchedActions.whereType<RequestLogoutAction>(), isEmpty);
    });

    testWidgets("n'affiche aucune confirmation quand le questionnaire a été rouvert depuis l'app", (tester) async {
      await pump(tester, state(resumedFromApp: true));

      await tester.tap(find.byType(IconButton));
      await tester.pumpAndSettle();

      expect(find.text(Strings.onboardingQuestionnaireLogoutTitle), findsNothing);
    });
  });

  group("annonces pour lecteur d'écran", () {
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    testWidgets('TalkBack : Commencer, Plus tard et Continuer ciblent le titre après le fondu', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        accessibleNavigation: true,
        supportsAnnounce: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await tester.pumpWidget(
        StoreProvider<AppState>(
          store: StoreSpy.withState(state(resumedFromApp: false)),
          child: const MaterialApp(home: OnboardingQuestionnaireEntry()),
        ),
      );
      await tester.pumpAndSettle(const Duration(seconds: 1));
      final focusIds = <int>[];
      final announcements = captureAnnonces(tester, focusIds: focusIds);

      Future<void> transition(String button, int step, String title, {bool acknowledge = true}) async {
        focusIds.clear();
        final action = find.text(button);
        await tester.ensureVisible(action);
        await tester.pumpAndSettle();
        final node = tester.getSemantics(action);
        node.owner!.performAction(node.id, SemanticsAction.tap);
        await tester.pump();
        await tester.pump();
        final label = Strings.onboardingQuestionnaireStepA11y(step, 8, title);
        final heading = tester.getSemantics(find.bySemanticsLabel(label));
        expect(heading.getSemanticsData().headingLevel, 1);
        expect(find.bySemanticsLabel('Plus tard'), findsNothing);
        const tick = Duration(milliseconds: 1);
        await tester.pump(AnimationDurations.slow - tick);
        expect(focusIds, isEmpty);
        await tester.pump(tick);
        expect(focusIds, [heading.id]);
        if (acknowledge) {
          heading.owner!.performAction(heading.id, SemanticsAction.didGainAccessibilityFocus);
          await tester.pump();
          expect(find.bySemanticsLabel('Plus tard'), findsOneWidget);
        }
        await tester.pump(AnimationDurations.medium);
        expect(find.bySemanticsLabel('Plus tard'), findsOneWidget);
        expect(announcements, acknowledge ? isEmpty : [label]);
        announcements.clear();
      }

      await transition(Strings.onboardingPromesseCommencer, 1, Strings.onboardingQuestionnairePrenomTitle);
      await transition('Plus tard', 2, Strings.onboardingQuestionnaireBirthdateTitle, acknowledge: false);
      await transition('Plus tard', 3, Strings.onboardingQuestionnaireHabitationTitle);
      await transition('Plus tard', 4, Strings.onboardingQuestionnaireSituationTitle);
      await tester.tap(find.text(Strings.onboardingQuestionnaireSituationCollege));
      await tester.pumpAndSettle();
      await transition('Continuer', 5, Strings.onboardingQuestionnaireObjectifsTitle);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets("Android : annonce l'étape à l'ouverture, une seule fois", (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final annonces = captureAnnonces(tester);

      await pump(tester, state(resumedFromApp: true));
      await tester.pump(const Duration(seconds: 1));

      expect(annonces, [Strings.onboardingQuestionnaireStepA11y(1, 8, Strings.onboardingQuestionnairePrenomTitle)]);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets(
      "Android : au changement d'étape, pas d'annonce : les boutons sont recréés et le focus va sur le titre",
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        final annonces = captureAnnonces(tester);

        await pump(tester, state(resumedFromApp: true));
        await tester.pump(const Duration(seconds: 1));
        final skipAvant = tester.element(find.text(Strings.onboardingQuestionnairePlusTard));
        await tester.tap(find.text(Strings.onboardingQuestionnairePlusTard));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 1));

        // Seule l'ouverture est annoncée.
        expect(annonces, hasLength(1));
        // A11y 10.2 : le bouton de l'étape précédente n'existe plus (TalkBack peut alors suivre le focus demandé).
        expect(tester.element(find.text(Strings.onboardingQuestionnairePlusTard)), isNot(same(skipAvant)));
        expect(find.bySemanticsLabel(RegExp('^Étape 2 sur 8, ')), findsOneWidget);
        debugDefaultTargetPlatformOverride = null;
      },
    );

    testWidgets("Android : le jeune connecté, sans étape prénom, commence à l'étape 1 sur 7", (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final annonces = captureAnnonces(tester);

      await pump(tester, state(resumedFromApp: true, loginMode: LoginMode.MILO));
      await tester.pump(const Duration(seconds: 1));

      expect(annonces, [Strings.onboardingQuestionnaireStepA11y(1, 7, Strings.onboardingQuestionnaireBirthdateTitle)]);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets("iOS : n'annonce rien (le focus automatique s'en charge)", (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final annonces = captureAnnonces(tester);

      await pump(tester, state(resumedFromApp: true));
      await tester.pump(const Duration(seconds: 1));

      expect(annonces, isEmpty);
      debugDefaultTargetPlatformOverride = null;
    });
  });

  // A11y 10.2 (audit RAAM du 15/10/2026, E08) : après « Plus tard », TalkBack reboucle sur « Retour » puis le
  // titre de l'étape ; la liste des choix gardait sa position et la lecture reprenait au 9e choix.
  group("Étape 8 : retour en haut au focus du lecteur d'écran", () {
    Future<ScrollPosition> pumpFreinsScrolledToBottom(WidgetTester tester) async {
      await pump(tester, state(resumedFromApp: true));
      for (var i = 0; i < 7; i++) {
        await tester.tap(find.text(Strings.onboardingQuestionnairePlusTard));
        await tester.pumpAndSettle();
      }
      await tester.pump(const Duration(seconds: 1));
      expect(find.bySemanticsLabel(RegExp('^Étape 8 sur 8, ')), findsOneWidget);
      final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pump();
      expect(position.pixels, greaterThan(0));
      return position;
    }

    void focus(WidgetTester tester, Finder finder) {
      final node = tester.getSemantics(finder);
      node.owner!.performAction(node.id, SemanticsAction.didGainAccessibilityFocus);
    }

    testWidgets("le focus sur le titre de l'étape ramène la consigne et le premier choix à l'écran", (tester) async {
      final semantics = tester.ensureSemantics();
      final position = await pumpFreinsScrolledToBottom(tester);

      focus(tester, find.bySemanticsLabel(RegExp('^Étape 8 sur 8, ')));
      await tester.pump();

      expect(position.pixels, 0);
      semantics.dispose();
    });

    testWidgets('le focus sur « Retour » ramène aussi le contenu en haut', (tester) async {
      final semantics = tester.ensureSemantics();
      final position = await pumpFreinsScrolledToBottom(tester);

      focus(tester, find.byTooltip(Strings.onboardingQuestionnaireBack));
      await tester.pump();

      expect(position.pixels, 0);
      semantics.dispose();
    });
  });
}
