import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/poc_orientation/marche_travail.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers_textes.dart';
import 'package:pass_emploi_app/poc_orientation/resume_metier.dart';
import 'package:pass_emploi_app/poc_orientation/riasec.dart';
import 'package:pass_emploi_app/poc_orientation/rome_models.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/faits_metier.dart';

// Briques des écrans du parcours « Trouve des métiers faits pour toi », dessinées d'après les maquettes du 03/12/2026
// (composants DSFR, couleurs 1jeune1solution).

// Le vert et le rose 1jeune1solution des formes décoratives et du surlignage.
const vert1j1s = DsfrColors.greenBourgeon925;
const rose1j1s = DsfrColors.purpleGlycine850;

// La couleur de la tuile d'une activité, selon sa famille de goûts.
Color couleurDeFamille(Riasec famille) => switch (famille) {
  Riasec.realiste => DsfrColors.greenTilleulVerveine950,
  Riasec.investigateur => DsfrColors.greenArchipel950,
  Riasec.artiste => DsfrColors.blueFrance925,
  Riasec.social => DsfrColors.purpleGlycine925,
  Riasec.entreprenant => DsfrColors.yellowTournesol950,
  Riasec.conventionnel => DsfrColors.greenEmeraude950,
};

/// Écran du parcours : pas de barre de titre, un lien « Retour » (et parfois « Fermer » ou « Quitter ») en haut, un
/// bloc de boutons en bas.
class ParcoursScaffold extends StatelessWidget {
  const ParcoursScaffold({super.key, required this.body, this.entete, this.bas, this.fond});

  final Widget body;
  final Widget? entete;
  final Widget? bas;
  final Color? fond;

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Theme(
      data: isDarkMode ? DsfrThemeData.dark() : DsfrThemeData.light(),
      child: Builder(
        builder: (context) {
          return Scaffold(
            backgroundColor: fond ?? DsfrColorDecisions.backgroundDefaultGrey(context),
            body: SafeArea(
              bottom: bas == null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ?entete,
                  Expanded(child: body),
                ],
              ),
            ),
            bottomNavigationBar: bas,
          );
        },
      ),
    );
  }
}

/// En-tête : « ‹ Retour » à gauche, et à droite « Fermer × », « Quitter × » ou le cœur d'un métier gardé.
class EnteteParcours extends StatelessWidget {
  const EnteteParcours({super.key, this.onRetour, this.libelleRetour = ParcoursMetiersTextes.retour, this.droite});

  final VoidCallback? onRetour;
  final String libelleRetour;
  final Widget? droite;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s2w),
        // Chaque côté prend au plus la moitié de la largeur et passe à la ligne si le texte est agrandi.
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: DsfrSpacings.s1w,
          children: [
            if (onRetour case final retour?)
              Flexible(
                child: DsfrLink(label: libelleRetour, icon: DsfrIcons.systemArrowLeftSLine, onTap: retour),
              )
            else
              const SizedBox.shrink(),
            if (droite case final droite?) Flexible(child: droite),
          ],
        ),
      ),
    );
  }
}

/// « Fermer × » ou « Quitter × ».
class LienFermer extends StatelessWidget {
  const LienFermer({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DsfrLink(
      label: label,
      icon: DsfrIcons.systemCloseLine,
      iconPosition: DsfrLinkIconPosition.end,
      size: DsfrComponentSize.sm,
      onTap: onTap,
    );
  }
}

/// Le bloc du bas : un ou deux boutons, séparé du contenu par un filet.
class BlocBas extends StatelessWidget {
  const BlocBas({super.key, required this.children, this.filet = true});

  final List<Widget> children;
  final bool filet;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundDefaultGrey(context),
        border: filet ? Border(top: BorderSide(color: DsfrColorDecisions.borderDefaultGrey(context))) : null,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(DsfrSpacings.s2w, 12, DsfrSpacings.s2w, DsfrSpacings.s3w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsfrSpacings.s1w,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// Titre de l'écran (28 px), lu comme en-tête de niveau 1.
class TitreParcours extends StatelessWidget {
  const TitreParcours(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      headingLevel: 1,
      child: Text(
        texte,
        style: DsfrTextStyle.headline2(color: DsfrColorDecisions.textTitleGrey(context)).copyWith(height: 36 / 28),
      ),
    );
  }
}

/// Titre de section (20 px), lu comme en-tête de niveau 2.
class SousTitreParcours extends StatelessWidget {
  const SousTitreParcours(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      headingLevel: 2,
      child: Text(
        texte,
        style: DsfrTextStyle.headline5(color: DsfrColorDecisions.textTitleGrey(context)).copyWith(height: 28 / 20),
      ),
    );
  }
}

/// Petit texte gris (sources, méthode, mentions de démo).
class NoteParcours extends StatelessWidget {
  const NoteParcours(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Text(
      texte,
      style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context)).copyWith(height: 20 / 12),
    );
  }
}

