import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/features/chat/brouillon/chat_brouillon_actions.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_actions.dart';
import 'package:pass_emploi_app/models/deep_link.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:redux/redux.dart';

class OrientationAucunFavoriViewModel extends Equatable {
  final bool withConseiller;
  final void Function() parlerAuConseiller;

  const OrientationAucunFavoriViewModel({required this.withConseiller, required this.parlerAuConseiller});

  factory OrientationAucunFavoriViewModel.create(Store<AppState> store) {
    return OrientationAucunFavoriViewModel(
      withConseiller: store.state.hasChat(),
      parlerAuConseiller: () => _parlerAuConseiller(store),
    );
  }

  @override
  List<Object?> get props => [withConseiller];
}

void _parlerAuConseiller(Store<AppState> store) {
  final brouillon = store.state.chatBrouillonState.brouillon;
  if (brouillon == null || brouillon.trim().isEmpty) {
    store.dispatch(SaveChatBrouillonAction(Strings.orientationMessageConseillerAucunFavori));
  }
  store.dispatch(HandleDeepLinkAction(NouveauMessageDeepLink(), DeepLinkOrigin.inAppNavigation));
}
