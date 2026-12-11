import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/pages/accueil/invite/invite_action_plan_section.dart';
import 'package:pass_emploi_app/poc_aides/poc_aides_jeunes.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_modele.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/utils/date_extensions.dart';
import 'package:pass_emploi_app/widgets/a11y/external_link_semantics.dart';
import 'package:pass_emploi_app/widgets/dsfr/emoji_tile.dart';

// POC « assistant IA » : ce que l'assistant montre sous ses réponses. Chaque service proposé est une action du plan,
// avec son état : « Dans ton plan », « Fait » ou « Ajouter à mon plan ».

/// Où en est, dans le plan du jeune, l'action montrée par une carte.
enum PocAssistantEtatService { dansLePlan, fait, aAjouter }

class _Cadre extends StatelessWidget {
  const _Cadre({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundDefaultGrey(context),
        borderRadius: BorderRadius.circular(DsfrSpacings.s1w),
        border: Border.all(color: DsfrColorDecisions.borderDefaultGrey(context)),
      ),
      child: Padding(padding: const EdgeInsets.all(DsfrSpacings.s3v), child: child),
    );
  }
}

/// Étiquette d'information, grise : elle ne se touche pas.
class _Etiquette extends StatelessWidget {
  const _Etiquette(this.libelle, {this.icone});

  final String libelle;
  final IconData? icone;

  @override
  Widget build(BuildContext context) {
    return DsfrTag(
      label: libelle,
      size: DsfrComponentSize.sm,
      icon: icone,
      backgroundColor: DsfrColorDecisions.backgroundContrastGrey(context),
      textColor: DsfrColorDecisions.textLabelGrey(context),
    );
  }
}

/// Une action du plan (ou du référentiel), avec le service qui la porte.
class PocAssistantCarteService extends StatelessWidget {
  const PocAssistantCarteService({
    super.key,
    required this.service,
    required this.etat,
    required this.onOuvrir,
    required this.onFait,
    required this.onAjouter,
  });

  final PocAssistantService service;
  final PocAssistantEtatService etat;

  /// Ouvre le site du service, ou l'écran de l'application.
  final VoidCallback onOuvrir;

  /// « C'est fait », pour un conseil : il n'y a rien à ouvrir.
  final VoidCallback onFait;
  final VoidCallback onAjouter;

  bool get _aUnLien => service.type == ActionPlanActionKind.link && (service.url?.isNotEmpty ?? false);

  bool get _aUnEcran => service.ecran != null;

  String? get _source {
    if (_aUnEcran) return PocAssistantTextes.dansLApplication;
    if (_aUnLien) return service.nomService;
    return service.nomService ?? PocAssistantTextes.conseil;
  }