enum StyleBadge { pret, nouveau, recrute, recherche, enCours }

/// Badges DSFR des maquettes : « C'est prêt » (succès, coche), « Nouveau » et « Ça recrute près de chez toi » (vert
/// bourgeon), « On cherche pour toi » (vert 1jeune1solution), « En cours » (information).
class BadgeParcours extends StatelessWidget {
  const BadgeParcours(this.label, {super.key, required this.style});

  final String label;
  final StyleBadge style;

  @override
  Widget build(BuildContext context) {
    final badge = switch (style) {
      StyleBadge.pret => DsfrBadge(
        label: label,
        type: DsfrBadgeType.success,
        size: DsfrComponentSize.sm,
        withIcon: true,
      ),
      StyleBadge.nouveau || StyleBadge.recrute => DsfrBadge(
        label: label,
        type: DsfrBadgeType.custom,
        size: DsfrComponentSize.sm,
        backgroundCustomColor: DsfrColors.greenBourgeon950,
        textCustomColor: DsfrColors.greenBourgeonSun425,
      ),
      StyleBadge.recherche => DsfrBadge(
        label: label,
        type: DsfrBadgeType.custom,
        size: DsfrComponentSize.sm,
        backgroundCustomColor: vert1j1s,
        textCustomColor: DsfrColors.grey50,
      ),
      StyleBadge.enCours => DsfrBadge(
        label: label,
        type: DsfrBadgeType.custom,
        size: DsfrComponentSize.sm,
        backgroundCustomColor: DsfrColors.info950,
        textCustomColor: DsfrColors.info425,
      ),
    };
    // Le badge de flutter_dsfr ne passe pas à la ligne : il rapetisse plutôt que de déborder (texte agrandi).
    // Il garde sa largeur : à côté de la durée (tuile du test), les deux tiennent sur une ligne.
    return Align(
      alignment: Alignment.centerLeft,
      widthFactor: 1,
      child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: badge),
    );
  }
}

/// Étiquette grise (salaire, durée, conditions de travail).
class TagParcours extends StatelessWidget {
  const TagParcours(this.label, {super.key, this.icone, this.grand = false});

  final String label;
  final IconData? icone;
  final bool grand;

  @override
  Widget build(BuildContext context) {
    final couleur = DsfrColorDecisions.textTitleGrey(context);
    final style = grand
        ? DsfrTextStyle.bodySm(color: couleur).copyWith(height: 24 / 14)
        : DsfrTextStyle.bodyXs(color: couleur).copyWith(height: 20 / 12);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundContrastGrey(context),
        borderRadius: BorderRadius.circular(grand ? 16 : 12),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: grand ? 12 : 8, vertical: grand ? 4 : 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icone case final icone?) ...[
              ExcludeSemantics(child: Icon(icone, size: 14, color: couleur)),
              const SizedBox(width: 4),
            ],
            Flexible(child: Text(label, style: style)),
          ],
        ),
      ),
    );
  }
}

/// Pastille blanche en relief de l'écran « Avant de commencer » (« 24 choix », « Environ 3 min »).
class PastilleParcours extends StatelessWidget {
  const PastilleParcours({super.key, required this.icone, required this.label});

  final IconData icone;
  final String label;

  @override
  Widget build(BuildContext context) {
    final couleur = DsfrColorDecisions.textTitleGrey(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundDefaultGrey(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: DsfrColorDecisions.borderDefaultGrey(context)),
        boxShadow: const [BoxShadow(color: Color(0xffe3e3ee), offset: Offset(0, 3))],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(child: Icon(icone, size: 18, color: couleur)),
            const SizedBox(width: 6),
            Text(
              label,
              style: DsfrTextStyle.bodySmBold(color: couleur).copyWith(height: 24 / 14),
            ),
          ],
        ),
      ),
    );
  }
}

