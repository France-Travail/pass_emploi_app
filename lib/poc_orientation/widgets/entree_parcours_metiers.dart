import 'package:flutter/material.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/poc_orientation/donnees_parcours.dart';
import 'package:pass_emploi_app/poc_orientation/mes_pistes.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers_textes.dart';
import 'package:pass_emploi_app/poc_orientation/tu_preferes.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/metiers_widgets.dart';
import 'package:pass_emploi_app/redux/app_state.dart';

/// L'entrée du parcours métiers, en tête de l'objectif « Découvrir des métiers » (maquettes Main, F-Reprise,
/// D-Accueil) : la tuile du test, la tuile « En cours » quand il l'a commencé, puis « Mes métiers » une fois qu'il a
/// des métiers.
class EntreeParcoursMetiers extends StatefulWidget {
  const EntreeParcoursMetiers({super.key});

  @override
  State<EntreeParcoursMetiers> createState() => _EntreeParcoursMetiersState();
}

class _EntreeParcoursMetiersState extends State<EntreeParcoursMetiers> {
  // Les mêmes données que « Mes métiers » : le nombre « à découvrir » de l'accueil est celui de son onglet.
  late final Future<DonneesParcours> _donnees;

  @override
  void initState() {
    super.initState();
    _donnees = chargerDonneesParcours(StoreProvider.of<AppState>(context, listen: false).state);
    // Après le premier affichage : recharger les pistes d'un autre compte prévient les écrans qui les écoutent.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) chargerMesPistes(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<MesPistesEtat>(
      valueListenable: MesPistes.instance,
      builder: (context, etat, _) {
        final test = etat.testEnCours;
        if (test != null && test.commence && !test.termine) {
          return TuileTest(
            badge: const BadgeParcours(ParcoursMetiersTextes.tuileEnCours, style: StyleBadge.enCours),
            duree: ParcoursMetiersTextes.tuileEncore(test.minutesRestantes),
            texte: ParcoursMetiersTextes.tuileOuTuEnEs(test.numeroDuChoix),
            progression: test.reponses.length / TestTuPreferes.nombreDeChoix,
            action: ParcoursMetiersTextes.tuileReprendre,
            onTap: () => ouvrirLeTest(context),
          );
        }
        final aDesMetiers = etat.pistes.isNotEmpty || etat.ajouts.isNotEmpty || etat.profilRiasec != null;
        if (!aDesMetiers) return TuileTest(onTap: () => ouvrirLeTest(context));
        return FutureBuilder<DonneesParcours>(
          future: _donnees,
          builder: (context, donnees) => StoreConnector<AppState, int>(
            converter: (store) => metiersATrier(store.state, etat, donnees.data).length,
            distinct: true,
            builder: (context, aDecouvrir) => LigneMesMetiers(
              tentent: etat.quiTentent.length,
              aDecouvrir: aDecouvrir,
              onTap: () => ouvrirMesMetiers(context),
            ),
          ),
        );
      },
    );
  }
}
