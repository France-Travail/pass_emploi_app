import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/auth/auth_id_token.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/login_mode.dart';

import 'profile_token.dart';

void main() {
  group('userProfile', () {
    for (final (structure, dispositif, loginMode, accompagnement) in [
      ('MILO', null, LoginMode.MILO, Accompagnement.cej),
      ('MILO', 'PACEA', LoginMode.MILO, Accompagnement.cej),
      ('INVITE', null, LoginMode.INVITE, Accompagnement.cej),
      ('CONSEIL_DEPARTEMENTAL', null, LoginMode.POLE_EMPLOI, Accompagnement.rsaConseilsDepartementaux),
      ('FRANCE_TRAVAIL', 'CEJ', LoginMode.POLE_EMPLOI, Accompagnement.cej),
      ('FRANCE_TRAVAIL', 'BRSA', LoginMode.POLE_EMPLOI, Accompagnement.rsaFranceTravail),
      ('FRANCE_TRAVAIL', 'AIJ', LoginMode.POLE_EMPLOI, Accompagnement.aij),
      ('FRANCE_TRAVAIL', 'AVENIR_PRO', LoginMode.POLE_EMPLOI, Accompagnement.avenirPro),
      ('FRANCE_TRAVAIL', 'ACCOMPAGNEMENT_INTENSIF', LoginMode.POLE_EMPLOI, Accompagnement.accompagnementIntensif),
      ('FRANCE_TRAVAIL', 'ACCOMPAGNEMENT_GLOBAL', LoginMode.POLE_EMPLOI, Accompagnement.accompagnementGlobal),
      ('FRANCE_TRAVAIL', 'EQUIP_EMPLOI_RECRUT', LoginMode.POLE_EMPLOI, Accompagnement.equipEmploiRecrut),
      ('FRANCE_TRAVAIL', 'DEMANDEUR_D_EMPLOI', LoginMode.POLE_EMPLOI, Accompagnement.ftDemandeurDEmploi),
      ('FRANCE_TRAVAIL', 'ESPACE_CANDIDAT', LoginMode.POLE_EMPLOI, Accompagnement.ftEspaceCandidat),
    ]) {
      test('détermine le profil $structure / $dispositif sans userStructure', () {
        final token = AuthIdToken.parse(profileToken(profile: {'structure': structure, 'dispositif': dispositif}));
        expect(token.getLoginMode(), loginMode);
        expect(token.getAccompagnement(), accompagnement);
      });
    }

    test('prévaut sur une structure historique obsolète', () {
      final token = AuthIdToken.parse(
        profileToken(
          profile: {'structure': 'FRANCE_TRAVAIL', 'dispositif': 'DEMANDEUR_D_EMPLOI'},
          legacyStructure: 'FT_ESPACE_CANDIDAT',
        ),
      );
      expect(token.getAccompagnement(), Accompagnement.ftDemandeurDEmploi);
    });

    for (final profile in [
      null,
      'incorrect',
      {'structure': 'FRANCE_TRAVAIL', 'dispositif': 'INCONNU'},
    ]) {
      test('se replie sur userStructure pour $profile', () {
        final token = AuthIdToken.parse(profileToken(profile: profile, legacyStructure: 'FT_ESPACE_CANDIDAT'));
        expect(token.getLoginMode(), LoginMode.POLE_EMPLOI);
        expect(token.getAccompagnement(), Accompagnement.ftEspaceCandidat);
      });
    }
  });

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
}
