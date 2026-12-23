import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/configuration/configuration_state.dart';
import 'package:pass_emploi_app/features/details_jeune/details_jeune_state.dart';
import 'package:pass_emploi_app/features/developer_option/activation/developer_options_action.dart';
import 'package:pass_emploi_app/features/developer_option/activation/developer_options_state.dart';
import 'package:pass_emploi_app/features/login/login_state.dart';
import 'package:pass_emploi_app/features/orientation/favoris/orientation_favoris_state.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/models/user.dart';
import 'package:pass_emploi_app/presentation/profil/profil_page_view_model.dart';
import 'package:pass_emploi_app/ui/strings.dart';

import '../../doubles/fixtures.dart';
import '../../doubles/orientation_fixtures.dart';
import '../../doubles/spies.dart';
import '../../dsl/app_state_dsl.dart';

void main() {
  test("create should properly set user info", () {
    // Given
    final store = givenState()
        .copyWith(
          loginState: LoginSuccessState(
            User(
              id: "user_id",
              firstName: "Kenji",
              lastName: "Dupont",
              loginMode: LoginMode.POLE_EMPLOI,
              email: "kenji.dupont@pe.fr",
              accompagnement: Accompagnement.cej,
            ),
          ),
        )
        .store();

    // When
    final viewModel = ProfilPageViewModel.create(store);

    // Then
    expect(viewModel.userEmail, "kenji.dupont@pe.fr");
    expect(viewModel.userName, "Kenji Dupont");
  });

  test("create when user email is null should display it properly", () {
    // Given
    final store = givenState()
        .copyWith(
          loginState: LoginSuccessState(
            User(
              id: "user_id",
              firstName: "Kenji",
              lastName: "Dupont",
              loginMode: LoginMode.POLE_EMPLOI,
              email: null,
              accompagnement: Accompagnement.cej,
            ),
          ),
        )
        .store();

    // When
    final viewModel = ProfilPageViewModel.create(store);

    // Then
    expect(viewModel.userEmail, "Non renseignée");
    expect(viewModel.userName, "Kenji Dupont");
  });

  test("create when developer options are not activated MUST NOT display them", () {
    // Given
    final store =
        givenState() //
            .loggedIn()
            .copyWith(developerOptionsState: DeveloperOptionsNotInitializedState())
            .store();

    // When
    final viewModel = ProfilPageViewModel.create(store);

    // Then
    expect(viewModel.displayDeveloperOptions, isFalse);
  });

  test("create when developer options are activated should display them", () {
    // Given
    final store =
        givenState() //
            .loggedIn()
            .copyWith(developerOptionsState: DeveloperOptionsActivatedState())
            .store();

    // When
    final viewModel = ProfilPageViewModel.create(store);

    // Then
    expect(viewModel.displayDeveloperOptions, isTrue);
  });

  test("create when user is from PE should display download CV card", () {
    // Given
    final store =
        givenState() //
            .loggedInPoleEmploiUser()
            .store();

    // When
    final viewModel = ProfilPageViewModel.create(store);

    // Then
    expect(viewModel.withDownloadCv, isTrue);
  });

  test("create when user is invite MUST NOT display mon compte nor partage activite", () {
    // Given
    final store = givenState().loggedInUser(loginMode: LoginMode.INVITE).store();

    // When
    final viewModel = ProfilPageViewModel.create(store);

    // Then
    expect(viewModel.displayMonCompte, isFalse);
    expect(viewModel.displayPartageActivite, isFalse);
    expect(viewModel.displayNotifications, isFalse);
    expect(viewModel.displayLogout, isFalse);
    expect(viewModel.displaySuppressionCompte, isTrue);
    expect(viewModel.suppressionButtonLabel, Strings.suppressionDonneesButtonLabel);
  });

  test("create should display suppression compte for invite, EC and DE", () {
    final profiles = <({LoginMode loginMode, Accompagnement accompagnement})>[
      (loginMode: LoginMode.INVITE, accompagnement: Accompagnement.cej),
      (loginMode: LoginMode.POLE_EMPLOI, accompagnement: Accompagnement.ftEspaceCandidat),
      (loginMode: LoginMode.POLE_EMPLOI, accompagnement: Accompagnement.ftDemandeurDEmploi),
    ];

    for (final profile in profiles) {
      final store = givenState()
          .loggedInUser(loginMode: profile.loginMode, accompagnement: profile.accompagnement)
          .store();

      final viewModel = ProfilPageViewModel.create(store);

      expect(
        viewModel.displaySuppressionCompte,
        isTrue,
        reason: "${profile.loginMode} / ${profile.accompagnement}",
      );
    }
  });

  test("create when user is invite should display login", () {
    // Given
    final store = givenState().loggedInUser(loginMode: LoginMode.INVITE).store();

    // When
    final viewModel = ProfilPageViewModel.create(store);

    // Then
    expect(viewModel.displayLogin, isTrue);
  });

  test("create when user is not invite should not display login", () {
    // Given
    final store = givenState().loggedIn().store();

    // When
    final viewModel = ProfilPageViewModel.create(store);

    // Then
    expect(viewModel.displayLogin, isFalse);
  });

  test("create when user is not invite should display mon compte and partage activite", () {
    // Given
    final store = givenState().loggedIn().store();

    // When
    final viewModel = ProfilPageViewModel.create(store);

    // Then
    expect(viewModel.displayMonCompte, isTrue);
    expect(viewModel.displayPartageActivite, isTrue);
    expect(viewModel.displayNotifications, isTrue);
    expect(viewModel.displayLogout, isTrue);
    expect(viewModel.displaySuppressionCompte, isTrue);
    expect(viewModel.suppressionButtonLabel, Strings.suppressionButtonLabel);
  });

  test("create when user is from Milo should not display download CV card", () {
    // Given
    final store =
        givenState() //
            .loggedInMiloUser()
            .store();

    // When
    final viewModel = ProfilPageViewModel.create(store);

    // Then
    expect(viewModel.withDownloadCv, isFalse);
  });

  test('onTitleTap should trigger action', () {
    // Given
    final store = StoreSpy();
    final viewModel = ProfilPageViewModel.create(store);

    // When
    viewModel.onTitleTap();

    // Then
    expect(store.dispatchedAction, isA<DeveloperOptionsActivationRequestAction>());
  });

  group("mon conseiller should be", () {
    void assertMonConseillerIsDisplayed(bool isDisplayed, DetailsJeuneState state) {
      final verb = isDisplayed ? "displayed" : "hidden";
      test("$verb on ${state.runtimeType}", () {
        // Given
        final store = givenState().copyWith(detailsJeuneState: state).store();

        // When
        final viewModel = ProfilPageViewModel.create(store);

        // Then
        expect(viewModel.displayMonConseiller, isDisplayed);
      });
    }

    assertMonConseillerIsDisplayed(true, DetailsJeuneLoadingState());
    assertMonConseillerIsDisplayed(true, DetailsJeuneSuccessState(detailsJeune: detailsJeune()));
    assertMonConseillerIsDisplayed(true, DetailsJeuneFailureState());
    assertMonConseillerIsDisplayed(false, DetailsJeuneNotInitializedState());
  });

  test("create without questionnaire answers MUST NOT display highlight details", () {
    // Given
    final store = givenState().loggedIn().store();

    // When
    final viewModel = ProfilPageViewModel.create(store);

    // Then
    expect(viewModel.withQuestionnaireHighlight, isFalse);
    expect(viewModel.situationLabel, isNull);
    expect(viewModel.domaineLabel, isNull);
    expect(viewModel.zoneLabel, isNull);
    expect(viewModel.objectifsCount, 0);
  });

  test("create with questionnaire answers should expose highlight details", () {
    // Given
    final store = givenState()
        .loggedIn()
        .withOnboardingQuestionnaire(
          finished: true,
          answers: OnboardingQuestionnaireAnswers(
            situation: QuestionnaireSituation.lycee,
            domaine: "Commerce",
            villeRecherche: const QuestionnaireCommune(code: "59350", nom: "Lille"),
            rayonKm: 30,
            objectifs: {QuestionnaireObjectif.emploi, QuestionnaireObjectif.former},
          ),
        )
        .store();

    // When
    final viewModel = ProfilPageViewModel.create(store);

    // Then
    expect(viewModel.withQuestionnaireHighlight, isTrue);
    expect(viewModel.situationLabel, "Au lycée");
    expect(viewModel.domaineLabel, "Commerce");
    expect(viewModel.zoneLabel, "Lille · 30 km");
    expect(viewModel.objectifsCount, 2);
  });

  group("métiers favoris", () {
    final boulanger = mockPropositionMetier(libelle: "Boulanger / Boulangère");
    final soigneur = mockPropositionMetier(
      id: "proposition-2",
      ordre: 2,
      codeRome: "A1501",
      libelle: "Soigneur animalier / Soigneuse animalière",
    );
    final jardinier = mockPropositionMetier(
      id: "proposition-3",
      ordre: 3,
      codeRome: "A1203",
      libelle: "Jardinier paysagiste / Jardinière paysagiste",
    );

    test("la tuile est proposée à un jeune 1j1s comme à un invité", () {
      for (final loginMode in [LoginMode.MILO, LoginMode.INVITE]) {
        final store = givenState().loggedInUser(loginMode: loginMode).store();

        expect(ProfilPageViewModel.create(store).withOrientationFavoris, isTrue, reason: loginMode.name);
      }
    });

    test("la tuile n'est pas proposée en pass emploi", () {
      final store = givenState()
          .loggedInUser()
          .copyWith(configurationState: ConfigurationState(configuration(brand: Brand.passEmploi)))
          .store();

      expect(ProfilPageViewModel.create(store).withOrientationFavoris, isFalse);
    });

    test("sous-titre d'un favori : son nom au masculin avec une majuscule", () {
      final store = givenState().loggedInUser().withOrientationFavoris([boulanger]).store();

      expect(ProfilPageViewModel.create(store).orientationFavorisSubtitle, "Boulanger");
    });

    test("sous-titre de trois favoris : noms au masculin, seul le premier avec une majuscule", () {
      final store = givenState().loggedInUser().withOrientationFavoris([boulanger, soigneur, jardinier]).store();

      expect(
        ProfilPageViewModel.create(store).orientationFavorisSubtitle,
        "Boulanger, soigneur animalier, jardinier paysagiste",
      );
    });

    test("sans favori, pas de sous-titre", () {
      final store = givenState().loggedInUser().withOrientationFavoris([]).store();

      expect(ProfilPageViewModel.create(store).orientationFavorisSubtitle, isNull);
    });

    for (final state in [
      OrientationFavorisNotInitializedState(),
      OrientationFavorisLoadingState(),
      OrientationFavorisFailureState(),
    ]) {
      test("avec ${state.runtimeType}, pas de sous-titre", () {
        final store = givenState().loggedInUser().copyWith(orientationFavorisState: state).store();

        expect(ProfilPageViewModel.create(store).orientationFavorisSubtitle, isNull);
      });
    }
  });
}
