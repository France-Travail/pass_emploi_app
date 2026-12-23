import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/redux/app_state.dart';

bool canShowRappel(AppState state) =>
    state.hasPlanAction() && state.configurationState.getBrand().isCej && state.hasMonSuivi();
