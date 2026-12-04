import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/poc_aides/poc_aides_jeunes.dart';
import 'package:pass_emploi_app/poc_aides/poc_aides_textes.dart';
import 'package:pass_emploi_app/utils/accessibility_utils.dart';
import 'package:pass_emploi_app/widgets/a11y/external_link_semantics.dart';
import 'package:pass_emploi_app/widgets/default_app_bar.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Le simulateur Aides Jeunes, en plein écran dans l'app : barre DSFR, une ligne sur la source, puis la page du
/// simulateur. Le jeune y reste : une page d'un autre domaine s'ouvre dans le navigateur. Retour (bouton ou touche
/// d'Android) : page précédente du simulateur s'il y en a une, sinon fermeture ; la croix ferme tout de suite.
///
/// L'app ne lit et n'enregistre rien de ce qui est saisi dans la page : ni canal JavaScript, ni lecture de la page ou
/// de ses cookies. Elle y ajoute seulement une règle d'affichage ([pocAidesCorrectifDAffichage]). Comme un navigateur,
/// la WebView garde sur le téléphone le cache et les données du site.
class PocAidesSimulateurPage extends StatefulWidget {
  const PocAidesSimulateurPage({super.key, this.adresse = pocAidesJeunesAdresse});

  final String adresse;

  static Route<void> route() {
    return MaterialPageRoute<void>(
      settings: const RouteSettings(name: 'poc/aides-jeunes/simulateur'),
      builder: (_) => const PocAidesSimulateurPage(),
    );
  }

  @override
  State<PocAidesSimulateurPage> createState() => _PocAidesSimulateurPageState();
}

class _PocAidesSimulateurPageState extends State<PocAidesSimulateurPage> {
  late final WebViewController _simulateur;
  late String _adressePrincipale = widget.adresse;

  /// Une page est en train de se charger.
  bool _chargement = true;

  /// La première page s'est affichée : ensuite, un chargement ne cache plus la page.
  bool _affiche = false;
  bool _enErreur = false;

