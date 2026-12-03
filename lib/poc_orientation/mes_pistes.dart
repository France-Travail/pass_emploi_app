import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pass_emploi_app/poc_orientation/riasec.dart';
import 'package:pass_emploi_app/poc_orientation/rome_models.dart';
import 'package:pass_emploi_app/poc_orientation/tu_preferes.dart';

enum AvisMetier { meTente, pasPourMoi }

enum RaisonPasPourMoi {
  interet('Ça ne m’intéresse pas'),
  conditions('Les conditions de travail (horaires, efforts…)'),
  formation('La formation est trop longue'),
  salaire('Le salaire'),
  teste('Je l’ai testé et ça ne m’a pas plu'),
  autre('Une autre raison');

  const RaisonPasPourMoi(this.libelle);

  final String libelle;
}

// Les étapes choisies pour l'orientation : découvrir, tester, se former (les idées viennent du test et des centres
// d'intérêt, et « se lancer » renvoie vers les offres).
enum EtapePiste { decouvrir, tester, seFormer }

enum ActionPiste {
  lireFiche(EtapePiste.decouvrir),
  voirVideo(EtapePiste.decouvrir),
  echangerAvecUnPro(EtapePiste.tester),
  faireUneImmersion(EtapePiste.tester),
  regarderLesFormations(EtapePiste.seFormer);

  const ActionPiste(this.etape);

  final EtapePiste etape;

  // Après un échange avec un pro ou une immersion, on demande au jeune si le métier le tente toujours.
  bool get estUnTest => etape == EtapePiste.tester;
}

class Piste extends Equatable {
  const Piste({required this.metier, required this.avis, this.raisons = const {}, this.faites = const {}});

  final RomeMetierResume metier;
  final AvisMetier avis;
  final Set<RaisonPasPourMoi> raisons;
  final Set<ActionPiste> faites;

  static int get nombreActions => ActionPiste.values.length;

  String get code => metier.code;

  int get nombreFaites => faites.length;

  ActionPiste? get prochaineAction => ActionPiste.values.where((action) => !faites.contains(action)).firstOrNull;

  // null quand toutes les étapes sont faites : il reste à se lancer.
  EtapePiste? get etapeEnCours => prochaineAction?.etape;

  Piste copyWith({AvisMetier? avis, Set<RaisonPasPourMoi>? raisons, Set<ActionPiste>? faites}) {
    return Piste(
      metier: metier,
      avis: avis ?? this.avis,
      raisons: raisons ?? this.raisons,
      faites: faites ?? this.faites,
    );
  }

  Map<String, dynamic> toJson() => {
    'metier': _metierVersJson(metier),
    'avis': avis.name,
    'raisons': [for (final raison in raisons) raison.name],
    'faites': [for (final action in faites) action.name],
  };

  // Lecture tolérante : une valeur inconnue (version précédente du POC) est ignorée plutôt que de tout perdre.
  static Piste? fromJson(dynamic json) {
    final metier = _metierDepuisJson(json is Map ? json['metier'] : null);
    final avis = AvisMetier.values.where((valeur) => valeur.name == json?['avis']).firstOrNull;
    if (metier == null || avis == null) return null;
    return Piste(
      metier: metier,
      avis: avis,
      raisons: _valeurs(RaisonPasPourMoi.values, json['raisons']),
      faites: _valeurs(ActionPiste.values, json['faites']),
    );
  }

  static Set<T> _valeurs<T extends Enum>(List<T> valeurs, dynamic noms) {
    if (noms is! List) return {};
    return {for (final nom in noms) ...valeurs.where((valeur) => valeur.name == nom)};
  }

  @override
  List<Object?> get props => [metier, avis, raisons, faites];
}

Map<String, dynamic> _metierVersJson(RomeMetierResume metier) => {
  'code': metier.code,
  'libelle': metier.libelle,
  'riasecMajeur': metier.riasecMajeur,
  'riasecMineur': metier.riasecMineur,
  'grandDomaine': metier.grandDomaine,
};

RomeMetierResume? _metierDepuisJson(dynamic metier) {
  if (metier is! Map || metier['code'] is! String || metier['libelle'] is! String) return null;
  return RomeMetierResume(
    code: metier['code'] as String,
    libelle: metier['libelle'] as String,
    riasecMajeur: metier['riasecMajeur'] as String?,
    riasecMineur: metier['riasecMineur'] as String?,
    grandDomaine: metier['grandDomaine'] as String?,
  );
}

// Les métiers proposés par le test et par « Ce que j'aime » rejoignent « À découvrir », avec ceux du conseiller.
enum SourceAjout { test, centresInteret }

