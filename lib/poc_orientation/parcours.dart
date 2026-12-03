import 'package:pass_emploi_app/poc_orientation/mes_pistes.dart';
import 'package:pass_emploi_app/poc_orientation/riasec.dart';
import 'package:pass_emploi_app/poc_orientation/rome_models.dart';

// Le test et « Ce que j'aime » proposent 6 métiers à la fois.
const metiersParProposition = 6;

bool _libre(RomeMetierResume metier, MesPistesEtat etat, Set<String> dejaMontres) {
  return etat.piste(metier.code) == null && !dejaMontres.contains(metier.code);
}

// Les 6 métiers les plus proches de ses goûts, sans ceux qu'il a déjà triés (gardés ou retirés) ni ceux déjà montrés
// (« Voir 6 autres métiers »). S'il y en a moins de 6 tout proches, les suivants complètent la liste.
List<RomeMetierResume> metiersDuTest(
  RiasecProfil profil,
  List<RomeMetierResume> metiers,
  MesPistesEtat etat, {
  Set<String> dejaMontres = const {},
}) {
  final proches = profil.metiersCorrespondants(metiers);
  final suivants = profil.metiersClasses(metiers);
  final libres = {
    for (final metier in [...proches, ...suivants])
      if (_libre(metier, etat, dejaMontres)) metier.code: metier,
  };
  return libres.values.take(metiersParProposition).toList();
}

class MetierVarie {
  const MetierVarie(this.famille, this.metier);

  final Riasec famille;
  final RomeMetierResume metier;
}

// Goûts variés (aucune famille ne se détache) : un métier par famille, de la plus choisie à la moins choisie, pour
// donner des idées très différentes plutôt qu'une phrase forcée.
List<MetierVarie> metiersVaries(
  RiasecProfil profil,
  List<RomeMetierResume> metiers,
  MesPistesEtat etat, {
  int nombre = 3,
  Set<String> dejaMontres = const {},
}) {
  final resultat = <MetierVarie>[];
  for (final famille in profil.ordre) {
    if (resultat.length == nombre) break;
    final candidats =
        metiers
            .where((metier) => Riasec.deLettre(metier.riasecMajeur) == famille && _libre(metier, etat, dejaMontres))
            .toList()
          ..sort((a, b) => a.libelle.compareTo(b.libelle));
    if (candidats.firstOrNull case final metier?) resultat.add(MetierVarie(famille, metier));
  }
  return resultat;
}

// Les métiers liés au plus grand nombre de thèmes choisis d'abord, puis dans l'ordre de ROME.
List<RomeMetierResume> metiersDesCentres(
  List<List<RomeMetierResume>> parCentre,
  MesPistesEtat etat, {
  Set<String> dejaMontres = const {},
}) {
  final metiers = <String, RomeMetierResume>{};
  final enCommun = <String, int>{};
  for (final liste in parCentre) {
    for (final metier in liste) {
      metiers.putIfAbsent(metier.code, () => metier);
      enCommun[metier.code] = (enCommun[metier.code] ?? 0) + 1;
    }
  }
  final ordre = metiers.keys.toList();
  final rang = {for (var i = 0; i < ordre.length; i++) ordre[i]: i};
  final candidats = ordre.where((code) => _libre(metiers[code]!, etat, dejaMontres)).toList()
    ..sort((a, b) {
      final ecart = enCommun[b]!.compareTo(enCommun[a]!);
      return ecart != 0 ? ecart : rang[a]!.compareTo(rang[b]!);
    });
  return [for (final code in candidats.take(metiersParProposition)) metiers[code]!];
}
