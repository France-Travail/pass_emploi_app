import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/poc_assistant/lumo_mascotte.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_modele.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/widgets/a11y/string_a11y_extensions.dart';

// Lumo (maquettes de la designer, Figma POC-DSFR 430:26975, 11/12/2026) : les éléments du fil propres à Lumo. La
// signature au-dessus de ses messages, la note « écrit par une IA », les options de question du bonjour, les points
// clés, les sources, la carte d'une recherche préparée, la proposition de rappels, le message de relance et le bloc
// « Pour toi ». Les couleurs d'illustration sont celles de la maquette (pastels DSFR), avec un texte toujours sombre.

const _encreSurPastel = Color(0xFF161616);
const _bleuSurPastel = Color(0xFF000091);

/// « Aujourd'hui », centré, au-dessus des messages du jour.
class LumoSeparateurDeDate extends StatelessWidget {
  const LumoSeparateurDeDate({super.key, required this.libelle});

  final String libelle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(libelle, style: DsfrTextStyle.bodyXsBold(color: DsfrColorDecisions.textMentionGrey(context))),
    );
  }
}

/// La note en tête du fil : les réponses sont écrites par une IA, avec le lien vers ce que Lumo fait des données.
class LumoNoteIa extends StatelessWidget {
  const LumoNoteIa({super.key, required this.onEnSavoirPlus});

  final VoidCallback onEnSavoirPlus;

  @override
  Widget build(BuildContext context) {
    final bleu = DsfrColorDecisions.textActionHighBlueFrance(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundAltGrey(context),
        borderRadius: const BorderRadius.all(Radius.circular(DsfrSpacings.s1w)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s3v, vertical: DsfrSpacings.s1w),
        child: Text.rich(
          TextSpan(
            text: '${PocAssistantTextes.noteIa} ',
            children: [
              // Comme sur la maquette, le lien suit la phrase, à la même taille qu'elle. Il reste un vrai lien, pour le
              // doigt comme pour le lecteur d'écran.
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: Semantics(
                  link: true,
                  child: InkWell(
                    onTap: onEnSavoirPlus,
                    child: Text(
                      PocAssistantTextes.noteIaLien,
                      style: DsfrTextStyle.bodyXs(
                        color: bleu,
                      ).copyWith(decoration: TextDecoration.underline, decorationColor: bleu),
                    ),
                  ),
                ),
              ),
            ],
          ),
          textAlign: TextAlign.center,
          style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context)),
        ),
      ),
    );
  }
}

/// Au-dessus d'un message de Lumo : son visage, son nom, l'heure, et « · Rappel » quand il écrit de lui-même.
class LumoSignature extends StatelessWidget {
  const LumoSignature({
    super.key,
    this.nom = PocAssistantTextes.signature,
    this.heure,
    this.rappel = false,
    this.avecVisage = true,
  });

  final String nom;

  /// null tant que la réponse n'est pas arrivée.
  final String? heure;
  final bool rappel;

  /// Faux pour le message de sécurité, qui n'est pas écrit par Lumo.
  final bool avecVisage;

  @override
  Widget build(BuildContext context) {
    final heure = this.heure;
    // A11y : une seule phrase, « Lumo, 14 heures 02, Rappel ».
    return Semantics(
      container: true,
      label: [
        nom,
        ?heure?.toTimeAndDurationForScreenReaders(),
        if (rappel) PocAssistantTextes.rappelSignature,
      ].join(', '),
      excludeSemantics: true,
      child: Row(
        children: [
          if (avecVisage) ...[
            const SizedBox.square(
              dimension: DsfrSpacings.s3w,
              child: Center(child: LumoIcone(taille: 16)),
            ),
            const SizedBox(width: DsfrSpacings.s1w),
          ],
          Text(nom, style: DsfrTextStyle.bodyXsBold(color: DsfrColorDecisions.textTitleGrey(context))),
          if (heure != null) ...[
            const SizedBox(width: DsfrSpacings.s1w),
            Text(heure, style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context))),
          ],
          if (rappel) ...[
            const SizedBox(width: DsfrSpacings.s1w),
            Text(
              '· ${PocAssistantTextes.rappelSignature}',
              style: DsfrTextStyle.bodyXsBold(color: DsfrColorDecisions.textActionHighBlueFrance(context)),
            ),
          ],
        ],
      ),
    );
  }
}

