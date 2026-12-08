import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/changement_profil.dart';

void main() {
  test('espace candidat → demandeur d’emploi : cas 1', () {
    expect(
      ChangementProfil.entre(Accompagnement.ftEspaceCandidat, Accompagnement.ftDemandeurDEmploi),
      ChangementProfil.devenuDemandeurEmploi,
    );
  });

  test('demandeur d’emploi → espace candidat : cas 2', () {
    expect(
      ChangementProfil.entre(Accompagnement.ftDemandeurDEmploi, Accompagnement.ftEspaceCandidat),
      ChangementProfil.devenuEspaceCandidat,
    );
  });

  test('autre changement (reprise en accompagnement) : rien à annoncer', () {
    expect(ChangementProfil.entre(Accompagnement.ftEspaceCandidat, Accompagnement.cej), isNull);
    expect(ChangementProfil.entre(Accompagnement.cej, Accompagnement.ftEspaceCandidat), isNull);
  });

  test('relit le nom persisté, ignore une valeur inconnue', () {
    expect(ChangementProfil.fromName('devenuEspaceCandidat'), ChangementProfil.devenuEspaceCandidat);
    expect(ChangementProfil.fromName('inconnu'), isNull);
    expect(ChangementProfil.fromName(null), isNull);
  });
}
