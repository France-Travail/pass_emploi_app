import 'package:pass_emploi_app/features/comptage_des_heures/compteur_session.dart';
import 'package:pass_emploi_app/presentation/comptage_des_heures_card_view_model.dart' show objectifHeures;
import 'package:pass_emploi_app/repositories/compteur_repository.dart';
import 'package:pass_emploi_app/ui/strings.dart';

/// Les 5 états de la maquette, selon les heures validées. 🙂 dès 1 h.
enum PalierHeures {
  aucune(emoji: '😶', texte: Strings.compteurAucune, emojiDuMessage: '🚀'),
  debut(emoji: '🙂', texte: Strings.compteurDebut, emojiDuMessage: '💪'),
  effort(emoji: '😊', texte: Strings.compteurEffort, emojiDuMessage: '🌟'),
  objectif(emoji: '😃', texte: Strings.compteurObjectif, emojiDuMessage: '🎉', emojiAvant: true),
  depasse(emoji: '🤩', texte: Strings.compteurDepasse, emojiDuMessage: '👏');

  const PalierHeures({
    required this.emoji,
    required this.texte,
    required this.emojiDuMessage,
    this.emojiAvant = false,
  });

  final String emoji;
  final String texte;
  final String emojiDuMessage;
  final bool emojiAvant;

  /// Sur les heures affichées : 15,5 h validées s'affichent « 15h », le message est donc « Bravo 15h validées ! ».
  static PalierHeures pour(double heuresValidees) {
    final heures = heuresValidees.floor();
    if (heures < 1) return aucune;
    if (heures < 10) return debut;
    if (heures < objectifHeures) return effort;
    if (heures == objectifHeures) return objectif;
    return depasse;
  }

  String get message => emojiAvant ? '$emojiDuMessage\u00A0$texte' : '$texte\u00A0$emojiDuMessage';

  bool get objectifAtteint => this == objectif || this == depasse;
}

/// Démo : un appui sur la carte fait défiler ces heures (réalisées, validées), après celles du fichier de démo.
const _heuresDeDemo = [(12.0, 10.0), (15.0, 15.0), (27.0, 25.0), (0.0, 0.0)];

class CompteurAnneauxViewModel {
  CompteurAnneauxViewModel({required String profil, required this.modeDemo, required (double, double) heures})
    : _source = heures,
      session = CompteurSession(modeDemo ? null : CompteurRepository(profil));

  final CompteurSession session;
  final bool modeDemo;
  (double, double) _source;
  int _cas = 0;

  (double, double) get heures => _cas == 0 ? _source : _heuresDeDemo[_cas - 1];
  PalierHeures get palier => PalierHeures.pour(heures.$2);
  LigneHeuresViewModel get realisees => LigneHeuresViewModel(heures.$1, Strings.declaredHours);
  LigneHeuresViewModel get validees => LigneHeuresViewModel(heures.$2, Strings.realizedHours);

  String annonceDemo(String mention, String? calcul) {
    return [palier.texte, realisees.annonce, validees.annonce, mention, ?calcul].join(', ');
  }

  void suivant() {
    if (modeDemo) _cas = (_cas + 1) % (_heuresDeDemo.length + 1);
  }

  bool actualiser((double, double) nouvellesHeures) {
    if (_source == nouvellesHeures) return false;
    _source = nouvellesHeures;
    session.actualiser(nouvellesHeures);
    return _cas == 0;
  }
}

class LigneHeuresViewModel {
  LigneHeuresViewModel(this._heures, this._singulier);

  final double _heures;
  final String _singulier;

  String get annonce => Strings.compteurAnnonce(_heures.floor(), libelle(_heures));
  String chiffre(double valeur) => Strings.compteurHeures(valeur.floor());
  String libelle(double valeur) => valeur.floor() == 1 ? _singulier : '${_singulier}s';
}