  @override
  Widget build(BuildContext context) {
    final source = _source;
    final principal = _boutonPrincipal();
    return _Cadre(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (source != null) ...[
            Text(source, style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context))),
            const SizedBox(height: DsfrSpacings.s0v5),
          ],
          Text(service.libelle, style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context))),
          const SizedBox(height: DsfrSpacings.s3v),
          Wrap(
            spacing: DsfrSpacings.s3v,
            runSpacing: DsfrSpacings.s1w,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [?principal, _etat()],
          ),
        ],
      ),
    );
  }

  Widget? _boutonPrincipal() {
    // Une action déjà faite reste consultable, sans prendre la place du bouton principal.
    final variante = etat == PocAssistantEtatService.fait ? DsfrButtonVariant.secondary : DsfrButtonVariant.primary;
    if (_aUnEcran) {
      return DsfrButton(
        label: _libelleEcran(service.ecran!),
        icon: DsfrIcons.systemArrowRightSLine,
        iconLocation: DsfrButtonIconLocation.right,
        variant: variante,
        size: DsfrComponentSize.md,
        onPressed: onOuvrir,
      );
    }
    if (_aUnLien) {
      // A11y 5.1 : rôle lien, nommé par le service (« Ouvrir » seul ne dit pas quoi).
      return ExternalLinkSemantics(
        label: PocAssistantTextes.ouvrirA11y(service.nomService ?? service.libelle),
        url: service.url,
        onTap: onOuvrir,
        child: DsfrButton(
          label: PocAssistantTextes.ouvrir,
          // POC Aides Jeunes : le simulateur s'ouvre dans l'app, pas dans le navigateur.
          icon: pocEstLeSimulateurAidesJeunes(service.url)
              ? DsfrIcons.systemArrowRightSLine
              : DsfrIcons.systemExternalLinkLine,
          iconLocation: DsfrButtonIconLocation.right,
          variant: variante,
          size: DsfrComponentSize.md,
          onPressed: onOuvrir,
        ),
      );
    }
    if (etat != PocAssistantEtatService.dansLePlan) return null;
    return DsfrButton(
      label: PocAssistantTextes.cestFait,
      icon: DsfrIcons.systemCheckLine,
      variant: DsfrButtonVariant.primary,
      size: DsfrComponentSize.md,
      onPressed: onFait,
    );
  }

  Widget _etat() {
    return switch (etat) {
      PocAssistantEtatService.dansLePlan => const DsfrBadge(
        label: PocAssistantTextes.dansTonPlan,
        type: DsfrBadgeType.success,
        size: DsfrComponentSize.sm,
        withIcon: true,
      ),
      PocAssistantEtatService.fait => const DsfrBadge(
        label: PocAssistantTextes.fait,
        type: DsfrBadgeType.success,
        size: DsfrComponentSize.sm,
        withIcon: true,
      ),
      PocAssistantEtatService.aAjouter => DsfrButton(
        label: PocAssistantTextes.ajouterAuPlan,
        icon: DsfrIcons.systemAddLine,
        variant: DsfrButtonVariant.secondary,
        size: DsfrComponentSize.md,
        onPressed: onAjouter,
      ),
    };
  }
}

String _libelleEcran(ActionPlanScreen ecran) => switch (ecran) {
  ActionPlanScreen.offresImmersions => PocAssistantTextes.voirOffresImmersion,
  ActionPlanScreen.offresEmploi => PocAssistantTextes.voirOffresEmploi,
  ActionPlanScreen.offresAlternance => PocAssistantTextes.voirOffresAlternance,
  ActionPlanScreen.offresServiceCivique => PocAssistantTextes.voirOffresServiceCivique,
  ActionPlanScreen.evenements => PocAssistantTextes.voirEvenements,
};

/// Essai « Albert » : la recherche que l'assistant a comprise (quoi, avec quels mots, où), et le bouton qui ouvre
/// l'écran de recherche de l'application.
class PocAssistantCarteRecherche extends StatelessWidget {
  const PocAssistantCarteRecherche({super.key, required this.recherche, required this.onVoir});

  final PocAssistantRechercheComprise recherche;
  final VoidCallback onVoir;

  String get _titre => switch (recherche.type) {
    PocAssistantTypeRecherche.offresEmploi => PocAssistantTextes.rechercheOffresEmploi,
    PocAssistantTypeRecherche.offresAlternance => PocAssistantTextes.rechercheOffresAlternance,
    PocAssistantTypeRecherche.offresServiceCivique => PocAssistantTextes.rechercheServiceCivique,
    PocAssistantTypeRecherche.immersion => PocAssistantTextes.rechercheImmersion,
    PocAssistantTypeRecherche.evenements => PocAssistantTextes.rechercheEvenements,
  };