/// Les 3 étapes numérotées, reliées par un trait (1 et 3 en vert, 2 en rose).
class EtapesNumerotees extends StatelessWidget {
  const EtapesNumerotees(this.etapes, {super.key});

  final List<(String, String)> etapes;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          left: 15,
          top: 16,
          bottom: 24,
          child: Container(width: 2, color: DsfrColorDecisions.borderDefaultGrey(context)),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 18,
          children: [
            for (final (index, (titre, texte)) in etapes.indexed)
              Semantics(
                container: true,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: index == 1 ? rose1j1s : vert1j1s),
                      child: Text(
                        '${index + 1}',
                        style: DsfrTextStyle.bodyMdBold(color: DsfrColors.grey50).copyWith(height: 24 / 16),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              titre,
                              style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context))
                                  .copyWith(height: 24 / 16),
                            ),
                            Text(
                              texte,
                              style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context))
                                  .copyWith(height: 24 / 16),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Forme décorative arrondie de la maquette (« blob »), jamais lue par le lecteur d'écran.
class FormeDeco extends StatelessWidget {
  const FormeDeco({super.key, required this.largeur, required this.hauteur, required this.couleur});

  final double largeur;
  final double hauteur;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Container(
          width: largeur,
          height: hauteur,
          decoration: BoxDecoration(
            color: couleur,
            borderRadius: BorderRadius.only(
              topLeft: Radius.elliptical(largeur * 0.58, hauteur * 0.52),
              topRight: Radius.elliptical(largeur * 0.42, hauteur * 0.48),
              bottomRight: Radius.elliptical(largeur * 0.55, hauteur * 0.52),
              bottomLeft: Radius.elliptical(largeur * 0.45, hauteur * 0.48),
            ),
          ),
        ),
      ),
    );
  }
}

/// Barre de progression bleue (8 px), décorative : la progression est dite dans le texte à côté.
class BarreProgression extends StatelessWidget {
  const BarreProgression(this.valeur, {super.key});

  final double valeur;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        // Toute la largeur, même dans une colonne alignée à gauche : sinon le fond gris aurait la largeur du bleu.
        child: SizedBox(
          height: 8,
          width: double.infinity,
          child: Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: DsfrColorDecisions.backgroundContrastGrey(context))),
              // La partie bleue prend toute la hauteur : sans heightFactor, elle aurait 0 px de haut (invisible).
              FractionallySizedBox(
                widthFactor: valeur.clamp(0.0, 1.0),
                heightFactor: 1,
                alignment: AlignmentDirectional.centerStart,
                child: ColoredBox(color: DsfrColorDecisions.backgroundActionHighBlueFrance(context)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Le cœur d'un métier : contour bleu, plein quand le métier est gardé. Un bouton à deux états (« Ça me tente »).
class BoutonCoeur extends StatelessWidget {
  const BoutonCoeur({super.key, required this.actif, required this.metier, required this.onPressed, this.taille = 44});

  final bool actif;
  final String metier;
  final VoidCallback? onPressed;
  final double taille;

  @override
  Widget build(BuildContext context) {
    final bleu = DsfrColorDecisions.backgroundActionHighBlueFrance(context);
    return Semantics(
      button: true,
      toggled: actif,
      label: ParcoursMetiersTextes.coeur(metier),
      excludeSemantics: true,
      onTap: onPressed,
      child: Material(
        color: actif ? bleu : DsfrColorDecisions.backgroundDefaultGrey(context),
        shape: RoundedRectangleBorder(side: BorderSide(color: DsfrColorDecisions.borderActionHighBlueFrance(context))),
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: taille,
            height: taille,
            child: Icon(
              actif ? DsfrIcons.healthHeartFill : DsfrIcons.healthHeartLine,
              size: 20,
              color: actif ? DsfrColorDecisions.textInvertedBlueFrance(context) : bleu,
            ),
          ),
        ),
      ),
    );
  }
}

/// La raison qui accompagne un métier « À découvrir » (« D'après tes choix », « Ton conseiller te le suggère »).
class PourquoiMetier {
  const PourquoiMetier(this.icone, this.texte);

  final IconData? icone;
  final String texte;
}

