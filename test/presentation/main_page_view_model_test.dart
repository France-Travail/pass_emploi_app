import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/chat/status/chat_status_state.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_actions.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/presentation/main_page_view_model.dart';

import '../doubles/spies.dart';
import '../dsl/app_state_dsl.dart';

void main() {
  group('Create MainPageViewModel when chat status state is…', () {
    test('not initialized should not display chat badge', () {
      final store = givenState() //
          .loggedInMiloUser()
          .copyWith(chatStatusState: ChatStatusNotInitializedState())
          .store();

      final viewModel = MainPageViewModel.create(store);

      expect(viewModel.withChatBadge, false);
    });

    test('empty should not display chat badge', () {
      final store = givenState() //
          .loggedInMiloUser()
          .copyWith(chatStatusState: ChatStatusEmptyState())
          .store();

      final viewModel = MainPageViewModel.create(store);

      expect(viewModel.withChatBadge, false);
    });

    test('success without unread message should not display chat badge', () {
      final store = givenState() //
          .loggedInMiloUser()
          .copyWith(
            chatStatusState: ChatStatusSuccessState(
              hasUnreadMessages: false,
              lastConseillerReading: DateTime.now(),
            ),
          )
          .store();

      final viewModel = MainPageViewModel.create(store);

      expect(viewModel.withChatBadge, false);
    });

    test('success with unread message should display chat badge', () {
      final store = givenState() //
          .loggedInMiloUser()
          .copyWith(
            chatStatusState: ChatStatusSuccessState(
              hasUnreadMessages: true,
              lastConseillerReading: DateTime.now(),
            ),
          )
          .store();

      final viewModel = MainPageViewModel.create(store);

      expect(viewModel.withChatBadge, true);
    });
  });

  group('Create MainPageViewModel when user is...', () {
    test('pole emploi', () {
      // Given
      final store = givenState().loggedInPoleEmploiUser().store();
      // When
      final viewModel = MainPageViewModel.create(store);
      // Then
      expect(viewModel.tabs, [
        MainTab.accueil,
        MainTab.monSuivi,
        MainTab.solutions,
        MainTab.evenements,
        MainTab.chat,
      ]);
    });

    test('milo', () {
      // Given
      final store = givenState().loggedInMiloUser().store();
      // When
      final viewModel = MainPageViewModel.create(store);
      // Then
      expect(viewModel.tabs, [
        MainTab.accueil,
        MainTab.monSuivi,
        MainTab.solutions,
        MainTab.evenements,
        MainTab.chat,
      ]);
    });

    test('invite', () {
      final store = givenState().loggedInUser(loginMode: LoginMode.INVITE).store();
      final viewModel = MainPageViewModel.create(store);
      expect(viewModel.tabs, [
        MainTab.accueil,
        MainTab.solutions,
        MainTab.evenements,
      ]);
      expect(viewModel.withChatBadge, isFalse);
    });
  });

  test('should display messages but not agenda when accompagnement is Avenir Pro', () {
    // Given
    final store = givenState()
        .loggedInUser(loginMode: LoginMode.POLE_EMPLOI, accompagnement: Accompagnement.avenirPro)
        .store();

    // When
    final viewModel = MainPageViewModel.create(store);

    // Then
    expect(viewModel.tabs, [
      MainTab.accueil,
      MainTab.solutions,
      MainTab.evenements,
      MainTab.chat,
    ]);
  });

  test('ft demandeur d emploi should display agenda but not messages', () {
    final store = givenState()
        .loggedInUser(loginMode: LoginMode.POLE_EMPLOI, accompagnement: Accompagnement.ftDemandeurDEmploi)
        .store();
    final viewModel = MainPageViewModel.create(store);
    expect(viewModel.tabs, [
      MainTab.accueil,
      MainTab.monSuivi,
      MainTab.solutions,
      MainTab.evenements,
    ]);
  });

  test('ft espace candidat should not display agenda nor messages', () {
    final store = givenState()
        .loggedInUser(loginMode: LoginMode.POLE_EMPLOI, accompagnement: Accompagnement.ftEspaceCandidat)
        .store();
    final viewModel = MainPageViewModel.create(store);
    expect(viewModel.tabs, [
      MainTab.accueil,
      MainTab.solutions,
      MainTab.evenements,
    ]);
  });

  group('POC assistant IA : la barre du bas du mode démo', () {
    test('Accueil, Agenda, Messages, Solutions, Lumo : les événements quittent la barre', () {
      final store = givenState().loggedInUser(loginMode: LoginMode.DEMO_PE).withDemoMode().store();

      final viewModel = MainPageViewModel.create(store);

      expect(viewModel.modeDemo, isTrue);
      expect(viewModel.tabs, [
        MainTab.accueil,
        MainTab.monSuivi,
        MainTab.chat,
        MainTab.solutions,
        MainTab.lumo,
      ]);
    });

    test('la démo Mission Locale a les mêmes onglets', () {
      final store = givenState().loggedInUser(loginMode: LoginMode.DEMO_MILO).withDemoMode().store();

      final viewModel = MainPageViewModel.create(store);

      expect(viewModel.tabs, [
        MainTab.accueil,
        MainTab.monSuivi,
        MainTab.chat,
        MainTab.solutions,
        MainTab.lumo,
      ]);
    });

    test('Agenda et Messages suivent les mêmes règles que hors démo, Lumo reste en dernier', () {
      final sansMessages = givenState()
          .loggedInUser(loginMode: LoginMode.DEMO_PE, accompagnement: Accompagnement.ftDemandeurDEmploi)
          .withDemoMode()
          .store();
      final sansAgenda = givenState()
          .loggedInUser(loginMode: LoginMode.DEMO_PE, accompagnement: Accompagnement.avenirPro)
          .withDemoMode()
          .store();

      expect(MainPageViewModel.create(sansMessages).tabs, [
        MainTab.accueil,
        MainTab.monSuivi,
        MainTab.solutions,
        MainTab.lumo,
      ]);
      expect(MainPageViewModel.create(sansAgenda).tabs, [
        MainTab.accueil,
        MainTab.chat,
        MainTab.solutions,
        MainTab.lumo,
      ]);
    });

    test('hors démo, ni Lumo ni changement d’ordre', () {
      final viewModel = MainPageViewModel.create(givenState().loggedInPoleEmploiUser().store());

      expect(viewModel.modeDemo, isFalse);
      expect(viewModel.tabs, [
        MainTab.accueil,
        MainTab.monSuivi,
        MainTab.solutions,
        MainTab.evenements,
        MainTab.chat,
      ]);
    });
  });

  test('resetDeeplink should trigger ResetDeeplinkAction', () {
    // Given
    final store = StoreSpy();
    final viewModel = MainPageViewModel.create(store);

    // When
    viewModel.resetDeeplink();

    // Then
    expect(store.dispatchedAction, isA<ResetDeeplinkAction>());
  });
}