/// Les « options de question » du bonjour (maquette O2) : toucher une ligne envoie la question.
class LumoOptionsDeQuestion extends StatelessWidget {
  const LumoOptionsDeQuestion({super.key, required this.choix, required this.onChoix});

  static const fonds = [
    DsfrColors.blueEcume975,
    DsfrColors.purpleGlycine925,
    DsfrColors.greenBourgeon975,
    DsfrColors.greenArchipel950,
  ];
  static const _emojis = ['💼', '📅', '🤝', '🧭'];

  final List<PocAssistantChoix> choix;
  final void Function(PocAssistantChoix choix) onChoix;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsfrSpacings.s1w,
      children: [
        for (final (rang, option) in choix.indexed)
          _OptionDeQuestion(
            libelle: option.libelle,
            emoji: option.emoji ?? _emojis[rang % _emojis.length],
            fond: fonds[rang % fonds.length],
            onTap: () => onChoix(option),
          ),
      ],
    );
  }
}

class _OptionDeQuestion extends StatefulWidget {
  const _OptionDeQuestion({required this.libelle, required this.emoji, required this.fond, required this.onTap});

  final String libelle;
  final String emoji;
  final Color fond;
  final VoidCallback onTap;

  @override
  State<_OptionDeQuestion> createState() => _OptionDeQuestionState();
}

class _OptionDeQuestionState extends State<_OptionDeQuestion> {
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    const rayon = BorderRadius.all(Radius.circular(DsfrSpacings.s3v));
    // A11y : un seul bouton, nommé par la question ; l'emoji et la flèche sont décoratifs.
    return Semantics(
      container: true,
      button: true,
      label: widget.libelle,
      onTap: widget.onTap,
      excludeSemantics: true,
      child: DsfrFocusWidget(
        isFocused: _focus,
        borderRadius: rayon,
        child: Material(
          color: widget.fond,
          borderRadius: rayon,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            focusColor: DsfrColorDecisions.backgroundTransparent(context),
            onFocusChange: (focus) => setState(() => _focus = focus),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                DsfrSpacings.s3v,
                DsfrSpacings.s3v,
                DsfrSpacings.s2w,
                DsfrSpacings.s3v,
              ),
              child: Row(
                children: [
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFFFFF),
                      borderRadius: BorderRadius.all(Radius.circular(DsfrSpacings.s1w)),
                    ),
                    child: SizedBox.square(
                      dimension: DsfrSpacings.s4w,
                      child: Center(child: Text(widget.emoji, style: const TextStyle(fontSize: 16, height: 1.2))),
                    ),
                  ),
                  const SizedBox(width: DsfrSpacings.s3v),
                  Expanded(
                    child: Text(widget.libelle, style: DsfrTextStyle.bodyMd(color: _encreSurPastel)),
                  ),
                  const SizedBox(width: DsfrSpacings.s3v),
                  const Icon(DsfrIcons.businessSendPlaneFill, size: 20, color: _bleuSurPastel),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Les points clés d'une réponse, en liste à puces (maquette A3).
class LumoPointsCles extends StatelessWidget {
  const LumoPointsCles({super.key, required this.points});

  final List<String> points;

  @override
  Widget build(BuildContext context) {
    final style = DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context));
    return Semantics(
      container: true,
      label: PocAssistantTextes.pointsClesA11y,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsfrSpacings.s1v,
        children: [
          for (final point in points)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(child: Text('•', style: style)),
                const SizedBox(width: DsfrSpacings.s1w),
                Expanded(child: Text(point, style: style)),
              ],
            ),
        ],
      ),
    );
  }
}

/// Ce que Lumo a consulté pour répondre : les lignes du référentiel, ou la recherche de l'app. Jamais inventé.
class LumoSources extends StatelessWidget {
  const LumoSources({super.key, required this.sources});