class AjoutAuTri extends Equatable {
  const AjoutAuTri({required this.metier, required this.source, required this.detail});

  final RomeMetierResume metier;
  final SourceAjout source;

  // « Social et Entreprenant » pour le test ; les thèmes choisis, sinon.
  final String detail;

  Map<String, dynamic> toJson() => {'metier': _metierVersJson(metier), 'source': source.name, 'detail': detail};

  static AjoutAuTri? fromJson(dynamic json) {
    final metier = _metierDepuisJson(json is Map ? json['metier'] : null);
    final source = SourceAjout.values.where((valeur) => valeur.name == json?['source']).firstOrNull;
    if (metier == null || source == null) return null;
    return AjoutAuTri(metier: metier, source: source, detail: json['detail'] as String? ?? '');
  }

  @override
  List<Object?> get props => [metier, source, detail];
}

class MesPistesEtat extends Equatable {
  const MesPistesEtat({
    this.pistes = const [],
    this.scoresRiasec,
    this.centresInteret = const [],
    this.ajouts = const [],
    this.testEnCours,
  });

  final List<Piste> pistes;
  final Map<Riasec, int>? scoresRiasec;
  final List<String> centresInteret;
  final List<AjoutAuTri> ajouts;

  // Le test commencé et pas fini : le jeune le reprend où il en était.
  final TestTuPreferes? testEnCours;

  List<Piste> get quiTentent => pistes.where((piste) => piste.avis == AvisMetier.meTente).toList();

  List<Piste> get misDeCote => pistes.where((piste) => piste.avis == AvisMetier.pasPourMoi).toList();

  Piste? piste(String code) => pistes.where((piste) => piste.code == code).firstOrNull;

  RiasecProfil? get profilRiasec => scoresRiasec == null ? null : RiasecProfil.depuisScores(scoresRiasec!);

  MesPistesEtat copyWith({
    List<Piste>? pistes,
    Map<Riasec, int>? scoresRiasec,
    List<String>? centresInteret,
    List<AjoutAuTri>? ajouts,
    TestTuPreferes? Function()? testEnCours,
  }) {
    return MesPistesEtat(
      pistes: pistes ?? this.pistes,
      scoresRiasec: scoresRiasec ?? this.scoresRiasec,
      centresInteret: centresInteret ?? this.centresInteret,
      ajouts: ajouts ?? this.ajouts,
      testEnCours: testEnCours == null ? this.testEnCours : testEnCours(),
    );
  }

  Map<String, dynamic> toJson() => {
    'pistes': [for (final piste in pistes) piste.toJson()],
    if (scoresRiasec case final scores?)
      'riasec': {for (final entree in scores.entries) entree.key.lettre: entree.value},
    'centresInteret': centresInteret,
    'ajouts': [for (final ajout in ajouts) ajout.toJson()],
    if (testEnCours case final test?) 'testEnCours': test.toJson(),
  };

  static MesPistesEtat lire(String? brut) {
    if (brut == null || brut.isEmpty) return const MesPistesEtat();
    try {
      final json = jsonDecode(brut);
      final riasec = json['riasec'];
      return MesPistesEtat(
        pistes: [for (final piste in (json['pistes'] as List? ?? const [])) ?Piste.fromJson(piste)],
        // Dans l'ordre gardé : à égalité, il départage les familles (voir RiasecProfil).
        scoresRiasec: riasec is Map
            ? {
                for (final entree in riasec.entries)
                  if ((Riasec.deLettre(entree.key as String?), entree.value) case (final type?, final int score))
                    type: score,
              }
            : null,
        centresInteret: [
          for (final centre in (json['centresInteret'] as List? ?? const []))
            if (centre is String) centre,
        ],
        ajouts: [for (final ajout in (json['ajouts'] as List? ?? const [])) ?AjoutAuTri.fromJson(ajout)],
        testEnCours: TestTuPreferes.fromJson(json['testEnCours']),
      );
    } catch (_) {
      return const MesPistesEtat();
    }
  }

  @override
  List<Object?> get props => [pistes, scoresRiasec, centresInteret, ajouts, testEnCours];
}

// Les pistes du jeune : gardées sur son téléphone, au nom de son compte, jamais envoyées à un serveur (sauf s'il les
// partage à son conseiller). En mode démo, rien n'est écrit sur le téléphone et tout repart de zéro à chaque entrée.
class MesPistes extends ValueNotifier<MesPistesEtat> {
  MesPistes._() : super(const MesPistesEtat());

  static final instance = MesPistes._();