/// Carte d'un métier : titre (ouvre la fiche), phrase du quotidien, salaire, « Ça recrute », cœur. Pour un métier
/// gardé, la phrase laisse place à sa prochaine étape, en bas de la carte.
class CarteMetier extends StatefulWidget {
  const CarteMetier({
    super.key,
    required this.metier,
    required this.garde,
    required this.onCoeur,
    required this.onOuvrir,
    this.marche,
    this.demo = false,
    this.pourquoi,
    this.prochaineEtape,
  });

  final RomeMetierResume metier;
  final bool garde;
  final VoidCallback onCoeur;
  final VoidCallback onOuvrir;
  final MarcheTravail? marche;
  final bool demo;
  final PourquoiMetier? pourquoi;
  final String? prochaineEtape;

  @override
  State<CarteMetier> createState() => _CarteMetierState();
}

class _CarteMetierState extends State<CarteMetier> {
  late Future<RomeFicheMetier?> _fiche = ficheSiDisponible(widget.metier.code, demo: widget.demo);

  @override
  void didUpdateWidget(covariant CarteMetier oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.metier.code != widget.metier.code) _fiche = ficheSiDisponible(widget.metier.code, demo: widget.demo);
  }

  @override
  Widget build(BuildContext context) {
    final chiffres = widget.marche?.chiffres(widget.metier.code);
    final recrute = widget.marche?.caRecrute(widget.metier.code) ?? false;
    final salaire = (chiffres?.salaireMin, chiffres?.salaireMax);
    final bleu = DsfrColorDecisions.textActionHighBlueFrance(context);
    final prochaineEtape = widget.prochaineEtape;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundDefaultGrey(context),
        border: Border.all(color: DsfrColorDecisions.borderDefaultGrey(context)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(DsfrSpacings.s2w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsfrSpacings.s1w,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (widget.pourquoi case final pourquoi?)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 2),
                                child: Row(
                                  children: [
                                    if (pourquoi.icone case final icone?) ...[
                                      ExcludeSemantics(
                                        child: Icon(
                                          icone,
                                          size: 14,
                                          color: DsfrColorDecisions.textMentionGrey(context),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                    ],
                                    Flexible(
                                      child: Text(
                                        pourquoi.texte,
                                        style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context))
                                            .copyWith(height: 20 / 12),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            // Le titre ouvre la fiche du métier : c'est un lien, lu comme tel.
                            Semantics(
                              link: true,
                              headingLevel: 3,
                              onTap: widget.onOuvrir,
                              child: InkWell(
                                onTap: widget.onOuvrir,
                                child: Text(
                                  widget.metier.libelle,
                                  style: DsfrTextStyle.bodyMdBold(color: bleu).copyWith(height: 24 / 16),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      BoutonCoeur(actif: widget.garde, metier: widget.metier.libelle, onPressed: widget.onCoeur),
                    ],
                  ),
                  if (prochaineEtape == null)
                    FutureBuilder<RomeFicheMetier?>(
                      future: _fiche,
                      builder: (context, snapshot) {
                        final phrase = snapshot.data == null ? null : phraseDuMetier(snapshot.data!);
                        if (phrase == null) return const SizedBox.shrink();
                        return Text(
                          phrase,
                          style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context))
                              .copyWith(height: 24 / 14),
                        );
                      },
                    ),
                  if (salaire case (final min?, final max?))
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TagParcours(
                        ParcoursMetiersTextes.salaire(nombreFrancais(min), nombreFrancais(max)),
                        icone: DsfrIcons.financeMoneyEuroCircleLine,
                      ),
                    ),
                  if (recrute) const BadgeParcours(ParcoursMetiersTextes.caRecrute, style: StyleBadge.recrute),
                ],
              ),
            ),
            if (prochaineEtape != null)
              Material(
                color: DsfrColorDecisions.backgroundAltBlueFrance(context),
                child: InkWell(
                  onTap: widget.onOuvrir,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: DsfrColorDecisions.borderDefaultGrey(context))),
                    ),
                    child: Semantics(
                      button: true,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s2w, vertical: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                prochaineEtape,
                                style: DsfrTextStyle.bodySmBold(color: bleu).copyWith(height: 24 / 14),
                              ),
                            ),
                            const SizedBox(width: DsfrSpacings.s1w),
                            ExcludeSemantics(child: Icon(DsfrIcons.systemArrowRightSLine, size: 20, color: bleu)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// La tuile du test (plan d'action, assistant) : badge, durée, titre, phrase, « C'est parti → », formes décoratives.
class TuileTest extends StatelessWidget {
  const TuileTest({
    super.key,
    required this.onTap,
    this.badge = const BadgeParcours(ParcoursMetiersTextes.tuileNouveau, style: StyleBadge.nouveau),
    this.duree = ParcoursMetiersTextes.tuileDuree,
    this.texte = ParcoursMetiersTextes.tuileTexte,
    this.action = ParcoursMetiersTextes.tuileCommencer,
    this.progression,
    this.avecFormes = true,
  });

  final VoidCallback onTap;
  final Widget badge;
  final String duree;
  final String texte;
  final String action;
  final double? progression;
  final bool avecFormes;

  @override
  Widget build(BuildContext context) {
    final bleu = DsfrColorDecisions.textActionHighBlueFrance(context);
    return Semantics(
      button: true,
      child: Material(
        color: DsfrColorDecisions.backgroundDefaultGrey(context),
        shape: RoundedRectangleBorder(
          side: BorderSide(color: DsfrColorDecisions.borderActionHighBlueFrance(context)),
          borderRadius: BorderRadius.circular(4),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              if (avecFormes) ...[
                const Positioned(right: -30, top: -36, child: FormeDeco(largeur: 92, hauteur: 92, couleur: vert1j1s)),
                const Positioned(
                  right: -22,
                  bottom: -30,
                  child: FormeDeco(largeur: 64, hauteur: 64, couleur: rose1j1s),
                ),
              ],
              Padding(
                padding: const EdgeInsets.all(DsfrSpacings.s2w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: DsfrSpacings.s1w,
                      runSpacing: DsfrSpacings.s1w,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        badge,
                        TagParcours(duree, icone: DsfrIcons.systemTimeLine),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 270),
                      child: Text(
                        ParcoursMetiersTextes.tuileTitre,
                        style: DsfrTextStyle.headline6(color: DsfrColorDecisions.textTitleGrey(context))
                            .copyWith(height: 28 / 18),
                      ),
                    ),
                    const SizedBox(height: 4),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 290),
                      child: Text(
                        texte,
                        style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context))
                            .copyWith(height: 24 / 14),
                      ),
                    ),
                    if (progression case final progression?) ...[
                      const SizedBox(height: 10),
                      BarreProgression(progression),
                      const SizedBox(height: 2),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          action,
                          style: DsfrTextStyle.bodyMdMedium(color: bleu).copyWith(height: 24 / 16),
                        ),
                        const SizedBox(width: 8),
                        ExcludeSemantics(child: Icon(DsfrIcons.systemArrowRightLine, size: 20, color: bleu)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tuile fine (titre, phrase, flèche) : « Envie de préciser ? », « Tu ne sais pas quoi chercher ? ».
class TuileFine extends StatelessWidget {
  const TuileFine({super.key, required this.titre, required this.texte, required this.onTap});

  final String titre;
  final String texte;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Material(
        color: DsfrColorDecisions.backgroundDefaultGrey(context),
        shape: RoundedRectangleBorder(
          side: BorderSide(color: DsfrColorDecisions.borderActionHighBlueFrance(context)),
          borderRadius: BorderRadius.circular(4),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s2w, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titre,
                        style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context))
                            .copyWith(height: 24 / 16),
                      ),
                      Text(
                        texte,
                        style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context))
                            .copyWith(height: 24 / 14),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ExcludeSemantics(
                  child: Icon(
                    DsfrIcons.systemArrowRightLine,
                    size: 24,
                    color: DsfrColorDecisions.textActionHighBlueFrance(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Une ligne d'une fenêtre de choix (« Refaire mes choix », « Choisir ce que j'aime »…) : pictogramme, titre, phrase.
class LigneChoix extends StatelessWidget {
  const LigneChoix({super.key, required this.icone, required this.titre, required this.texte, required this.onTap});

  final IconData icone;
  final String titre;
  final String texte;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bleu = DsfrColorDecisions.textActionHighBlueFrance(context);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: DsfrColorDecisions.borderDefaultGrey(context))),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: DsfrSpacings.s1w),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: DsfrColorDecisions.backgroundActionLowBlueFrance(context),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icone, size: 20, color: bleu),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          titre,
                          style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context))
                              .copyWith(height: 24 / 16),
                        ),
                        Text(
                          texte,
                          style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context))
                              .copyWith(height: 24 / 14),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: DsfrSpacings.s1w),
                  ExcludeSemantics(child: Icon(DsfrIcons.systemArrowRightSLine, size: 24, color: bleu)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// « Mes métiers » dans l'objectif « Découvrir des métiers » : le cœur, le nombre de métiers gardés et à découvrir.
class LigneMesMetiers extends StatelessWidget {
  const LigneMesMetiers({super.key, required this.tentent, required this.aDecouvrir, required this.onTap});

  final int tentent;
  final int aDecouvrir;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bleu = DsfrColorDecisions.backgroundActionHighBlueFrance(context);
    return Semantics(
      button: true,
      child: Material(
        color: DsfrColorDecisions.backgroundDefaultGrey(context),
        shape: RoundedRectangleBorder(
          side: BorderSide(color: DsfrColorDecisions.borderActionHighBlueFrance(context)),
          borderRadius: BorderRadius.circular(4),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s2w, vertical: 12),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 40,
                    height: 40,
                    color: bleu,
                    child: Icon(
                      DsfrIcons.healthHeartFill,
                      size: 20,
                      color: DsfrColorDecisions.textInvertedBlueFrance(context),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ParcoursMetiersTextes.mesMetiers,
                        style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context))
                            .copyWith(height: 24 / 16),
                      ),
                      Text(
                        ParcoursMetiersTextes.mesMetiersResume(tentent, aDecouvrir),
                        style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textTitleGrey(context))
                            .copyWith(height: 24 / 14),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: DsfrSpacings.s1w),
                ExcludeSemantics(
                  child: Icon(
                    DsfrIcons.systemArrowRightSLine,
                    size: 24,
                    color: DsfrColorDecisions.textActionHighBlueFrance(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Alerte DSFR courte avec un lien d'action : « « Réceptionniste » est retiré de ta liste. Annuler », ou « Ajouté à
/// ton plan d'action… Voir mon plan ». Annoncée au lecteur d'écran dès qu'elle paraît.
class AlerteParcours extends StatelessWidget {
  const AlerteParcours({
    super.key,
    required this.succes,
    required this.texte,
    this.titre,
    this.action,
    this.iconeAction,
    this.onAction,
  });

  final bool succes;
  final String? titre;
  final String texte;
  final String? action;
  final IconData? iconeAction;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final couleur = succes
        ? DsfrColorDecisions.borderPlainSuccess(context)
        : DsfrColorDecisions.borderPlainInfo(context);
    final lien = switch ((action, onAction)) {
      (final action?, final onAction?) => DsfrLink(
        label: action,
        icon: iconeAction ?? DsfrIcons.systemArrowRightSLine,
        iconPosition: iconeAction == null ? DsfrLinkIconPosition.end : DsfrLinkIconPosition.start,
        size: DsfrComponentSize.sm,
        onTap: onAction,
      ),
      _ => null,
    };
    return Semantics(
      liveRegion: true,
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: DsfrColorDecisions.backgroundDefaultGrey(context),
          border: Border.all(color: couleur),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 40,
                  color: couleur,
                  alignment: Alignment.topCenter,
                  padding: const EdgeInsets.only(top: 12),
                  child: Icon(
                    succes ? DsfrIcons.systemCheckLine : DsfrIcons.systemInformationLine,
                    size: 20,
                    color: DsfrColors.grey1000,
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s2w, vertical: 12),
                  child: titre == null
                      ? Row(
                          children: [
                            Expanded(child: _texte(context)),
                            if (lien != null) ...[const SizedBox(width: 12), lien],
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 4,
                          children: [
                            Text(
                              titre!,
                              style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context))
                                  .copyWith(height: 24 / 16),
                            ),
                            _texte(context),
                            ?lien,
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _texte(BuildContext context) {
    return Text(
      texte,
      style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context)).copyWith(height: 24 / 14),
    );
  }
}

/// « « Réceptionniste » est retiré de ta liste. ↶ Annuler »
class AlerteRetrait extends StatelessWidget {
  const AlerteRetrait({super.key, required this.retrait, required this.onAnnuler});

  final RetraitAnnulable retrait;
  final VoidCallback onAnnuler;

  @override
  Widget build(BuildContext context) {
    return AlerteParcours(
      succes: false,
      texte: ParcoursMetiersTextes.retire(retrait.metier.libelle),
      action: ParcoursMetiersTextes.annuler,
      iconeAction: DsfrIcons.systemArrowGoBackLine,
      onAction: onAnnuler,
    );
  }
}