  @override
  Widget build(BuildContext context) {
    final motsCles = recherche.motsCles.trim();
    final commune = recherche.commune.trim();
    return _Cadre(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            PocAssistantTextes.rechercheSurtitre,
            style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context)),
          ),
          const SizedBox(height: DsfrSpacings.s0v5),
          Text(_titre, style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context))),
          if (motsCles.isNotEmpty || commune.isNotEmpty) ...[
            const SizedBox(height: DsfrSpacings.s1w),
            Wrap(
              spacing: DsfrSpacings.s1v5,
              runSpacing: DsfrSpacings.s1v5,
              children: [
                if (motsCles.isNotEmpty) _Etiquette(motsCles, icone: DsfrIcons.systemSearchLine),
                if (commune.isNotEmpty) _Etiquette(commune, icone: DsfrIcons.mapMapPin2Line),
              ],
            ),
          ],
          const SizedBox(height: DsfrSpacings.s3v),
          DsfrButton(
            label: _libelleEcran(recherche.type.ecran),
            icon: DsfrIcons.systemArrowRightSLine,
            iconLocation: DsfrButtonIconLocation.right,
            variant: DsfrButtonVariant.primary,
            size: DsfrComponentSize.md,
            onPressed: onVoir,
          ),
        ],
      ),
    );
  }
}

/// Essai « Albert » : les conseils sur le CV envoyé en photo. Chaque conseil dit quoi changer et donne un exemple de
/// formulation à reprendre : le jeune corrige son CV lui-même.
class PocAssistantCarteAvisCv extends StatelessWidget {
  const PocAssistantCarteAvisCv({super.key, required this.avis});

  final PocAssistantPieceAvisCv avis;

  @override
  Widget build(BuildContext context) {
    final question = avis.question;
    final mention = DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context));
    return _Cadre(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(PocAssistantTextes.cvAvisSurtitre, style: mention),
          const SizedBox(height: DsfrSpacings.s0v5),
          Semantics(
            headingLevel: 3,
            child: Text(
              PocAssistantTextes.cvConseils(avis.conseils.length),
              style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context)),
            ),
          ),
          for (final (rang, conseil) in avis.conseils.indexed) ...[
            const SizedBox(height: DsfrSpacings.s3v),
            _Conseil(numero: rang + 1, conseil: conseil),
          ],
          if (question != null) ...[
            const SizedBox(height: DsfrSpacings.s2w),
            _Rubrique(titre: PocAssistantTextes.cvQuestion, texte: question),
          ],
          const SizedBox(height: DsfrSpacings.s2w),
          if (avis.finNonLue) ...[
            Text(PocAssistantTextes.cvFinNonLue, style: mention),
            const SizedBox(height: DsfrSpacings.s1v),
          ],
          Text(PocAssistantTextes.cvEtApres, style: mention),
        ],
      ),
    );
  }
}

class _Conseil extends StatelessWidget {
  const _Conseil({required this.numero, required this.conseil});

  final int numero;
  final PocAssistantConseilCv conseil;

  @override
  Widget build(BuildContext context) {
    final exemple = conseil.exemple;
    final texte = DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: DsfrSpacings.s3w,
          child: Text(
            '$numero.',
            style: DsfrTextStyle.bodySmBold(color: DsfrColorDecisions.textActionHighBlueFrance(context)),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(conseil.quoi, style: texte),
              if (exemple != null) ...[
                const SizedBox(height: DsfrSpacings.s1v5),
                // La formulation à reprendre se détache du conseil, comme une citation.
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: DsfrColorDecisions.backgroundAltGrey(context),
                    border: Border(
                      left: BorderSide(color: DsfrColorDecisions.borderDefaultBlueFrance(context), width: 2),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s3v, vertical: DsfrSpacings.s1w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          PocAssistantTextes.cvExemple,
                          style: DsfrTextStyle.bodyXsBold(color: DsfrColorDecisions.textMentionGrey(context)),
                        ),
                        Text(exemple, style: texte),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Un petit titre et son texte, dans une carte de l'essai « Albert ».
class _Rubrique extends StatelessWidget {
  const _Rubrique({required this.titre, required this.texte});

  final String titre;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titre, style: DsfrTextStyle.bodySmBold(color: DsfrColorDecisions.textTitleGrey(context))),
        const SizedBox(height: DsfrSpacings.s0v5),
        Text(texte, style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context))),
      ],
    );
  }
}

