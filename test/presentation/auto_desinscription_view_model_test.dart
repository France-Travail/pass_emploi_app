import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/presentation/auto_desinscription_view_model.dart';
import 'package:pass_emploi_app/presentation/rendezvous/rendezvous_state_source.dart';

import '../dsl/app_state_dsl.dart';

void main() {
  test('only offers cancellation for the requested MiLo session', () {
    final store = givenState().loggedIn().withSuccessSessionMiloDetails().store();
    AutoDesinscriptionViewModel details(String id) => AutoDesinscriptionViewModel.create(
      store,
      source: RendezvousStateSource.sessionMiloDetails,
      rdvId: id,
    );

    expect(details('1').displayState, AutoDesinscriptionDisplayState.initial);
    final other = details('other');
    expect(other.displayState, AutoDesinscriptionDisplayState.loading);
    expect(other.title, isNull);
  });
}