  static const _prefixeCle = 'poc_orientation_mes_pistes_';

  FlutterSecureStorage? _stockage;
  String? _jeune;
  bool _demo = false;

  void utiliser(FlutterSecureStorage stockage) => _stockage = stockage;

  void demarrerDemo() {
    _demo = true;
    _jeune = null;
    value = const MesPistesEtat();
  }

  // Appelée à l'ouverture des écrans du POC : recharge les pistes quand le compte a changé.
  Future<void> ouvrirSession({required String? jeune, required bool demo}) async {
    if (demo) {
      if (!_demo) demarrerDemo();
      return;
    }
    if (jeune == null || (!_demo && _jeune == jeune)) return;
    _demo = false;
    _jeune = jeune;
    value = const MesPistesEtat();
    final brut = await _stockage?.read(key: '$_prefixeCle$jeune');
    if (_jeune == jeune) value = MesPistesEtat.lire(brut);
  }

  void meTente(RomeMetierResume metier) {
    _modifier(
      metier,
      (piste) =>
          piste.copyWith(avis: AvisMetier.meTente, raisons: {}, faites: {...piste.faites, ActionPiste.lireFiche}),
    );
  }

  void pasPourMoi(RomeMetierResume metier, {Set<RaisonPasPourMoi> raisons = const {}}) {
    _modifier(metier, (piste) => piste.copyWith(avis: AvisMetier.pasPourMoi, raisons: raisons));
  }

  void oublier(String code) {
    _changer(value.copyWith(pistes: value.pistes.where((piste) => piste.code != code).toList()));
  }

  // « Annuler » après un retrait : la piste revient telle qu'elle était (avis, étapes faites), à sa [place] si elle
  // avait quitté la liste.
  void remettre(Piste piste, {int? place}) {
    if (place == null || value.piste(piste.code) != null) {
      _remplacer(piste);
    } else {
      _changer(value.copyWith(pistes: [...value.pistes]..insert(place.clamp(0, value.pistes.length), piste)));
    }
  }

  void marquer(String code, ActionPiste action, {required bool faite}) {
    final piste = value.piste(code);
    if (piste == null) return;
    final faites = faite ? {...piste.faites, action} : piste.faites.where((autre) => autre != action).toSet();
    _remplacer(piste.copyWith(faites: faites));
  }

  void enregistrerProfilRiasec(Map<Riasec, int> scores) => _changer(value.copyWith(scoresRiasec: {...scores}));

  // Gardé à chaque choix : le jeune reprend le test où il en était. null quand le test est fini ou abandonné.
  void enregistrerTest(TestTuPreferes? test) => _changer(value.copyWith(testEnCours: () => test));

  void enregistrerCentresInteret(List<String> centres) => _changer(value.copyWith(centresInteret: [...centres]));

  // Un nouveau test (ou un nouveau choix de thèmes) remplace les métiers que le précédent avait proposés ; les métiers
  // gardés restent. « Voir 6 autres métiers » ajoute les nouveaux aux précédents ([remplacer] à false).
  void ajouterADecouvrir(SourceAjout source, List<RomeMetierResume> metiers, String detail, {bool remplacer = true}) {
    final codes = {for (final metier in metiers) metier.code};
    _changer(
      value.copyWith(
        ajouts: [
          for (final ajout in value.ajouts)
            if ((!remplacer || ajout.source != source) && !codes.contains(ajout.metier.code)) ajout,
          for (final metier in metiers) AjoutAuTri(metier: metier, source: source, detail: detail),
        ],
      ),
    );
  }

  void _modifier(RomeMetierResume metier, Piste Function(Piste piste) modification) {
    final existante = value.piste(metier.code) ?? Piste(metier: metier, avis: AvisMetier.meTente);
    _remplacer(modification(existante));
  }

  // Une piste garde sa place dans la liste quand on la modifie ; une nouvelle arrive en dernier.
  void _remplacer(Piste piste) {
    final dejaLa = value.piste(piste.code) != null;
    _changer(
      value.copyWith(
        pistes: dejaLa
            ? [for (final autre in value.pistes) autre.code == piste.code ? piste : autre]
            : [...value.pistes, piste],
      ),
    );
  }

  void _changer(MesPistesEtat etat) {
    value = etat;
    if (_demo || _jeune == null) return;
    _stockage?.write(key: '$_prefixeCle$_jeune', value: jsonEncode(etat.toJson()));
  }

  @visibleForTesting
  void reinitialiser() {
    _stockage = null;
    _jeune = null;
    _demo = false;
    value = const MesPistesEtat();
  }
}

