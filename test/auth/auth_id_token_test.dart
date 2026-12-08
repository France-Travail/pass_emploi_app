import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/auth/auth_id_token.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/login_mode.dart';

void main() {
  final issuedAtTime = DateTime(2023);

  final expiredIn30Minutes = issuedAtTime.add(Duration(minutes: 30));
  final oneSecondBeforeExpiration = expiredIn30Minutes.subtract(Duration(seconds: 16));
  final oneSecondAfterExpiration = expiredIn30Minutes.subtract(Duration(seconds: 14));

  void assertIsValid({required DateTime now, required bool expected}) {
    final token = AuthIdToken(
      userId: "",
      lastName: "",
      firstName: "",
      email: "",
      issuedAt: issuedAtTime.millisecondsSinceEpoch ~/ 1000,
      expiresAt: expiredIn30Minutes.millisecondsSinceEpoch ~/ 1000,
      structure: 'MILO',
    );
    expect(token.isValid(now: now), expected);
  }

  test('is valid returns true if token expires in more than 15 seconds', () {
    assertIsValid(now: oneSecondBeforeExpiration, expected: true);
  });

  test('is valid returns false if token expires in less than 15 seconds', () {
    assertIsValid(now: oneSecondAfterExpiration, expected: false);
  });

  group('userProfile', () {
    AuthIdToken token({required String userStructure, Object? userProfile}) {
      final payload = {
        "userId": "id",
        "given_name": "F",
        "family_name": "L",
        "iat": 0,
        "exp": 0,
        "userStructure": userStructure,
        "userProfile": ?userProfile,
      };
      final encoded = base64Url.encode(utf8.encode(jsonEncode(payload))).replaceAll('=', '');
      return AuthIdToken.parse("header.$encoded.signature");
    }

    test('suit le dispositif du profil plutôt que userStructure, figé au login', () {
      final idToken = token(
        userStructure: 'FT_ESPACE_CANDIDAT',
        userProfile: {"structure": "FRANCE_TRAVAIL", "dispositif": "DEMANDEUR_D_EMPLOI"},
      );

      expect(idToken.getAccompagnement(), Accompagnement.ftDemandeurDEmploi);
      expect(idToken.getLoginMode(), LoginMode.POLE_EMPLOI);
    });

    test('passe en espace candidat (cas 2)', () {
      final idToken = token(
        userStructure: 'FT_DEMANDEUR_D_EMPLOI',
        userProfile: {"structure": "FRANCE_TRAVAIL", "dispositif": "ESPACE_CANDIDAT"},
      );

      expect(idToken.getAccompagnement(), Accompagnement.ftEspaceCandidat);
    });

    test('sans userProfile : comportement actuel, lu depuis userStructure', () {
      final idToken = token(userStructure: 'FT_ESPACE_CANDIDAT');

      expect(idToken.profil, isNull);
      expect(idToken.getAccompagnement(), Accompagnement.ftEspaceCandidat);
      expect(idToken.getLoginMode(), LoginMode.POLE_EMPLOI);
    });

    test('structure inconnue de cette version : repli sur userStructure', () {
      final idToken = token(
        userStructure: 'MILO',
        userProfile: {"structure": "NOUVELLE_STRUCTURE", "dispositif": null},
      );

      expect(idToken.profil, isNull);
      expect(idToken.getLoginMode(), LoginMode.MILO);
    });

    test('dispositif inconnu : accompagnement par défaut', () {
      final idToken = token(
        userStructure: 'POLE_EMPLOI',
        userProfile: {"structure": "FRANCE_TRAVAIL", "dispositif": "NOUVEAU_DISPOSITIF"},
      );

      expect(idToken.getAccompagnement(), Accompagnement.cej);
    });

    final correspondances = {
      AuthProfil(structure: 'MILO', dispositif: 'CEJ'): (LoginMode.MILO, Accompagnement.cej),
      AuthProfil(structure: 'MILO', dispositif: 'PACEA'): (LoginMode.MILO, Accompagnement.cej),
      AuthProfil(structure: 'INVITE', dispositif: null): (LoginMode.INVITE, Accompagnement.cej),
      AuthProfil(structure: 'CONSEIL_DEPARTEMENTAL', dispositif: null): (
        LoginMode.POLE_EMPLOI,
        Accompagnement.rsaConseilsDepartementaux,
      ),
      AuthProfil(structure: 'FRANCE_TRAVAIL', dispositif: 'CEJ'): (LoginMode.POLE_EMPLOI, Accompagnement.cej),
      AuthProfil(structure: 'FRANCE_TRAVAIL', dispositif: 'BRSA'): (
        LoginMode.POLE_EMPLOI,
        Accompagnement.rsaFranceTravail,
      ),
      AuthProfil(structure: 'FRANCE_TRAVAIL', dispositif: 'AIJ'): (LoginMode.POLE_EMPLOI, Accompagnement.aij),
      AuthProfil(structure: 'FRANCE_TRAVAIL', dispositif: 'AVENIR_PRO'): (
        LoginMode.POLE_EMPLOI,
        Accompagnement.avenirPro,
      ),
      AuthProfil(structure: 'FRANCE_TRAVAIL', dispositif: 'ACCOMPAGNEMENT_INTENSIF'): (
        LoginMode.POLE_EMPLOI,
        Accompagnement.accompagnementIntensif,
      ),
      AuthProfil(structure: 'FRANCE_TRAVAIL', dispositif: 'ACCOMPAGNEMENT_GLOBAL'): (
        LoginMode.POLE_EMPLOI,
        Accompagnement.accompagnementGlobal,
      ),
      AuthProfil(structure: 'FRANCE_TRAVAIL', dispositif: 'EQUIP_EMPLOI_RECRUT'): (
        LoginMode.POLE_EMPLOI,
        Accompagnement.equipEmploiRecrut,
      ),
    };
    correspondances.forEach((profil, attendu) {
      test('${profil.structure} × ${profil.dispositif} → ${attendu.$1} / ${attendu.$2}', () {
        expect(profil.loginMode(), attendu.$1);
        expect(profil.accompagnement(), attendu.$2);
      });
    });
  });
}
