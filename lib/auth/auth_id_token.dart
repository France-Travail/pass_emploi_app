import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/login_mode.dart';

const int _additionalExpirationSecuritySeconds = 15;

class AuthIdToken extends Equatable {
  final String userId;
  final String firstName;
  final String lastName;
  final String? email;
  final int issuedAt;
  final int expiresAt;
  final String structure;

  /// Claim `userProfile` (structure × dispositif). Absent des tokens émis avant
  /// son introduction : on retombe alors sur `structure` (claim `userStructure`).
  /// Seul ce claim suit un changement de dispositif sans reconnexion.
  final AuthProfil? profil;

  AuthIdToken({
    required this.userId,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.issuedAt,
    required this.expiresAt,
    required this.structure,
    this.profil,
  });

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
      structure: json["userStructure"] as String,
      profil: AuthProfil.fromJson(json["userProfile"]),
    );
  }

  bool isValid({required DateTime now}) => now.isStillValidWith(expirationDateInSeconds: expiresAt);

  @override
  List<Object?> get props => [userId, firstName, lastName, issuedAt, expiresAt];

  LoginMode getLoginMode() {
    final profil = this.profil;
    if (profil != null) return profil.loginMode();
    return switch (structure) {
      'INVITE' => LoginMode.INVITE,
      'MILO' => LoginMode.MILO,
      'POLE_EMPLOI' => LoginMode.POLE_EMPLOI,
      'POLE_EMPLOI_AIJ' => LoginMode.POLE_EMPLOI,
      'POLE_EMPLOI_BRSA' => LoginMode.POLE_EMPLOI,
      'CONSEIL_DEPT' => LoginMode.POLE_EMPLOI,
      'AVENIR_PRO' => LoginMode.POLE_EMPLOI,
      'FT_ACCOMPAGNEMENT_INTENSIF' => LoginMode.POLE_EMPLOI,
      'FT_ACCOMPAGNEMENT_GLOBAL' => LoginMode.POLE_EMPLOI,
      'FT_EQUIP_EMPLOI_RECRUT' => LoginMode.POLE_EMPLOI,
      'FT_DEMANDEUR_D_EMPLOI' => LoginMode.POLE_EMPLOI,
      'FT_ESPACE_CANDIDAT' => LoginMode.POLE_EMPLOI,
      _ => throw Exception('Unknown login mode'),
    };
  }

  Accompagnement getAccompagnement() {
    final profil = this.profil;
    if (profil != null) return profil.accompagnement();
    return switch (structure) {
      'POLE_EMPLOI_AIJ' => Accompagnement.aij,
      'POLE_EMPLOI_BRSA' => Accompagnement.rsaFranceTravail,
      'CONSEIL_DEPT' => Accompagnement.rsaConseilsDepartementaux,
      'AVENIR_PRO' => Accompagnement.avenirPro,
      'FT_ACCOMPAGNEMENT_INTENSIF' => Accompagnement.accompagnementIntensif,
      'FT_ACCOMPAGNEMENT_GLOBAL' => Accompagnement.accompagnementGlobal,
      'FT_EQUIP_EMPLOI_RECRUT' => Accompagnement.equipEmploiRecrut,
      'FT_DEMANDEUR_D_EMPLOI' => Accompagnement.ftDemandeurDEmploi,
      'FT_ESPACE_CANDIDAT' => Accompagnement.ftEspaceCandidat,
      _ => Accompagnement.cej,
    };
  }
}

class AuthProfil extends Equatable {
  static const _structures = {'MILO', 'FRANCE_TRAVAIL', 'CONSEIL_DEPARTEMENTAL', 'INVITE'};

  final String structure;
  final String? dispositif;

  AuthProfil({required this.structure, required this.dispositif});

  /// null si le claim est absent ou porte une structure inconnue de cette version
  static AuthProfil? fromJson(dynamic json) {
    if (json is! Map<String, dynamic>) return null;
    final structure = json["structure"];
    if (structure is! String || !_structures.contains(structure)) return null;
    final dispositif = json["dispositif"];
    return AuthProfil(structure: structure, dispositif: dispositif is String ? dispositif : null);
  }

  LoginMode loginMode() {
    return switch (structure) {
      'INVITE' => LoginMode.INVITE,
      'MILO' => LoginMode.MILO,
      _ => LoginMode.POLE_EMPLOI,
    };
  }

  Accompagnement accompagnement() {
    if (structure == 'CONSEIL_DEPARTEMENTAL') return Accompagnement.rsaConseilsDepartementaux;
    if (structure != 'FRANCE_TRAVAIL') return Accompagnement.cej;
    return switch (dispositif) {
      'BRSA' => Accompagnement.rsaFranceTravail,
      'AIJ' => Accompagnement.aij,
      'AVENIR_PRO' => Accompagnement.avenirPro,
      'ACCOMPAGNEMENT_INTENSIF' => Accompagnement.accompagnementIntensif,
      'ACCOMPAGNEMENT_GLOBAL' => Accompagnement.accompagnementGlobal,
      'EQUIP_EMPLOI_RECRUT' => Accompagnement.equipEmploiRecrut,
      'DEMANDEUR_D_EMPLOI' => Accompagnement.ftDemandeurDEmploi,
      'ESPACE_CANDIDAT' => Accompagnement.ftEspaceCandidat,
      _ => Accompagnement.cej,
    };
  }

  @override
  List<Object?> get props => [structure, dispositif];
}

extension _DateTimeExtension on DateTime {
  bool isStillValidWith({required int expirationDateInSeconds}) {
    return (expirationDateInSeconds - _additionalExpirationSecuritySeconds) > millisecondsSinceEpoch / 1000;
  }
}
