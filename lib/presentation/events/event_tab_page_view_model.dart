import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/features/login/login_state.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:redux/redux.dart';

enum EventTab { maMissionLocale, rechercheExternes, aDistance }

class EventsTabPageViewModel extends Equatable {
  final List<EventTab> tabs;
  // POC événements : onglets « Près de chez moi » et « À distance », en mode démo seulement (notre API exige
  // encore une ville).
  final bool ongletsPoc;

  EventsTabPageViewModel._({
    required this.tabs,
    this.ongletsPoc = false,
  });

  factory EventsTabPageViewModel.create(Store<AppState> store) {
    final state = store.state.loginState;
    final user = state is LoginSuccessState ? state.user : null;
    final isMiLo = user?.loginMode.isMiLo() == true;
    final ongletsPoc = store.state.demoState;
    return EventsTabPageViewModel._(
      tabs: [
        if (isMiLo) EventTab.maMissionLocale,
        EventTab.rechercheExternes,
        if (ongletsPoc) EventTab.aDistance,
      ],
      ongletsPoc: ongletsPoc,
    );
  }

  @override
  List<Object?> get props => [tabs, ongletsPoc];
}
