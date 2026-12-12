import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

// POC « assistant IA » : Lumo, la mascotte de l'assistant (maquettes du 11/12/2026). Les dessins viennent de Figma,
// dans assets/poc_assistant/lumo/. Toujours décoratifs : c'est le texte voisin qui nomme Lumo.

const _dossier = 'assets/poc_assistant/lumo';

/// Les quatre humeurs de Lumo : il dit bonjour, il cherche, il a trouvé, il rappelle quelque chose.
enum LumoHumeur {
  bonjour('lumo_bonjour.svg'),
  cherche('lumo_cherche.svg'),
  trouve('lumo_trouve.svg'),
  rappel('lumo_rappel.svg');

  const LumoHumeur(this._fichier);

  final String _fichier;

  /// Le dessin, carré (64 × 64 dans la maquette).
  String get fichier => '$_dossier/$_fichier';
}

/// Lumo dans l'une de ses humeurs. Tailles des maquettes : 72 (démarrage, bonjour) et 48 (réponse, attente, accueil).
class LumoMascotte extends StatelessWidget {
  const LumoMascotte({super.key, required this.humeur, this.taille = 48});

  final LumoHumeur humeur;
  final double taille;

  @override
  Widget build(BuildContext context) => _Dessin(humeur.fichier, taille);
}

/// Le visage de Lumo en petit : l'onglet du bas et les titres (24), la signature de ses messages (16).
class LumoIcone extends StatelessWidget {
  const LumoIcone({super.key, this.taille = 24});

  /// En dessous de cette taille, le dessin prévu pour 16 px remplace celui de 24 px.
  static const double seuilPetitDessin = 20;

  static const fichier24 = '$_dossier/lumo_icone_24.svg';
  static const fichier16 = '$_dossier/lumo_icone_16.svg';

  final double taille;

  /// Le dessin retenu pour une [taille] donnée.
  static String fichierPour(double taille) => taille < seuilPetitDessin ? fichier16 : fichier24;

  @override
  Widget build(BuildContext context) => _Dessin(fichierPour(taille), taille);
}

class _Dessin extends StatelessWidget {
  const _Dessin(this.fichier, this.taille);

  final String fichier;
  final double taille;

  @override
  Widget build(BuildContext context) {
    // A11y 1.2 : image de décoration, ignorée du lecteur d'écran.
    return ExcludeSemantics(
      child: SvgPicture.asset(fichier, width: taille, height: taille),
    );
  }
}