  final List<String> sources;

  @override
  Widget build(BuildContext context) {
    final bleu = DsfrColorDecisions.textActionHighBlueFrance(context);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: DsfrSpacings.s1w,
      runSpacing: DsfrSpacings.s1v,
      children: [
        Text(
          PocAssistantTextes.sources,
          style: DsfrTextStyle.bodyXsBold(color: DsfrColorDecisions.textMentionGrey(context)),
        ),
        for (final source in sources)
          DecoratedBox(
            decoration: BoxDecoration(
              color: DsfrColorDecisions.backgroundActionLowBlueFrance(context),
              borderRadius: const BorderRadius.all(Radius.circular(DsfrSpacings.s3v)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s1w, vertical: DsfrSpacings.s0v5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(child: Icon(DsfrIcons.documentFileTextLine, size: 12, color: bleu)),
                  const SizedBox(width: DsfrSpacings.s1v),
                  Flexible(
                    child: Text(source, style: DsfrTextStyle.bodyXs(color: bleu)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// « Besoin d'une personne ? Écrire à mon conseiller » (maquettes A1 et B1).
class LumoAideHumaine extends StatelessWidget {
  const LumoAideHumaine({super.key, required this.onEcrire});

  final VoidCallback onEcrire;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: DsfrSpacings.s1v,
      children: [
        Text(
          PocAssistantTextes.besoinDUnePersonne,
          style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context)),
        ),
        DsfrLink(label: PocAssistantTextes.ecrireConseiller, size: DsfrComponentSize.sm, onTap: onEcrire),
      ],
    );
  }
}

/// Un titre de partie dans le fil, avec sa phrase d'aide (« Pose ta question »).
class LumoTitreDePartie extends StatelessWidget {
  const LumoTitreDePartie({super.key, required this.titre, required this.aide});

  final String titre;
  final String aide;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsfrSpacings.s0v5,
      children: [
        Semantics(
          headingLevel: 2,
          child: Text(titre, style: DsfrTextStyle.headline6(color: DsfrColorDecisions.textTitleGrey(context))),
        ),
        Text(aide, style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context))),
      ],
    );
  }
}

/// Une phrase discrète sous les réponses rapides (« Tu peux aussi écrire ou dicter ta question en bas. »).
class LumoIndice extends StatelessWidget {
  const LumoIndice(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Text(texte, style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context)));
  }
}

/// La carte d'une recherche préparée (maquettes A3 et B1) : ses filtres en tags, le lieu, le titre, une phrase, et le
/// bouton qui ouvre la recherche de l'app.
class LumoCarteRecherche extends StatelessWidget {
  const LumoCarteRecherche({
    super.key,
    required this.recherche,
    required this.onVoir,
    this.prete = false,
    this.rayonKm,
  });

  final PocAssistantRechercheComprise recherche;
  final VoidCallback onVoir;

  /// Le rayon que la recherche appliquera vraiment (voir lumo_recherche.dart) : la carte l'écrit à côté de la commune,
  /// comme sur la maquette (« Autour de Lille · 30 km »). null : la carte ne nomme que la commune.
  final int? rayonKm;

  /// Vrai quand l'écran de recherche s'ouvrira déjà rempli (mots-clés, lieu) : la carte le dit.
  final bool prete;

  static String tagDuType(PocAssistantTypeRecherche type) => switch (type) {
    PocAssistantTypeRecherche.offresEmploi => PocAssistantTextes.tagEmploi,
    PocAssistantTypeRecherche.offresAlternance => PocAssistantTextes.tagAlternance,
    PocAssistantTypeRecherche.offresServiceCivique => PocAssistantTextes.tagServiceCivique,
    PocAssistantTypeRecherche.immersion => PocAssistantTextes.tagImmersion,
    PocAssistantTypeRecherche.evenements => PocAssistantTextes.tagEvenements,
  };

