import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/models/user.dart';

const int _additionalExpirationSecuritySeconds = 15;

class AuthIdToken extends Equatable {
  final String userId;
  final String firstName;
  final String lastName;
  final String? email;
  final int issuedAt;
  final int expiresAt;
  final String? structure;
  final _Profile? _profile;

  AuthIdToken({
    required this.userId,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.issuedAt,
    required this.expiresAt,
    this.structure,
    Object? userProfile,
  }) : _profile = _Profile.fromClaim(userProfile) ?? _Profile.fromLegacy(structure);

  factory AuthIdToken.parse(String idToken) {
    final parts = idToken.split(r'.');
    final Map<String, dynamic> json = jsonDecode(
      utf8.decode(
        base64Url.decode(
          base64Url.normalize(parts[1]),
        ),
      ),
    ) as Map<String, dynamic>;
    return AuthIdToken._fromJson(json);
  }

  factory AuthIdToken._fromJson(Map<String, dynamic> json) {
    return AuthIdToken(
      userId: json["userId"] as String,
      firstName: json["given_name"] as String,
      // L'invité n'a qu'un nom d'affichage (given_name) : ni nom de famille,
      // ni email.
      lastName: json["family_name"] as String? ?? '',
      email: json["email"] as String?,
      issuedAt: json["iat"] as int,
      expiresAt: json["exp"] as int,
      structure: json["userStructure"] as String?,
      userProfile: json["userProfile"],
    );
  }

  bool isValid({required DateTime now}) => now.isStillValidWith(expirationDateInSeconds: expiresAt);

  @override
  List<Object?> get props => [userId, firstName, lastName, email, issuedAt, expiresAt, _profile ?? structure];

  bool get hasKnownProfile => _profile != null;

  LoginMode getLoginMode() => _profile?.loginMode ?? (throw const FormatException('Unknown login mode'));

  Accompagnement getAccompagnement() => _profile?.accompagnement ?? Accompagnement.cej;

  User toUser() => User(
    id: userId,
    firstName: firstName,
    lastName: lastName,
    email: email,
    loginMode: getLoginMode(),
    accompagnement: getAccompagnement(),
  );
}

enum _Profile {
  invite(LoginMode.INVITE, Accompagnement.cej, 'INVITE'),
  milo(LoginMode.MILO, Accompagnement.cej, 'MILO'),
  conseilDept(LoginMode.POLE_EMPLOI, Accompagnement.rsaConseilsDepartementaux, 'CONSEIL_DEPT'),
  cej.ft(Accompagnement.cej, 'CEJ', 'POLE_EMPLOI'),
  aij.ft(Accompagnement.aij, 'AIJ', 'POLE_EMPLOI_AIJ'),
  brsa.ft(Accompagnement.rsaFranceTravail, 'BRSA', 'POLE_EMPLOI_BRSA'),
  avenirPro.ft(Accompagnement.avenirPro, 'AVENIR_PRO', 'AVENIR_PRO'),
  intensif.ft(Accompagnement.accompagnementIntensif, 'ACCOMPAGNEMENT_INTENSIF', 'FT_ACCOMPAGNEMENT_INTENSIF'),
  global.ft(Accompagnement.accompagnementGlobal, 'ACCOMPAGNEMENT_GLOBAL', 'FT_ACCOMPAGNEMENT_GLOBAL'),
  equipEmploiRecrut.ft(Accompagnement.equipEmploiRecrut, 'EQUIP_EMPLOI_RECRUT', 'FT_EQUIP_EMPLOI_RECRUT'),
  demandeur.ft(Accompagnement.ftDemandeurDEmploi, 'DEMANDEUR_D_EMPLOI', 'FT_DEMANDEUR_D_EMPLOI'),
  candidat.ft(Accompagnement.ftEspaceCandidat, 'ESPACE_CANDIDAT', 'FT_ESPACE_CANDIDAT');

  final LoginMode loginMode;
  final Accompagnement accompagnement;
  final String legacyStructure;
  final String? dispositif;

  const _Profile(this.loginMode, this.accompagnement, this.legacyStructure) : dispositif = null;

  const _Profile.ft(this.accompagnement, this.dispositif, this.legacyStructure) : loginMode = LoginMode.POLE_EMPLOI;

  static _Profile? fromClaim(Object? claim) {
    return switch (claim) {
      {'structure': 'INVITE'} => invite,
      {'structure': 'MILO'} => milo,
      {'structure': 'CONSEIL_DEPARTEMENTAL'} => conseilDept,
      {'structure': 'FRANCE_TRAVAIL', 'dispositif': final String dispositif} =>
        values.where((profile) => profile.dispositif == dispositif).firstOrNull,
      _ => null,
    };
  }

  static _Profile? fromLegacy(String? structure) {
    if (structure == null) throw const FormatException('Missing user profile');
    return values.where((profile) => profile.legacyStructure == structure).firstOrNull;
  }
}

extension _DateTimeExtension on DateTime {
  bool isStillValidWith({required int expirationDateInSeconds}) {
    return (expirationDateInSeconds - _additionalExpirationSecuritySeconds) > millisecondsSinceEpoch / 1000;
  }
}
