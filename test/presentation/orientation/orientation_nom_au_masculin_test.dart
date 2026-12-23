import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_nom_au_masculin.dart';

void main() {
  test("garde la partie avant la forme féminine", () {
    expect(nomAuMasculin("Boulanger / Boulangère"), "Boulanger");
  });

  test("un libellé sans forme féminine est renvoyé tel quel", () {
    expect(nomAuMasculin("Chef de cuisine"), "Chef de cuisine");
  });

  test("sans libellé, renvoie null", () {
    expect(nomAuMasculin(null), isNull);
  });
}