  static String titreDuType(PocAssistantTypeRecherche type) => switch (type) {
    PocAssistantTypeRecherche.offresEmploi => PocAssistantTextes.rechercheOffresEmploi,
    PocAssistantTypeRecherche.offresAlternance => PocAssistantTextes.rechercheOffresAlternance,
    PocAssistantTypeRecherche.offresServiceCivique => PocAssistantTextes.rechercheServiceCivique,
    PocAssistantTypeRecherche.immersion => PocAssistantTextes.rechercheImmersion,
    PocAssistantTypeRecherche.evenements => PocAssistantTextes.rechercheEvenements,
  };

  static String boutonDuType(PocAssistantTypeRecherche type) => switch (type) {
    PocAssistantTypeRecherche.offresEmploi => PocAssistantTextes.voirLesOffres,
    PocAssistantTypeRecherche.offresAlternance => PocAssistantTextes.voirLesOffres,
    PocAssistantTypeRecherche.offresServiceCivique => PocAssistantTextes.voirOffresServiceCivique,
    PocAssistantTypeRecherche.immersion => PocAssistantTextes.voirLesOffres,
    PocAssistantTypeRecherche.evenements => PocAssistantTextes.voirEvenements,
  };

  static String _majuscule(String texte) => texte.isEmpty ? texte : texte[0].toUpperCase() + texte.substring(1);

  @override
  Widget build(BuildContext context) {
    final mots = recherche.motsCles.trim();
    final commune = recherche.commune.trim();
    final gris = DsfrColorDecisions.textMentionGrey(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundDefaultGrey(context),
        border: Border.all(color: DsfrColorDecisions.borderDefaultGrey(context)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(DsfrSpacings.s3w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: DsfrSpacings.s1w,
              runSpacing: DsfrSpacings.s1v,
              children: [
                for (final tag in [tagDuType(recherche.type), if (mots.isNotEmpty) _majuscule(mots)])
                  DsfrTag(
                    label: tag,
                    size: DsfrComponentSize.sm,
                    backgroundColor: DsfrColorDecisions.backgroundContrastGrey(context),
                    textColor: DsfrColorDecisions.textLabelGrey(context),
                  ),
              ],
            ),
            if (commune.isNotEmpty) ...[
              const SizedBox(height: DsfrSpacings.s1w),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: DsfrSpacings.s0v5),
                    child: ExcludeSemantics(child: Icon(DsfrIcons.mapMapPin2Line, size: 16, color: gris)),
                  ),
                  const SizedBox(width: DsfrSpacings.s1w),
                  Expanded(
                    child: Text(
                      PocAssistantTextes.autourDe(commune, rayonKm ?? recherche.rayonKm),
                      style: DsfrTextStyle.bodyXs(color: gris),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: DsfrSpacings.s3v),
            Text(
              recherche.titre ?? titreDuType(recherche.type),
              style: DsfrTextStyle.headline6(color: DsfrColorDecisions.textTitleBlueFrance(context)),
            ),
            const SizedBox(height: DsfrSpacings.s1w),
            Text(
              recherche.description ??
                  (prete ? PocAssistantTextes.rechercheDescriptionPrete : PocAssistantTextes.rechercheDescription),
              style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context)),
            ),
            const SizedBox(height: DsfrSpacings.s3w),
            DsfrButton(
              label: boutonDuType(recherche.type),
              variant: DsfrButtonVariant.primary,
              size: DsfrComponentSize.sm,
              onPressed: onVoir,
            ),
          ],
        ),
      ),
    );
  }
}

/// La proposition de rappels (maquette O3). [reponse] : null tant que le jeune n'a pas répondu, puis vrai ou faux.
class LumoPropositionRappels extends StatelessWidget {
  const LumoPropositionRappels({super.key, required this.reponse, required this.onOui, required this.onNon});

  final bool? reponse;
  final VoidCallback onOui;
  final VoidCallback onNon;

