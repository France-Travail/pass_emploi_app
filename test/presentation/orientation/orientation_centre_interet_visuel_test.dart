import 'dart:convert';

import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_centre_interet_visuel.dart';

import '../../utils/test_assets.dart';

void main() {
  test("chaque centre d'intérêt proposé par le questionnaire a un emoji", () {
    final questionnaire = jsonDecode(loadTestAssets("orientation_questions.json")) as Map<String, dynamic>;
    final codes = [
      for (final question in questionnaire["questions"] as List<dynamic>)
        for (final pastille in (question as Map<String, dynamic>)["pastilles"] as List<dynamic>)
          (pastille as Map<String, dynamic>)["codeCentreInteret"] as String,
    ];

    expect(codes, hasLength(30));
    for (final code in codes) {
      expect(OrientationCentreInteretVisuel.of(code).emoji, isNotNull, reason: "code $code");
    }
  });

  test("cuisiner, animaux et nature suivent la maquette", () {
    expect(OrientationCentreInteretVisuel.of("27"), (emoji: "🍳", fond: DsfrColors.yellowMoutarde950));
    expect(OrientationCentreInteretVisuel.of("17"), (emoji: "🐶", fond: DsfrColors.purpleGlycine950));
    expect(OrientationCentreInteretVisuel.of("9"), (emoji: "🌳", fond: DsfrColors.greenMenthe975));
  });

  test("un code inconnu n'a pas d'emoji", () {
    expect(OrientationCentreInteretVisuel.of("999").emoji, isNull);
  });
}