/// Essai « Albert » : le bilan d'un entraînement à un entretien. Ce que le jeune a bien fait, le point à travailler
/// en priorité, et un encouragement.
class PocAssistantCarteBilanEntretien extends StatelessWidget {
  const PocAssistantCarteBilanEntretien({super.key, required this.bilan});

  final PocAssistantBilanEntretien bilan;

  @override
  Widget build(BuildContext context) {
    final encouragement = bilan.encouragement;
    return _Cadre(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            headingLevel: 3,
            child: Text(
              PocAssistantTextes.entretienBilanSurtitre,
              style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context)),
            ),
          ),
          const SizedBox(height: DsfrSpacings.s3v),
          _Rubrique(titre: PocAssistantTextes.entretienPointsForts, texte: bilan.pointsForts),
          const SizedBox(height: DsfrSpacings.s3v),
          _Rubrique(titre: PocAssistantTextes.entretienATravailler, texte: bilan.aTravailler),
          if (encouragement != null) ...[
            const SizedBox(height: DsfrSpacings.s3v),
            Text(encouragement, style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context))),
          ],
        ],
      ),
    );
  }
}

/// L'avancement d'un objectif, comme sur l'accueil : sa tuile, son titre, « 1/6 ».
class PocAssistantLigneProgression extends StatelessWidget {
  const PocAssistantLigneProgression(this.piece, {super.key});

  final PocAssistantPieceProgression piece;