  @override
  void initState() {
    super.initState();
    _simulateur = WebViewController()
      // Le simulateur est une application JavaScript.
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _surDemandeDePage,
          onPageStarted: _surDebutDePage,
          onPageFinished: _surFinDePage,
          onWebResourceError: _surErreur,
          onHttpError: _surErreurHttp,
          onSslAuthError: _surErreurDeCertificat,
        ),
      );
    unawaited(_charger());
  }

  /// Charge la page, sauf hors ligne : le message d'erreur s'affiche tout de suite, plutôt qu'une page gardée en cache
  /// par le téléphone qui n'irait pas jusqu'aux résultats.
  Future<void> _charger() async {
    if (!await PocAidesJeunes.reseauDisponible()) {
      _echec();
      return;
    }
    if (mounted) await _simulateur.loadRequest(Uri.parse(_adressePrincipale));
  }

  NavigationDecision _surDemandeDePage(NavigationRequest demande) {
    switch (pocAidesNavigation(demande.url, cadrePrincipal: demande.isMainFrame)) {
      case PocAidesNavigation.resteDansLeSimulateur:
        if (demande.isMainFrame && pocEstLeSimulateurAidesJeunes(demande.url)) _adressePrincipale = demande.url;
        return NavigationDecision.navigate;
      case PocAidesNavigation.ouvreDansLeNavigateur:
        unawaited(_ouvrirDehors(demande.url));
        return NavigationDecision.prevent;
      case PocAidesNavigation.bloquee:
        return NavigationDecision.prevent;
    }
  }

  Future<void> _ouvrirDehors(String url) async {
    try {
      await PocAidesJeunes.ouvrirDansLeNavigateur(url);
    } catch (_) {
      // Aucune application ne sait ouvrir cette adresse : le jeune reste sur le simulateur.
    }
  }

  void _surDebutDePage(String url) {
    if (!mounted) return;
    if (pocEstLeSimulateurAidesJeunes(url)) _adressePrincipale = url;
    setState(() => _chargement = true);
  }

  void _surFinDePage(String url) {
    if (!mounted) return;
    if (pocEstLeSimulateurAidesJeunes(url)) unawaited(_corrigerLAffichage());
    setState(() {
      _chargement = false;
      if (!_enErreur) _affiche = true;
    });
  }

  /// Le bouton « Suivant » du site ne colle plus au bord droit de l'écran (voir [pocAidesCorrectifDAffichage]).
  Future<void> _corrigerLAffichage() async {
    try {
      await _simulateur.runJavaScript(pocAidesCorrectifDAffichage);
    } catch (_) {
      // Page déjà quittée : rien à corriger.
    }
  }

  // Hors ligne, serveur injoignable : seule la page elle-même compte, pas une image ou un script qui manque.
  void _surErreur(WebResourceError erreur) {
    if (erreur.isForMainFrame ?? true) _echec();
  }

  void _surErreurHttp(HttpResponseError erreur) {
    final statut = erreur.response?.statusCode ?? 0;
    final adresse = erreur.request?.uri;
    if (statut >= 400 && adresse != null && _memePage(adresse, _adressePrincipale)) _echec();
  }

  // Certificat refusé (par exemple un antivirus qui analyse le HTTPS) : on ne passe jamais outre.
  void _surErreurDeCertificat(SslAuthError erreur) {
    unawaited(erreur.cancel());
    if (!_affiche) _echec();
  }

  static bool _memePage(Uri adresse, String autre) {
    final uri = Uri.tryParse(autre);
    return uri != null && adresse.removeFragment() == uri.removeFragment();
  }

  void _echec() {
    if (!mounted || _enErreur) return;
    setState(() => _enErreur = true);
    // A11y : le message remplace la page, il est annoncé.
    A11yUtils.announce(PocAidesTextes.erreur);
  }

  void _reessayer() {
    setState(() {
      _enErreur = false;
      _chargement = true;
    });
    unawaited(_charger());
  }

  Future<void> _retour() async {
    if (!_enErreur && await _simulateur.canGoBack()) {
      await _simulateur.goBack();
      return;
    }
    _fermer();
  }

  void _fermer() {
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (estFerme, _) {
        if (!estFerme) unawaited(_retour());
      },
      child: Scaffold(
        backgroundColor: DsfrColorDecisions.backgroundDefaultGrey(context),
        // A11y : le titre est un en-tête de niveau 1, annoncé à l'ouverture ; le bouton retour est nommé « Retour ».
        appBar: SecondaryAppBar(
          title: PocAidesTextes.titre,
          actions: [
            DsfrButton(
              icon: DsfrIcons.systemCloseLine,
              iconSemanticLabel: PocAidesTextes.fermer,
              variant: DsfrButtonVariant.tertiaryWithoutBorder,
              size: DsfrComponentSize.md,
              iconColor: DsfrColorDecisions.textTitleGrey(context),
              onPressed: _fermer,
            ),
          ],
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Source(),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    // A11y : la page n'est pas lue tant qu'elle est cachée par le chargement ou par le message d'erreur.
                    child: ExcludeSemantics(
                      excluding: !_affiche || _enErreur,
                      child: WebViewWidget(controller: _simulateur),
                    ),
                  ),
                  if (_enErreur)
                    Positioned.fill(
                      child: _Erreur(
                        onReessayer: _reessayer,
                        onOuvrirDansLeNavigateur: () => _ouvrirDehors(pocAidesJeunesAdresseNavigateur),
                      ),
                    )
                  else if (!_affiche)
                    const Positioned.fill(child: _Chargement())
                  else if (_chargement)
                    const Positioned(top: 0, left: 0, right: 0, child: LinearProgressIndicator(minHeight: 2)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// « Aides Jeunes, le simulateur de 1jeune1solution. L'application ne reçoit pas tes réponses. »
class _Source extends StatelessWidget {
  const _Source();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundAltGrey(context),
        border: Border(bottom: BorderSide(color: DsfrColorDecisions.borderDefaultGrey(context))),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s2w, vertical: DsfrSpacings.s1w),
        child: Text(
          PocAidesTextes.source,
          style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textMentionGrey(context)),
        ),
      ),
    );
  }
}

class _Chargement extends StatelessWidget {
  const _Chargement();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: DsfrColorDecisions.backgroundDefaultGrey(context),
      child: Center(
        child: CircularProgressIndicator(
          color: DsfrColorDecisions.backgroundActionHighBlueFrance(context),
          semanticsLabel: PocAidesTextes.chargement,
        ),
      ),
    );
  }
}

/// Hors ligne ou page en erreur : réessayer, ou ouvrir le simulateur dans le navigateur.
class _Erreur extends StatelessWidget {
  const _Erreur({required this.onReessayer, required this.onOuvrirDansLeNavigateur});

  final VoidCallback onReessayer;
  final VoidCallback onOuvrirDansLeNavigateur;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: DsfrColorDecisions.backgroundDefaultGrey(context),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(DsfrSpacings.s3w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const DsfrAlert(type: DsfrAlertType.error, title: PocAidesTextes.erreur),
            const SizedBox(height: DsfrSpacings.s3w),
            DsfrButton(
              label: PocAidesTextes.reessayer,
              icon: DsfrIcons.systemRefreshLine,
              variant: DsfrButtonVariant.primary,
              size: DsfrComponentSize.lg,
              onPressed: onReessayer,
            ),
            const SizedBox(height: DsfrSpacings.s2w),
            // A11y 5.1 : rôle lien, il mène à une page.
            ExternalLinkSemantics(
              label: PocAidesTextes.ouvrirDansLeNavigateur,
              url: pocAidesJeunesAdresseNavigateur,
              onTap: onOuvrirDansLeNavigateur,
              child: DsfrButton(
                label: PocAidesTextes.ouvrirDansLeNavigateur,
                icon: DsfrIcons.systemExternalLinkLine,
                iconLocation: DsfrButtonIconLocation.right,
                variant: DsfrButtonVariant.secondary,
                size: DsfrComponentSize.lg,
                onPressed: onOuvrirDansLeNavigateur,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
