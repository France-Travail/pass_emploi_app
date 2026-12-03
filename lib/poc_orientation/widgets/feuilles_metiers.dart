import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/features/chat/messages/chat_actions.dart';
import 'package:pass_emploi_app/poc_orientation/pages/ce_que_jaime_page.dart';
import 'package:pass_emploi_app/poc_orientation/pages/chercher_metier_page.dart';
import 'package:pass_emploi_app/poc_orientation/pages/test_duel_page.dart';
import 'package:pass_emploi_app/poc_orientation/pages/test_intro_page.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers_textes.dart';
import 'package:pass_emploi_app/poc_orientation/partage_conseiller.dart';
import 'package:pass_emploi_app/poc_orientation/riasec.dart';
import 'package:pass_emploi_app/poc_orientation/tu_preferes.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/metiers_widgets.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/widgets/bottom_sheets/bottom_sheets.dart';
import 'package:pass_emploi_app/widgets/snack_bar/show_snack_bar.dart';

// Les fenêtres du parcours métiers : « Pourquoi ces métiers ? », « Aucun ne te tente ? », « Trouver d'autres idées »
// et « Partager à mon conseiller ».

Future<T?> _fenetre<T>(BuildContext context, {required String titre, required Widget contenu}) {
  return showPassEmploiBottomSheet<T>(
    context: context,
    builder: (_) => BottomSheetWrapper(
      title: titre,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: DsfrSpacings.s2w),
        child: contenu,
      ),
    ),
  );
}

/// « Pourquoi ces métiers ? » : ses choix, famille par famille, en mots simples. Rend vrai pour « Refaire mes choix ».
Future<void> afficherPourquoiCesMetiers(BuildContext context, RiasecProfil profil) async {
  final refaire = await _fenetre<bool>(
    context,
    titre: ParcoursMetiersTextes.pourquoiCesMetiers,
    contenu: _PourquoiCesMetiers(profil: profil),
  );
  if (refaire == true && context.mounted) refaireLeTest(context, remplacer: true);
}

// « Refaire mes choix » : le test repart du premier choix ; les métiers gardés restent.
void refaireLeTest(BuildContext context, {bool remplacer = false}) {
  final route = TestDuelPage.route(TestTuPreferes.nouveau());
  remplacer ? Navigator.pushReplacement(context, route) : Navigator.push(context, route);
}

class _PourquoiCesMetiers extends StatelessWidget {
  const _PourquoiCesMetiers({required this.profil});

  final RiasecProfil profil;

  @override
  Widget build(BuildContext context) {
    final texte = DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textTitleGrey(context)).copyWith(height: 24 / 16);
    final maximum = profil.scores.values.fold<int>(1, (max, note) => note > max ? note : max);
    // En gras, les familles citées dans le titre : les 2 dominantes, et une 3e à égalité avec la 2e.
    final dominants = profil.estPlat ? const <Riasec>[] : profil.dominants;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(ParcoursMetiersTextes.pourquoiIntro, style: texte),
        const SizedBox(height: DsfrSpacings.s2w),
        for (final famille in profil.ordre)
          _Barre(
            label: famille.nomJeune,
            note: profil.scores[famille]!,
            maximum: maximum < 10 ? 10 : maximum,
            enGras: dominants.contains(famille),
          ),
        const SizedBox(height: DsfrSpacings.s1w),
        Text(
          profil.estPlat
              ? ParcoursMetiersTextes.pourquoiPlat
              : ParcoursMetiersTextes.pourquoiConclusion(profil.dominants),
          style: texte,
        ),
        const SizedBox(height: DsfrSpacings.s1w),
        const NoteParcours(ParcoursMetiersTextes.pourquoiMethode),
        const SizedBox(height: 20),
        DsfrButton(
          label: ParcoursMetiersTextes.refaireMesChoix,
          icon: DsfrIcons.systemRefreshLine,
          variant: DsfrButtonVariant.secondary,
          size: DsfrComponentSize.lg,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    );
  }
}

class _Barre extends StatelessWidget {
  const _Barre({required this.label, required this.note, required this.maximum, required this.enGras});

  final String label;
  final int note;
  final int maximum;
  final bool enGras;

  @override
  Widget build(BuildContext context) {
    final couleur = DsfrColorDecisions.textTitleGrey(context);
    final style = (enGras ? DsfrTextStyle.bodySmBold(color: couleur) : DsfrTextStyle.bodySm(color: couleur)).copyWith(
      height: 24 / 14,
    );
    return Semantics(
      label: '$label : ${ParcoursMetiersTextes.fois(note)}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: DsfrSpacings.s1w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(label, style: style)),
                const SizedBox(width: 12),
                Text(
                  ParcoursMetiersTextes.fois(note),
                  style: enGras ? style : style.copyWith(color: DsfrColorDecisions.textMentionGrey(context)),
                ),
              ],
            ),
            BarreProgression(note / maximum),
          ],
        ),
      ),
    );
  }
}

enum ChoixAucunNeMeTente { voirAutres, ceQueJaime, conseiller, plusTard }