  @override
  Widget build(BuildContext context) {
    final reponse = this.reponse;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundDefaultGrey(context),
        border: Border.all(color: DsfrColorDecisions.borderDefaultGrey(context)),
        borderRadius: const BorderRadius.all(Radius.circular(DsfrSpacings.s2w)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(DsfrSpacings.s2w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsfrSpacings.s3v,
          children: [
            Row(
              children: [
                const LumoMascotte(humeur: LumoHumeur.rappel),
                const SizedBox(width: DsfrSpacings.s3v),
                Expanded(
                  child: Text(
                    PocAssistantTextes.rappelsQuand,
                    style: DsfrTextStyle.bodySmBold(color: DsfrColorDecisions.textTitleGrey(context)),
                  ),
                ),
              ],
            ),
            const _LigneDeRappel('📨', DsfrColors.blueEcume975, PocAssistantTextes.rappelsCandidature),
            const _LigneDeRappel('✅', DsfrColors.greenBourgeon975, PocAssistantTextes.rappelsAction),
            const _LigneDeRappel('📅', DsfrColors.purpleGlycine925, PocAssistantTextes.rappelsRdv),
            Text(
              PocAssistantTextes.rappelsCeQueJeRegarde,
              style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context)),
            ),
            if (reponse == null)
              Wrap(
                spacing: DsfrSpacings.s1w,
                runSpacing: DsfrSpacings.s1w,
                children: [
                  DsfrButton(
                    label: PocAssistantTextes.rappelsOui,
                    variant: DsfrButtonVariant.primary,
                    size: DsfrComponentSize.md,
                    onPressed: onOui,
                  ),
                  DsfrButton(
                    label: PocAssistantTextes.pasMaintenant,
                    variant: DsfrButtonVariant.tertiary,
                    size: DsfrComponentSize.md,
                    onPressed: onNon,
                  ),
                ],
              )
            else
              Row(
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      reponse ? DsfrIcons.systemCheckLine : DsfrIcons.systemInformationLine,
                      size: 16,
                      color: reponse
                          ? DsfrColorDecisions.textDefaultSuccess(context)
                          : DsfrColorDecisions.textMentionGrey(context),
                    ),
                  ),
                  const SizedBox(width: DsfrSpacings.s1v5),
                  Expanded(
                    child: Text(
                      reponse ? PocAssistantTextes.rappelsActives : PocAssistantTextes.pasMaintenant,
                      style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textDefaultGrey(context)),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _LigneDeRappel extends StatelessWidget {
  const _LigneDeRappel(this.emoji, this.fond, this.texte);

  final String emoji;
  final Color fond;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: fond,
              borderRadius: const BorderRadius.all(Radius.circular(DsfrSpacings.s1w)),
            ),
            child: SizedBox.square(
              dimension: DsfrSpacings.s4w,
              child: Center(child: Text(emoji, style: const TextStyle(fontSize: 16, height: 1.2))),
            ),
          ),
        ),
        const SizedBox(width: DsfrSpacings.s3v),
        Expanded(
          child: Text(texte, style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context))),
        ),
      ],
    );
  }
}

/// Le message de relance préparé par Lumo : le jeune le copie, le complète et l'envoie lui-même.
class LumoCarteRelance extends StatelessWidget {
  const LumoCarteRelance({super.key, required this.relance, required this.onCopier});

  final PocAssistantPieceRelance relance;
  final VoidCallback onCopier;

  @override
  Widget build(BuildContext context) {
    final conseils = relance.conseils;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundAltGrey(context),
        borderRadius: const BorderRadius.all(Radius.circular(DsfrSpacings.s1w)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(DsfrSpacings.s2w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              PocAssistantTextes.relanceTitre,
              style: DsfrTextStyle.bodyXsBold(color: DsfrColorDecisions.textMentionGrey(context)),
            ),
            const SizedBox(height: DsfrSpacings.s1w),
            Text(relance.message, style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textTitleGrey(context))),
            const SizedBox(height: DsfrSpacings.s3v),
            DsfrButton(
              label: PocAssistantTextes.relanceCopier,
              icon: DsfrIcons.documentClipboardLine,
              variant: DsfrButtonVariant.secondary,
              size: DsfrComponentSize.sm,
              onPressed: onCopier,
            ),
            if (conseils != null && conseils.isNotEmpty) ...[
              const SizedBox(height: DsfrSpacings.s1w),
              Text(conseils, style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context))),
            ],
          ],
        ),
      ),
    );
  }
}

