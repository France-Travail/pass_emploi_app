import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_actions.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/login/login_state.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/models/deep_link.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:redux/redux.dart';

class ChangementProfilViewModel extends Equatable {
  final bool _demandeur;
  final void Function() fermerBandeau;
  final void Function()? voirAgenda;

  const ChangementProfilViewModel._(this._demandeur, this.fermerBandeau, this.voirAgenda);

  static ChangementProfilViewModel? bandeau(Store<AppState> store) =>
      store.state.showProfileChange ? _create(store) : null;

  static ChangementProfilViewModel? details(Store<AppState> store) =>
      store.state.profileChangeState == ProfileChangeState.dismissed ? _create(store) : null;

  static ChangementProfilViewModel? _create(Store<AppState> store) {
    final user = store.state.user();
    if (user == null || !store.state.configurationState.getBrand().isCej) return null;
    final demandeur = switch (user.accompagnement) {
      Accompagnement.ftDemandeurDEmploi => true,
      Accompagnement.ftEspaceCandidat => false,
      _ => null,
    };
    if (demandeur == null) return null;
    return ChangementProfilViewModel._(
      demandeur,
      () => store.dispatch(DismissProfileChangeAction(user)),
      demandeur ? () => store.dispatch(HandleDeepLinkAction(MonSuiviDeepLink(), DeepLinkOrigin.inAppNavigation)) : null,
    );
  }

  String get titreBandeau => _demandeur ? Strings.changementProfilInscrit : Strings.changementProfilNonInscrit;
  String get descriptionBandeau =>
      _demandeur ? Strings.changementProfilInscritDescription : Strings.changementProfilNonInscritDescription;
  String get situation => _demandeur ? Strings.changementProfilDemandeur : Strings.changementProfilCandidat;
  String get description =>
      _demandeur ? Strings.changementProfilDemandeurDescription : Strings.changementProfilCandidatDescription;
  List<String> get changements =>
      _demandeur ? Strings.changementProfilDemandeurListe : Strings.changementProfilCandidatListe;

  @override
  List<Object?> get props => [_demandeur];
}