  @override
  Widget build(BuildContext context) {
    final complet = piece.total > 0 && piece.faites == piece.total;
    // A11y : une seule phrase, avec l'avancement en toutes lettres.
    return Semantics(
      container: true,
      label: '${piece.titre}, ${Strings.inviteAccueilProgressA11y(piece.faites, piece.total)}',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: DsfrColorDecisions.backgroundAltBlueFrance(context),
          borderRadius: BorderRadius.circular(DsfrSpacings.s1w),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s3v, vertical: DsfrSpacings.s1w),
          child: Row(
            children: [
              EmojiTile(
                emoji: actionPlanEmojiForTheme(piece.theme),
                backgroundColor: actionPlanColorForTheme(piece.theme),
                size: 36,
                emojiSize: 18,
                borderRadius: 10,
              ),
              const SizedBox(width: DsfrSpacings.s3v),
              Expanded(
                child: Text(
                  piece.titre,
                  style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textTitleBlueFrance(context)),
                ),
              ),
              const SizedBox(width: DsfrSpacings.s1w),
              DsfrBadge(
                label: Strings.inviteAccueilProgressBadge(piece.faites, piece.total),
                type: complet ? DsfrBadgeType.success : DsfrBadgeType.news,
                size: DsfrComponentSize.sm,
                withIcon: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Une offre d'emploi : toute la carte ouvre sa fiche.
class PocAssistantCarteOffre extends StatefulWidget {
  const PocAssistantCarteOffre({super.key, required this.offre, required this.onTap});

  final PocAssistantOffre offre;
  final VoidCallback onTap;

  @override
  State<PocAssistantCarteOffre> createState() => _PocAssistantCarteOffreState();
}

class _PocAssistantCarteOffreState extends State<PocAssistantCarteOffre> {
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    final offre = widget.offre;
    final lieu = [offre.entreprise, offre.lieu].nonNulls.where((texte) => texte.isNotEmpty).join(' · ');
    final detail = DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context));
    final rayon = BorderRadius.circular(DsfrSpacings.s1w);
    // A11y : un seul bouton, qui lit l'offre en une phrase.
    return Semantics(
      container: true,
      button: true,
      label: [
        offre.titre,
        if (lieu.isNotEmpty) lieu,
        if (offre.contrat.isNotEmpty) offre.contrat,
        if (offre.debutantAccepte) PocAssistantTextes.debutantAccepte,
      ].join(', '),
      onTap: widget.onTap,
      excludeSemantics: true,
      child: DsfrFocusWidget(
        isFocused: _focus,
        borderRadius: rayon,
        child: Material(
          color: DsfrColorDecisions.backgroundDefaultGrey(context),
          shape: RoundedRectangleBorder(
            borderRadius: rayon,
            side: BorderSide(color: DsfrColorDecisions.borderDefaultGrey(context)),
          ),
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: rayon,
            focusColor: DsfrColorDecisions.backgroundTransparent(context),
            onFocusChange: (focus) => setState(() => _focus = focus),
            child: Padding(
              padding: const EdgeInsets.all(DsfrSpacings.s3v),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          offre.titre,
                          style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context)),
                        ),
                        if (lieu.isNotEmpty) Text(lieu, style: detail),
                        if (offre.contrat.isNotEmpty) Text(offre.contrat, style: detail),
                        if (offre.debutantAccepte) ...[
                          const SizedBox(height: DsfrSpacings.s1v),
                          const _Etiquette(PocAssistantTextes.debutantAccepte),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: DsfrSpacings.s1w),
                  Icon(
                    DsfrIcons.systemArrowRightSLine,
                    color: DsfrColorDecisions.textActionHighBlueFrance(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Un événement que l'assistant propose pour un objectif du plan.
class PocAssistantCarteEvenement extends StatelessWidget {
  const PocAssistantCarteEvenement({super.key, required this.evenement, required this.onVoir});

  final PocAssistantEvenement evenement;
  final VoidCallback onVoir;

  @override
  Widget build(BuildContext context) {
    final organisateur = evenement.organisateur;
    final couleur = DsfrColorDecisions.textDefaultGrey(context);
    return _Cadre(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: DsfrSpacings.s1v5,
            runSpacing: DsfrSpacings.s1v5,
            children: [
              if (evenement.aDistance) const _Etiquette(PocAssistantTextes.aDistance, icone: DsfrIcons.mediaLiveLine),
              if (organisateur != null && organisateur.isNotEmpty) _Etiquette(organisateur),
            ],
          ),
          const SizedBox(height: DsfrSpacings.s1w),
          Text(evenement.titre, style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context))),
          const SizedBox(height: DsfrSpacings.s0v5),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: DsfrSpacings.s1v),
                child: ExcludeSemantics(child: Icon(DsfrIcons.systemTimeLine, size: 16, color: couleur)),
              ),
              const SizedBox(width: DsfrSpacings.s1v5),
              Expanded(
                child: Text(pocAssistantCreneau(evenement), style: DsfrTextStyle.bodySm(color: couleur)),
              ),
            ],
          ),
          const SizedBox(height: DsfrSpacings.s3v),
          DsfrButton(
            label: PocAssistantTextes.voirEvenement,
            icon: DsfrIcons.systemArrowRightSLine,
            iconLocation: DsfrButtonIconLocation.right,
            variant: DsfrButtonVariant.primary,
            size: DsfrComponentSize.md,
            onPressed: onVoir,
          ),
        ],
      ),
    );
  }
}

/// « Jeudi 10 décembre · 10 h - 11 h »
String pocAssistantCreneau(PocAssistantEvenement evenement) {
  String heure(DateTime date) {
    return date.minute == 0 ? '${date.hour} h' : '${date.hour} h ${date.minute.toString().padLeft(2, '0')}';
  }

  final jour = evenement.debut.toDayOfWeekWithFullMonth();
  final jourAvecMajuscule = jour.isEmpty ? jour : jour[0].toUpperCase() + jour.substring(1);
  return '$jourAvecMajuscule · ${heure(evenement.debut)} - ${heure(evenement.fin)}';
}

/// Un objectif absent du plan, que l'assistant propose d'ajouter « en parlant ».
class PocAssistantCarteObjectif extends StatelessWidget {
  const PocAssistantCarteObjectif({
    super.key,
    required this.objectif,
    required this.reponse,
    required this.onAjouter,
    required this.onRefuser,
  });

