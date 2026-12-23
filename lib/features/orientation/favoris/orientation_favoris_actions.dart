import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';

class OrientationFavorisRequestAction {}

class OrientationFavorisLoadingAction {}

class OrientationFavorisSuccessAction {
  final List<PropositionMetier> metiers;

  OrientationFavorisSuccessAction(this.metiers);
}

class OrientationFavorisFailureAction {}

class OrientationFavoriRetirerAction {
  final String codeRome;

  OrientationFavoriRetirerAction(this.codeRome);
}

class OrientationFavoriRetraitFailureAction {
  final PropositionMetier metier;

  OrientationFavoriRetraitFailureAction(this.metier);
}

class OrientationFavoriBandeauFermeAction {}