/// Le bloc « Pour toi » (maquette A1) : quelques suggestions à faire défiler, tirées du plan et des candidatures.
class LumoPourToi extends StatelessWidget {
  const LumoPourToi({
    super.key,
    required this.suggestions,
    required this.onAction,
    required this.onPlusTard,
    required this.onPourquoi,
  });

  final List<PocAssistantSuggestion> suggestions;
  final void Function(PocAssistantSuggestion suggestion) onAction;
  final void Function(PocAssistantSuggestion suggestion) onPlusTard;
  final void Function(PocAssistantSuggestion suggestion) onPourquoi;

  @override
  Widget build(BuildContext context) {
    final gris = DsfrColorDecisions.textMentionGrey(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const LumoIcone(),
            const SizedBox(width: DsfrSpacings.s1w),
            Semantics(
              headingLevel: 2,
              child: Text(
                PocAssistantTextes.pourToi,
                style: DsfrTextStyle.headline6(color: DsfrColorDecisions.textTitleGrey(context)),
              ),
            ),
            const SizedBox(width: DsfrSpacings.s1w),
            Expanded(
              child: Text(
                PocAssistantTextes.pourToiNombre(suggestions.length),
                style: DsfrTextStyle.bodyXs(color: gris),
              ),
            ),
          ],
        ),
        const SizedBox(height: DsfrSpacings.s0v5),
        Text(PocAssistantTextes.pourToiDApres, style: DsfrTextStyle.bodyXs(color: gris)),
        const SizedBox(height: DsfrSpacings.s3v),
        // Les cartes ont la même hauteur, celle de la plus haute.
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsfrSpacings.s3v,
              children: [
                for (final suggestion in suggestions)
                  _CartePourToi(
                    suggestion: suggestion,
                    onAction: () => onAction(suggestion),
                    onPlusTard: () => onPlusTard(suggestion),
                    onPourquoi: () => onPourquoi(suggestion),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CartePourToi extends StatelessWidget {
  const _CartePourToi({
    required this.suggestion,
    required this.onAction,
    required this.onPlusTard,
    required this.onPourquoi,
  });

  static const double largeur = 300;

  final PocAssistantSuggestion suggestion;
  final VoidCallback onAction;
  final VoidCallback onPlusTard;
  final VoidCallback onPourquoi;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: largeur,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: DsfrColorDecisions.backgroundDefaultGrey(context),
          border: Border.all(color: DsfrColorDecisions.borderDefaultGrey(context)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(DsfrSpacings.s2w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const LumoIcone(taille: 16),
                  const SizedBox(width: DsfrSpacings.s1v5),
                  Expanded(
                    child: Text(
                      suggestion.surtitre,
                      style: DsfrTextStyle.bodyXsBold(color: DsfrColorDecisions.textActionHighBlueFrance(context)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: DsfrSpacings.s1w),
              Text(suggestion.titre, style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context))),
              const SizedBox(height: DsfrSpacings.s1w),
              Text(suggestion.texte, style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context))),
              const SizedBox(height: DsfrSpacings.s1w),
              DsfrLink(label: PocAssistantTextes.pourquoiSuggestion, size: DsfrComponentSize.sm, onTap: onPourquoi),
              const Spacer(),
              const SizedBox(height: DsfrSpacings.s1w),
              Wrap(
                spacing: DsfrSpacings.s1w,
                runSpacing: DsfrSpacings.s1v,
                children: [
                  DsfrButton(
                    label: suggestion.action,
                    variant: DsfrButtonVariant.primary,
                    size: DsfrComponentSize.md,
                    onPressed: onAction,
                  ),
                  DsfrButton(
                    label: PocAssistantTextes.plusTard,
                    variant: DsfrButtonVariant.tertiaryWithoutBorder,
                    size: DsfrComponentSize.md,
                    onPressed: onPlusTard,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