  static const _actionsMontrees = 3;

  final PocAssistantObjectifPropose objectif;

  /// null = pas encore de réponse ; vrai = ajouté au plan ; faux = refusé.
  final bool? reponse;
  final VoidCallback onAjouter;
  final VoidCallback onRefuser;

  @override
  Widget build(BuildContext context) {
    final montrees = objectif.actions.take(_actionsMontrees).toList();
    final autres = objectif.actions.length - montrees.length;
    return _Cadre(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              EmojiTile(
                emoji: actionPlanEmojiForTheme(objectif.theme),
                backgroundColor: actionPlanColorForTheme(objectif.theme),
                size: 48,
                emojiSize: 24,
                borderRadius: 15,
              ),
              const SizedBox(width: DsfrSpacings.s3v),
              Expanded(
                child: Text(
                  objectif.titre,
                  style: DsfrTextStyle.bodyLg(color: DsfrColorDecisions.textTitleBlueFrance(context)),
                ),
              ),
            ],
          ),
          const SizedBox(height: DsfrSpacings.s1w),
          for (final action in montrees) _Puce(action),
          if (autres > 0)
            Text(
              PocAssistantTextes.autresSuggestions(autres),
              style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textMentionGrey(context)),
            ),
          const SizedBox(height: DsfrSpacings.s3v),
          if (reponse == null) ...[
            DsfrButton(
              label: PocAssistantTextes.ajouterAuPlan,
              icon: DsfrIcons.systemAddLine,
              variant: DsfrButtonVariant.primary,
              size: DsfrComponentSize.md,
              onPressed: onAjouter,
            ),
            const SizedBox(height: DsfrSpacings.s1v),
            DsfrButton(
              label: PocAssistantTextes.nonMerci,
              variant: DsfrButtonVariant.tertiaryWithoutBorder,
              size: DsfrComponentSize.md,
              onPressed: onRefuser,
            ),
          ] else if (reponse == true)
            const Align(
              alignment: Alignment.centerLeft,
              child: DsfrBadge(
                label: PocAssistantTextes.dansTonPlan,
                type: DsfrBadgeType.success,
                size: DsfrComponentSize.sm,
                withIcon: true,
              ),
            ),
        ],
      ),
    );
  }
}

class _Puce extends StatelessWidget {
  const _Puce(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(DsfrSpacings.s0v5, 10, DsfrSpacings.s1w, 0),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: DsfrColorDecisions.textActionHighBlueFrance(context),
              shape: BoxShape.circle,
            ),
            child: const SizedBox.square(dimension: 5),
          ),
        ),
        Expanded(
          child: Text(texte, style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context))),
        ),
      ],
    );
  }
}

/// Lien souligné sous une carte ou dans le message de sécurité, avec une zone de toucher de 44 px.
class PocAssistantLienFil extends StatelessWidget {
  const PocAssistantLienFil({super.key, required this.libelle, required this.icone, required this.onTap, this.url});

  final String libelle;
  final IconData icone;
  final VoidCallback onTap;

  /// Adresse ouverte hors de l'application, quand il y en a une : elle donne le rôle « lien » sur Android.
  final String? url;

  @override
  Widget build(BuildContext context) {
    final lien = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Align(
        alignment: Alignment.centerLeft,
        widthFactor: 1,
        child: DsfrLink(
          label: libelle,
          icon: icone,
          iconPosition: DsfrLinkIconPosition.end,
          size: DsfrComponentSize.sm,
          onTap: onTap,
        ),
      ),
    );
    if (url == null) return lien;
    return ExternalLinkSemantics(label: libelle, url: url, onTap: onTap, child: lien);
  }
}

