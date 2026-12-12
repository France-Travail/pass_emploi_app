import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:intl/intl.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_actions.dart';
import 'package:pass_emploi_app/models/deep_link.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/poc_assistant/lumo_mascotte.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_modele.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/utils/accessibility_utils.dart';
import 'package:pass_emploi_app/utils/date_extensions.dart';

// POC « assistant IA » : ce que Lumo ajoute à l'accueil, en mode démo. Le rappel du prochain rendez-vous ; quand Lumo
// a un rappel pour le jeune, la tuile « Un rappel de Lumo » (maquette R1 du 11/12/2026) ; et, le lendemain, une
// imitation de notification.

/// Ouvre l'onglet « Lumo ». À la première ouverture, Lumo s'y présente lui-même, dans une fenêtre du bas.
void pocAssistantOuvrir(BuildContext context) {
  StoreProvider.of<AppState>(
    context,
    listen: false,
  ).dispatch(HandleDeepLinkAction(PocAssistantDeepLink(), DeepLinkOrigin.inAppNavigation));
}

/// Juste avant le plan d'action : le rappel de rendez-vous, puis le rappel de Lumo s'il y en a un. Rien hors du
/// mode démo.
class PocAssistantAccueil extends StatelessWidget {
  const PocAssistantAccueil({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreProvider.of<AppState>(context, listen: false);
    final state = store.state;
    if (!state.demoState) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PocAssistantTuileRendezVous(
          missionLocale: state.user()?.loginMode.isMiLo() ?? false,
          // Le rendez-vous de la démo est inventé : la tuile mène à l'agenda, où le jeune retrouve les siens.
          onTap: state.hasMonSuivi()
              ? () => store.dispatch(HandleDeepLinkAction(MonSuiviDeepLink(), DeepLinkOrigin.inAppNavigation))
              : null,
        ),
        // Lumo a son onglet : l'accueil ne parle de lui que lorsqu'il a un rappel pour le jeune.
        const PocLumoTuileRappel(),
        const SizedBox(height: DsfrSpacings.s2w),
      ],
    );
  }
}

/// Le rappel du prochain rendez-vous, remis en avant sur l'accueil (maquette Figma « Accueil_connecté »).
class PocAssistantTuileRendezVous extends StatelessWidget {
  const PocAssistantTuileRendezVous({super.key, required this.missionLocale, this.onTap});

  final bool missionLocale;
  final VoidCallback? onTap;

  /// Dans la démo, le rendez-vous est dans cinq jours, à 14 h, jamais un week-end.
  static DateTime dateDuRendezVous(DateTime maintenant) {
    var date = DateTime(maintenant.year, maintenant.month, maintenant.day + 5, 14);
    while (date.weekday > DateTime.friday) {
      date = DateTime(date.year, date.month, date.day + 1, 14);
    }
    return date;
  }

  @override
  Widget build(BuildContext context) {
    final date = dateDuRendezVous(clock.now());
    final lieu = missionLocale ? PocAssistantTextes.rdvMissionLocale : PocAssistantTextes.rdvFranceTravail;
    const rayon = BorderRadius.all(Radius.circular(DsfrSpacings.s1v));
    return _ZoneTouchable(
      // A11y : un seul bouton, avec la date en toutes lettres.
      libelle: PocAssistantTextes.rdvA11y(date.toDayOfWeekWithFullMonth(), lieu),
      onTap: onTap,
      couleur: DsfrColorDecisions.backgroundDefaultGrey(context),
      rayon: rayon,
      bordure: BorderSide(color: DsfrColorDecisions.borderActionHighBlueFrance(context)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(DsfrSpacings.s3v, DsfrSpacings.s1w, DsfrSpacings.s2w, DsfrSpacings.s1w),
        child: Row(
          children: [
            _DateDuRendezVous(date),
            const SizedBox(width: DsfrSpacings.s3v),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    PocAssistantTextes.rdvSurtitre,
                    style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textMentionGrey(context)),
                  ),
                  const SizedBox(height: DsfrSpacings.s0v5),
                  Text(
                    PocAssistantTextes.rdvTitre,
                    style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context)),
                  ),
                  const SizedBox(height: DsfrSpacings.s0v5),
                  Text(
                    PocAssistantTextes.rdvLieu(lieu),
                    style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context)),
                  ),
                ],
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: DsfrSpacings.s3v),
              Icon(
                DsfrIcons.systemArrowRightSLine,
                size: DsfrSpacings.s3w,
                color: DsfrColorDecisions.textActionHighBlueFrance(context),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Le jour du rendez-vous, comme une page d'agenda : « mar. », 8, « déc. ».
class _DateDuRendezVous extends StatelessWidget {
  const _DateDuRendezVous(this.date);

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final couleur = DsfrColorDecisions.textTitleGrey(context);
    final petit = DsfrTextStyle.bodyXs(color: couleur).copyWith(height: 16 / 12);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundContrastBlueFrance(context),
        borderRadius: BorderRadius.circular(DsfrSpacings.s1v5),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 52, minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.all(DsfrSpacings.s1v),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(DateFormat('E', locale).format(date), style: petit),
              Text(
                '${date.day}',
                style: DsfrTextStyle.bodyXlBold(color: couleur).copyWith(height: 24 / 20),
              ),
              Text(date.toAbbreviatedMonth(), style: petit),
            ],
          ),
        ),
      ),
    );
  }
}

