import 'package:pass_emploi_app/models/accueil/accueil.dart';

class AccueilRequestAction {
  final bool forceRefresh;

  AccueilRequestAction({this.forceRefresh = false});
}

class AccueilRappelRequestAction {}

class AccueilLoadingAction {}

class AccueilSuccessAction {
  final Accueil accueil;

  AccueilSuccessAction(this.accueil);
}

class AccueilFailureAction {}

class AccueilResetAction {}