/// Message de sécurité : fixe, jamais rédigé par l'assistant. Des numéros à appeler, et le conseiller.
class PocAssistantBlocSecurite extends StatelessWidget {
  const PocAssistantBlocSecurite({
    super.key,
    required this.onAppeler3114,
    required this.onAppeler15,
    required this.onFilSante,
    required this.onEcrireConseiller,
  });

  static const filSanteUrl = 'https://www.filsantejeunes.com/';

  final VoidCallback onAppeler3114;
  final VoidCallback onAppeler15;
  final VoidCallback onFilSante;
  final VoidCallback onEcrireConseiller;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundAltBlueFrance(context),
        borderRadius: BorderRadius.circular(DsfrSpacings.s1w),
      ),
      child: Padding(
        padding: const EdgeInsets.all(DsfrSpacings.s2w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              headingLevel: 3,
              child: Text(
                PocAssistantTextes.securiteTitre,
                style: DsfrTextStyle.headline5(color: DsfrColorDecisions.textTitleGrey(context)),
              ),
            ),
            const SizedBox(height: DsfrSpacings.s1v),
            Text(
              PocAssistantTextes.securiteTexte,
              style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context)),
            ),
            const SizedBox(height: DsfrSpacings.s3v),
            Wrap(
              spacing: DsfrSpacings.s1w,
              runSpacing: DsfrSpacings.s1w,
              children: [
                ExternalLinkSemantics(
                  label: PocAssistantTextes.securiteAppeler3114,
                  url: 'tel:3114',
                  destination: LinkDestination.phoneApp,
                  onTap: onAppeler3114,
                  child: DsfrButton(
                    label: PocAssistantTextes.securiteAppeler3114,
                    icon: DsfrIcons.devicePhoneFill,
                    variant: DsfrButtonVariant.primary,
                    size: DsfrComponentSize.md,
                    onPressed: onAppeler3114,
                  ),
                ),
                ExternalLinkSemantics(
                  label: PocAssistantTextes.securiteAppeler15A11y,
                  url: 'tel:15',
                  destination: LinkDestination.phoneApp,
                  onTap: onAppeler15,
                  child: DsfrButton(
                    label: PocAssistantTextes.securiteAppeler15,
                    icon: DsfrIcons.devicePhoneFill,
                    variant: DsfrButtonVariant.secondary,
                    size: DsfrComponentSize.md,
                    onPressed: onAppeler15,
                  ),
                ),
              ],
            ),
            const SizedBox(height: DsfrSpacings.s1w),
            PocAssistantLienFil(
              libelle: PocAssistantTextes.securiteFilSante,
              icone: DsfrIcons.systemExternalLinkLine,
              url: filSanteUrl,
              onTap: onFilSante,
            ),
            PocAssistantLienFil(
              libelle: PocAssistantTextes.ecrireConseiller,
              icone: DsfrIcons.systemArrowRightSLine,
              onTap: onEcrireConseiller,
            ),
          ],
        ),
      ),
    );
  }
}

/// L'assistant ne répond pas : une alerte DSFR, et de quoi réessayer.
class PocAssistantAlertePanne extends StatelessWidget {
  const PocAssistantAlertePanne({super.key, required this.onReessayer});

  final VoidCallback onReessayer;

  @override
  Widget build(BuildContext context) {
    // A11y : l'alerte est annoncée dès qu'elle s'affiche.
    return Semantics(
      container: true,
      liveRegion: true,
      child: DsfrAlert(
        type: DsfrAlertType.error,
        description: DsfrAlertDescriptionWidget(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                PocAssistantTextes.panneTitre,
                style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context)),
              ),
              const SizedBox(height: DsfrSpacings.s1v),
              Text(
                PocAssistantTextes.panneTexte,
                style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context)),
              ),
              const SizedBox(height: DsfrSpacings.s1w),
              DsfrButton(
                label: PocAssistantTextes.reessayer,
                icon: DsfrIcons.systemRefreshLine,
                variant: DsfrButtonVariant.secondary,
                size: DsfrComponentSize.md,
                onPressed: onReessayer,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