/// « Un rappel de Lumo » (maquette R1) : la tuile n'existe que lorsqu'un rappel attend le jeune. Elle mène à l'onglet
/// Lumo, où le rappel est écrit ; une fois lu, elle disparaît.
class PocLumoTuileRappel extends StatelessWidget {
  const PocLumoTuileRappel({super.key});

  // La tuile garde son fond clair en mode sombre : ses textes gardent donc leurs couleurs du mode clair.
  static const _fond = DsfrColors.blueEcume975;
  static const _bleu = Color(0xFF000091);
  static const _encre = Color(0xFF3A3A3A);

  @override
  Widget build(BuildContext context) {
    final assistant = PocAssistant.instance;
    return ListenableBuilder(
      listenable: assistant,
      builder: (context, _) {
        final mot = assistant.motAccueil;
        if (mot == null) return const SizedBox.shrink();
        const rayon = BorderRadius.all(Radius.circular(DsfrSpacings.s1v));
        return Padding(
          padding: const EdgeInsets.only(top: DsfrSpacings.s1w),
          child: _ZoneTouchable(
            // A11y : un seul bouton, qui dit le rappel et où il mène.
            libelle: PocAssistantTextes.tuileRappelA11y(mot),
            onTap: () => pocAssistantOuvrir(context),
            couleur: _fond,
            rayon: rayon,
            bordure: const BorderSide(color: _bleu),
            child: Padding(
              padding: const EdgeInsets.all(DsfrSpacings.s3v),
              child: Row(
                children: [
                  const LumoMascotte(humeur: LumoHumeur.rappel),
                  const SizedBox(width: DsfrSpacings.s3v),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(PocAssistantTextes.tuileRappel, style: DsfrTextStyle.bodyMdBold(color: _bleu)),
                        Text(mot, style: DsfrTextStyle.bodyXs(color: _encre)),
                      ],
                    ),
                  ),
                  const SizedBox(width: DsfrSpacings.s3v),
                  const Icon(DsfrIcons.systemArrowRightSLine, size: DsfrSpacings.s2w, color: _bleu),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Imitation, dans l'app, de la notification du lendemain : la démo n'envoie rien au téléphone. Une carte glisse du
/// haut de l'écran, puis repart seule. Hors démo, [child] est rendu tel quel.
class PocAssistantNotificationHote extends StatefulWidget {
  const PocAssistantNotificationHote({super.key, required this.child});

  final Widget child;

  /// Temps avant l'arrivée de la carte, puis temps pendant lequel elle reste. Les tests les raccourcissent.
  static Duration delaiArrivee = const Duration(milliseconds: 600);
  static Duration dureeAffichage = const Duration(seconds: 8);

  @override
  State<PocAssistantNotificationHote> createState() => _PocAssistantNotificationHoteState();
}

class _PocAssistantNotificationHoteState extends State<PocAssistantNotificationHote> {
  final PocAssistant _assistant = PocAssistant.instance;

  PocAssistantNotification? _suivie;
  PocAssistantNotification? _derniere;
  bool _visible = false;
  Timer? _arrivee;
  Timer? _depart;

  // On n'entre en démo, et on n'en sort, qu'en passant par l'écran de connexion : la réponse ne change pas en route.
  late final bool _demo = StoreProvider.of<AppState>(context, listen: false).state.demoState;

  @override
  void initState() {
    super.initState();
    if (!_demo) return;
    _assistant.addListener(_surChangement);
    // Au retour sur l'accueil après « Passer au lendemain », la notification attend déjà.
    _surChangement();
  }

  @override
  void dispose() {
    _assistant.removeListener(_surChangement);
    _arrivee?.cancel();
    _depart?.cancel();
    super.dispose();
  }

  void _surChangement() {
    final notification = _assistant.notification;
    if (identical(notification, _suivie)) return;
    _suivie = notification;
    _arrivee?.cancel();
    _depart?.cancel();
    if (notification == null) {
      if (_visible) setState(() => _visible = false);
      return;
    }
    _arrivee = Timer(PocAssistantNotificationHote.delaiArrivee, () {
      if (!mounted) return;
      // La carte entre d'abord dans l'écran sans se montrer, au-dessus du bord ; l'image suivante la fait glisser.
      setState(() => _derniere = notification);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && identical(_suivie, notification)) setState(() => _visible = true);
      });
      A11yUtils.announce(PocAssistantTextes.notificationLue(notification.titre, notification.corps));
      _depart = Timer(PocAssistantNotificationHote.dureeAffichage, _assistant.notificationVue);
    });
  }

  void _ouvrir() {
    _assistant.notificationVue();
    pocAssistantOuvrir(context);
  }

  @override
  Widget build(BuildContext context) {
    if (!_demo) return widget.child;
    final notification = _derniere;
    final sansAnimation = MediaQuery.disableAnimationsOf(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (notification != null)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AnimatedSlide(
              offset: _visible ? Offset.zero : const Offset(0, -1.2),
              duration: sansAnimation ? Duration.zero : const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              // Repartie, la carte ne reçoit plus ni toucher, ni focus, ni lecteur d'écran.
              child: IgnorePointer(
                ignoring: !_visible,
                child: ExcludeFocus(
                  excluding: !_visible,
                  child: ExcludeSemantics(
                    excluding: !_visible,
                    child: Padding(
                      padding: const EdgeInsets.all(DsfrSpacings.s3v),
                      child: _CarteNotification(
                        notification: notification,
                        onTap: _ouvrir,
                        onEcarter: _assistant.notificationVue,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _CarteNotification extends StatelessWidget {
  const _CarteNotification({required this.notification, required this.onTap, required this.onEcarter});

  final PocAssistantNotification notification;
  final VoidCallback onTap;
  final VoidCallback onEcarter;

  @override
  Widget build(BuildContext context) {
    const rayon = BorderRadius.all(Radius.circular(20));
    return GestureDetector(
      // Comme une notification du téléphone : un geste vers le haut l'écarte.
      onVerticalDragEnd: (details) {
        if ((details.primaryVelocity ?? 0) < 0) onEcarter();
      },
      child: DecoratedBox(
        decoration: const BoxDecoration(
          borderRadius: rayon,
          boxShadow: [BoxShadow(color: Color(0x29000012), offset: Offset(0, 6), blurRadius: 24)],
        ),
        child: _ZoneTouchable(
          libelle: PocAssistantTextes.notificationLue(notification.titre, notification.corps),
          onTap: onTap,
          couleur: DsfrColorDecisions.backgroundRaisedGrey(context),
          rayon: rayon,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s2w, vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: DsfrColorDecisions.backgroundActionHighBlueFrance(context),
                    borderRadius: BorderRadius.circular(DsfrSpacings.s3v),
                  ),
                  child: SizedBox.square(
                    dimension: DsfrSpacings.s5w,
                    child: Icon(
                      DsfrIcons.mediaNotification3Line,
                      size: 22,
                      color: DsfrColorDecisions.textInvertedBlueFrance(context),
                    ),
                  ),
                ),
                const SizedBox(width: DsfrSpacings.s3v),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${PocAssistantTextes.notificationMarque} · ${PocAssistantTextes.notificationMaintenant}',
                        style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context)),
                      ),
                      Text(
                        notification.titre,
                        style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context)),
                      ),
                      Text(
                        notification.corps,
                        style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context)),
                      ),
                    ],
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

/// Zone à toucher : un seul bouton pour le lecteur d'écran, et le contour DSFR au focus clavier (A11y 2.3).
class _ZoneTouchable extends StatefulWidget {
  const _ZoneTouchable({
    required this.libelle,
    required this.onTap,
    required this.couleur,
    required this.rayon,
    required this.child,
    this.bordure = BorderSide.none,
  });

  final String libelle;

  /// null = simple information, sans action.
  final VoidCallback? onTap;
  final Color couleur;
  final BorderRadius rayon;
  final BorderSide bordure;
  final Widget child;

  @override
  State<_ZoneTouchable> createState() => _ZoneTouchableState();
}

class _ZoneTouchableState extends State<_ZoneTouchable> {
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    final onTap = widget.onTap;
    return Semantics(
      container: true,
      button: onTap != null,
      label: widget.libelle,
      onTap: onTap,
      excludeSemantics: true,
      child: DsfrFocusWidget(
        isFocused: _focus,
        borderRadius: widget.rayon,
        child: Material(
          color: widget.couleur,
          shape: RoundedRectangleBorder(borderRadius: widget.rayon, side: widget.bordure),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            canRequestFocus: onTap != null,
            focusColor: DsfrColorDecisions.backgroundTransparent(context),
            onFocusChange: (focus) => setState(() => _focus = focus),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