/// « Aucun ne te tente ? » : d'autres métiers, ses thèmes, ou son conseiller.
Future<ChoixAucunNeMeTente?> afficherAucunNeMeTente(
  BuildContext context, {
  required bool depuisLesThemes,
  required bool resteDesMetiers,
}) {
  final avecConseiller = StoreProvider.of<AppState>(context, listen: false).state.hasChat();
  return _fenetre<ChoixAucunNeMeTente>(
    context,
    titre: ParcoursMetiersTextes.aucunTitre,
    contenu: Builder(
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            ParcoursMetiersTextes.aucunTexte,
            style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textTitleGrey(context)).copyWith(height: 24 / 16),
          ),
          const SizedBox(height: DsfrSpacings.s1w),
          if (resteDesMetiers)
            LigneChoix(
              icone: DsfrIcons.systemRefreshLine,
              titre: ParcoursMetiersTextes.voirAutres,
              texte: depuisLesThemes ? ParcoursMetiersTextes.voirAutresThemes : ParcoursMetiersTextes.voirAutresTest,
              onTap: () => Navigator.pop(context, ChoixAucunNeMeTente.voirAutres),
            ),
          LigneChoix(
            icone: DsfrIcons.healthHeartLine,
            titre: ParcoursMetiersTextes.choisirCeQueJaime,
            texte: ParcoursMetiersTextes.choisirCeQueJaimeTexte,
            onTap: () => Navigator.pop(context, ChoixAucunNeMeTente.ceQueJaime),
          ),
          if (avecConseiller)
            LigneChoix(
              icone: DsfrIcons.communicationChat3Line,
              titre: ParcoursMetiersTextes.enParler,
              texte: ParcoursMetiersTextes.enParlerTexte,
              onTap: () => Navigator.pop(context, ChoixAucunNeMeTente.conseiller),
            ),
          const SizedBox(height: 12),
          DsfrButton(
            label: ParcoursMetiersTextes.plusTard,
            variant: DsfrButtonVariant.tertiaryWithoutBorder,
            size: DsfrComponentSize.md,
            onPressed: () => Navigator.pop(context, ChoixAucunNeMeTente.plusTard),
          ),
        ],
      ),
    ),
  );
}

/// « Trouver d'autres idées » : refaire ses choix (ou faire le test), choisir ses thèmes, chercher un métier.
Future<void> afficherAutresIdees(BuildContext context, {required bool aFaitLeTest}) async {
  final choix = await _fenetre<int>(
    context,
    titre: ParcoursMetiersTextes.autresIdees,
    contenu: Builder(
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LigneChoix(
            icone: DsfrIcons.systemRefreshLine,
            titre: aFaitLeTest ? ParcoursMetiersTextes.refaireMesChoix : ParcoursMetiersTextes.tuileTitre,
            texte: aFaitLeTest ? ParcoursMetiersTextes.refaireTexte : ParcoursMetiersTextes.faireLeTestTexte,
            onTap: () => Navigator.pop(context, 0),
          ),
          LigneChoix(
            icone: DsfrIcons.healthHeartLine,
            titre: ParcoursMetiersTextes.choisirCeQueJaime,
            texte: ParcoursMetiersTextes.choisirCeQueJaimeTexte,
            onTap: () => Navigator.pop(context, 1),
          ),
          LigneChoix(
            icone: DsfrIcons.systemSearchLine,
            titre: ParcoursMetiersTextes.chercherUnMetier,
            texte: ParcoursMetiersTextes.chercherUnMetierTexte,
            onTap: () => Navigator.pop(context, 2),
          ),
        ],
      ),
    ),
  );
  if (!context.mounted || choix == null) return;
  switch (choix) {
    case 0:
      aFaitLeTest ? refaireLeTest(context) : Navigator.push(context, TestIntroPage.route());
    case 1:
      Navigator.push(context, CeQueJaimePage.route());
    case 2:
      Navigator.push(context, ChercherMetierPage.route());
  }
}

/// « Partager à mon conseiller » : le message prérempli, que le jeune peut modifier avant de l'envoyer.
Future<void> afficherPartageConseiller(BuildContext context, {required String message}) async {
  final envoye = await _fenetre<bool>(
    context,
    titre: ParcoursMetiersTextes.partager,
    contenu: _Partage(message: message),
  );
  if (envoye == true && context.mounted) showSnackBarWithSuccess(context, ParcoursMetiersTextes.partageSucces);
}

class _Partage extends StatefulWidget {
  const _Partage({required this.message});

  final String message;

  @override
  State<_Partage> createState() => _PartageState();
}

class _PartageState extends State<_Partage> {
  late final _message = TextEditingController(text: widget.message);

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final demo = StoreProvider.of<AppState>(context).state.demoState;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            ParcoursMetiersTextes.partageIntro,
            style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context)).copyWith(height: 24 / 14),
          ),
          const SizedBox(height: DsfrSpacings.s2w),
          DsfrInput(
            label: ParcoursMetiersTextes.partageLabel,
            controller: _message,
            minLines: 7,
            maxLines: 12,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
          ),
          if (demo) ...[
            const SizedBox(height: DsfrSpacings.s1w),
            const NoteParcours(ParcoursMetiersTextes.partageDemo),
          ],
          const SizedBox(height: DsfrSpacings.s2w),
          DsfrButton(
            label: ParcoursMetiersTextes.partageEnvoyer,
            icon: DsfrIcons.businessSendPlaneLine,
            variant: DsfrButtonVariant.primary,
            size: DsfrComponentSize.lg,
            onPressed: _message.text.trim().isEmpty ? null : () => _envoyer(demo: demo),
          ),
        ],
      ),
    );
  }

  void _envoyer({required bool demo}) {
    final texte = _message.text.trim();
    if (demo) {
      PocMessagesDemo.ajouter(texte);
    } else {
      StoreProvider.of<AppState>(context, listen: false).dispatch(SendMessageAction(texte));
    }
    Navigator.pop(context, true);
  }
}
