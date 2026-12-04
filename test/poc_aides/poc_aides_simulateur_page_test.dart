import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/poc_aides/poc_aides_jeunes.dart';
import 'package:pass_emploi_app/poc_aides/poc_aides_simulateur_page.dart';
import 'package:pass_emploi_app/poc_aides/poc_aides_textes.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

// L'écran du simulateur avec une fausse WebView : le test joue les événements de la page (début, fin, erreur, lien
// touché) et regarde ce que l'écran en fait. La vraie page Aides Jeunes, elle, se vérifie sur l'émulateur.

const _pageDeResultats = 'https://mes-aides.1jeune1solution.beta.gouv.fr/simulation/resultats';

void main() {
  late _FausseWebView webView;
  late bool reseau;
  late List<String> liensDuNavigateur;
  final reseauDOrigine = PocAidesJeunes.reseauDisponible;
  final navigateurDOrigine = PocAidesJeunes.ouvrirDansLeNavigateur;

  setUp(() {
    webView = _FausseWebView();
    WebViewPlatform.instance = webView;
    reseau = true;
    liensDuNavigateur = [];
    PocAidesJeunes.reseauDisponible = () async => reseau;
    PocAidesJeunes.ouvrirDansLeNavigateur = (url) async {
      liensDuNavigateur.add(url);
      return true;
    };
  });

  tearDown(() {
    PocAidesJeunes.reseauDisponible = reseauDOrigine;
    PocAidesJeunes.ouvrirDansLeNavigateur = navigateurDOrigine;
  });

  /// Ouvre l'écran par-dessus une page factice, comme depuis le plan.
  Future<void> ouvrir(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(PocAidesSimulateurPage.route()),
              child: const Text('Mon plan'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mon plan'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  /// Le message d'erreur est annoncé au lecteur d'écran après un court délai.
  Future<void> attendreLAnnonce(WidgetTester tester) => tester.pump(const Duration(milliseconds: 200));

  Future<void> attendreLaFermeture(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> toucherLeBouton(WidgetTester tester, String libelle) async {
    final semantique = tester.ensureSemantics();
    await tester.tap(find.bySemanticsLabel(libelle));
    semantique.dispose();
  }

  _FauxControleur controleur() => webView.controleur!;
  _FauxDelegue page() => webView.delegue!;
  Finder messageDErreur() => find.text(PocAidesTextes.erreur);
  Finder rondDeChargement() => find.byType(CircularProgressIndicator);
  bool simulateurOuvert() => find.byType(PocAidesSimulateurPage).evaluate().isNotEmpty;

  Future<void> pageAffichee(WidgetTester tester) async {
    page().debutDePage(pocAidesJeunesAdresse);
    page().finDePage(pocAidesJeunesAdresse);
    await tester.pump();
  }

  group('Hors ligne', () {
    testWidgets("le message d'erreur s'affiche tout de suite, sans montrer une page gardée en cache", (tester) async {
      reseau = false;
      await ouvrir(tester);
      await attendreLAnnonce(tester);

      expect(messageDErreur(), findsOneWidget);
      expect(find.text(PocAidesTextes.reessayer), findsOneWidget);
      expect(find.text(PocAidesTextes.ouvrirDansLeNavigateur), findsOneWidget);
      expect(rondDeChargement(), findsNothing);
      expect(controleur().chargements, isEmpty);
    });

    testWidgets("« Réessayer » ne charge rien tant que le réseau manque, puis charge le simulateur", (tester) async {
      reseau = false;
      await ouvrir(tester);
      await attendreLAnnonce(tester);

      await tester.tap(find.text(PocAidesTextes.reessayer));
      // Le bouton DSFR ignore un 2e appui dans les 500 ms.
      await tester.pump(const Duration(milliseconds: 600));
      expect(messageDErreur(), findsOneWidget);
      expect(controleur().chargements, isEmpty);

      reseau = true;
      await tester.tap(find.text(PocAidesTextes.reessayer));
      await tester.pump();

      expect(messageDErreur(), findsNothing);
      expect(rondDeChargement(), findsOneWidget);
      expect(controleur().chargements, [Uri.parse(pocAidesJeunesAdresse)]);
    });

    testWidgets("« Ouvrir dans le navigateur » ouvre le site complet, l'écran reste", (tester) async {
      reseau = false;
      await ouvrir(tester);
      await attendreLAnnonce(tester);

      await tester.tap(find.text(PocAidesTextes.ouvrirDansLeNavigateur));
      await tester.pump();

      expect(liensDuNavigateur, [pocAidesJeunesAdresseNavigateur]);
      expect(simulateurOuvert(), isTrue);
    });
  });

  group('Chargement', () {
    testWidgets('le simulateur se charge avec JavaScript ; le rond de chargement le cache jusqu’à la fin', (
      tester,
    ) async {
      await ouvrir(tester);

      expect(controleur().chargements, [Uri.parse(pocAidesJeunesAdresse)]);
      expect(controleur().javaScript, JavaScriptMode.unrestricted);
      expect(rondDeChargement(), findsOneWidget);

      await pageAffichee(tester);

      expect(rondDeChargement(), findsNothing);
      expect(messageDErreur(), findsNothing);
    });

    testWidgets("ensuite, une page qui se charge ne cache plus l'écran : une fine barre suffit", (tester) async {
      await ouvrir(tester);
      await pageAffichee(tester);

      page().debutDePage(_pageDeResultats);
      await tester.pump();

      expect(rondDeChargement(), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    });
  });

  group("Correctif d'affichage (bouton « Suivant »)", () {
    testWidgets("à la fin de chaque page du simulateur, l'app ajoute sa règle d'affichage, et seulement là", (
      tester,
    ) async {
      await ouvrir(tester);
      expect(controleur().scripts, isEmpty);

      await pageAffichee(tester);
      expect(controleur().scripts, [pocAidesCorrectifDAffichage]);

      page().finDePage('about:blank');
      await tester.pump();
      expect(controleur().scripts, [pocAidesCorrectifDAffichage]);
    });

    test("la règle ne lit rien de la page : ni champ, ni cookie, ni stockage, ni envoi", () {
      const lectures = [
        'cookie',
        'Storage',
        '.value',
        'querySelector',
        'fetch',
        'XMLHttpRequest',
        'postMessage',
        'sendBeacon',
      ];
      for (final lecture in lectures) {
        expect(pocAidesCorrectifDAffichage, isNot(contains(lecture)), reason: lecture);
      }
      expect(pocAidesCorrectifDAffichage, contains('.aj-iframe-content { overflow-x: hidden; }'));
    });
  });

  group('Erreurs', () {
    testWidgets("seule une erreur de la page elle-même affiche le message, pas celle d'une image", (tester) async {
      await ouvrir(tester);
      await pageAffichee(tester);

      page().erreur(const WebResourceError(errorCode: -2, description: 'image', isForMainFrame: false));
      await attendreLAnnonce(tester);
      expect(messageDErreur(), findsNothing);

      page().erreur(const WebResourceError(errorCode: -2, description: 'hors ligne', isForMainFrame: true));
      await attendreLAnnonce(tester);
      expect(messageDErreur(), findsOneWidget);
    });

    testWidgets("une page du simulateur en erreur HTTP affiche le message ; un appel de la page en erreur, non", (
      tester,
    ) async {
      await ouvrir(tester);
      await pageAffichee(tester);

      page().erreurHttp(_erreurHttp('https://mes-aides.1jeune1solution.beta.gouv.fr/api/simulation', 500));
      await attendreLAnnonce(tester);
      expect(messageDErreur(), findsNothing);

      page().erreurHttp(_erreurHttp(pocAidesJeunesAdresse, 404));
      await attendreLAnnonce(tester);
      expect(messageDErreur(), findsOneWidget);
    });

    testWidgets("« Réessayer » recharge la page du simulateur où était le jeune", (tester) async {
      await ouvrir(tester);
      await pageAffichee(tester);
      await page().demandeDePage(const NavigationRequest(url: _pageDeResultats, isMainFrame: true));
      page().erreur(const WebResourceError(errorCode: -2, description: 'hors ligne', isForMainFrame: true));
      await attendreLAnnonce(tester);

      await tester.tap(find.text(PocAidesTextes.reessayer));
      await tester.pump();

      expect(controleur().chargements.last, Uri.parse(_pageDeResultats));
    });
  });

  group('Liens', () {
    testWidgets("un lien vers un autre site s'ouvre dans le navigateur, le jeune reste sur le simulateur", (
      tester,
    ) async {
      await ouvrir(tester);
      await pageAffichee(tester);

      final decision = await page().demandeDePage(
        const NavigationRequest(url: 'https://www.caf.fr/allocataires', isMainFrame: true),
      );
      await tester.pump();

      expect(decision, NavigationDecision.prevent);
      expect(liensDuNavigateur, ['https://www.caf.fr/allocataires']);
      expect(simulateurOuvert(), isTrue);
    });

    testWidgets("une page du simulateur s'ouvre dans l'écran, sans navigateur", (tester) async {
      await ouvrir(tester);
      await pageAffichee(tester);

      final decision = await page().demandeDePage(const NavigationRequest(url: _pageDeResultats, isMainFrame: true));

      expect(decision, NavigationDecision.navigate);
      expect(liensDuNavigateur, isEmpty);
    });
  });

  group('Retour et fermeture', () {
    testWidgets("la touche retour d'Android revient à la page précédente du simulateur", (tester) async {
      await ouvrir(tester);
      await pageAffichee(tester);
      controleur().peutReculer = true;

      await tester.binding.handlePopRoute();
      await tester.pump();

      expect(controleur().reculs, 1);
      expect(simulateurOuvert(), isTrue);
    });

    testWidgets('sans page précédente, la touche retour ferme le simulateur', (tester) async {
      await ouvrir(tester);
      await pageAffichee(tester);

      await tester.binding.handlePopRoute();
      await attendreLaFermeture(tester);

      expect(simulateurOuvert(), isFalse);
      expect(controleur().reculs, 0);
    });

    testWidgets("le bouton « Retour » de la barre fait comme la touche d'Android", (tester) async {
      await ouvrir(tester);
      await pageAffichee(tester);
      controleur().peutReculer = true;

      await toucherLeBouton(tester, Strings.back);
      await tester.pump();

      expect(controleur().reculs, 1);
      expect(simulateurOuvert(), isTrue);
    });

    testWidgets('la croix ferme tout de suite, même avec une page précédente', (tester) async {
      await ouvrir(tester);
      await pageAffichee(tester);
      controleur().peutReculer = true;

      await toucherLeBouton(tester, PocAidesTextes.fermer);
      await attendreLaFermeture(tester);

      expect(simulateurOuvert(), isFalse);
      expect(controleur().reculs, 0);
    });

    testWidgets("pendant le message d'erreur, la touche retour ferme le simulateur", (tester) async {
      reseau = false;
      await ouvrir(tester);
      await attendreLAnnonce(tester);
      controleur().peutReculer = true;

      await tester.binding.handlePopRoute();
      await attendreLaFermeture(tester);

      expect(simulateurOuvert(), isFalse);
      expect(controleur().reculs, 0);
    });
  });
}

HttpResponseError _erreurHttp(String url, int statut) {
  final uri = Uri.parse(url);
  return HttpResponseError(
    request: WebResourceRequest(uri: uri),
    response: WebResourceResponse(uri: uri, statusCode: statut),
  );
}

class _FausseWebView extends WebViewPlatform {
  _FauxControleur? controleur;
  _FauxDelegue? delegue;

  @override
  PlatformWebViewController createPlatformWebViewController(PlatformWebViewControllerCreationParams params) {
    return controleur = _FauxControleur(params);
  }

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(PlatformNavigationDelegateCreationParams params) {
    return delegue = _FauxDelegue(params);
  }

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(PlatformWebViewWidgetCreationParams params) {
    return _FausseVue(params);
  }
}

class _FauxControleur extends PlatformWebViewController {
  _FauxControleur(super.params) : super.implementation();

  final chargements = <Uri>[];
  final scripts = <String>[];
  JavaScriptMode? javaScript;
  bool peutReculer = false;
  int reculs = 0;

  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async {
    javaScript = javaScriptMode;
  }

  @override
  Future<void> runJavaScript(String javaScript) async {
    scripts.add(javaScript);
  }

  @override
  Future<void> setPlatformNavigationDelegate(PlatformNavigationDelegate handler) async {}

  @override
  Future<void> loadRequest(LoadRequestParams params) async {
    chargements.add(params.uri);
  }

  @override
  Future<bool> canGoBack() async => peutReculer;

  @override
  Future<void> goBack() async {
    reculs++;
  }
}

class _FauxDelegue extends PlatformNavigationDelegate {
  _FauxDelegue(super.params) : super.implementation();

  late NavigationRequestCallback demandeDePage;
  late PageEventCallback debutDePage;
  late PageEventCallback finDePage;
  late WebResourceErrorCallback erreur;
  late HttpResponseErrorCallback erreurHttp;

  @override
  Future<void> setOnNavigationRequest(NavigationRequestCallback onNavigationRequest) async {
    demandeDePage = onNavigationRequest;
  }

  @override
  Future<void> setOnPageStarted(PageEventCallback onPageStarted) async {
    debutDePage = onPageStarted;
  }

  @override
  Future<void> setOnPageFinished(PageEventCallback onPageFinished) async {
    finDePage = onPageFinished;
  }

  @override
  Future<void> setOnWebResourceError(WebResourceErrorCallback onWebResourceError) async {
    erreur = onWebResourceError;
  }

  @override
  Future<void> setOnHttpError(HttpResponseErrorCallback onHttpError) async {
    erreurHttp = onHttpError;
  }

  @override
  Future<void> setOnSSlAuthError(SslAuthErrorCallback onSslAuthError) async {}
}

class _FausseVue extends PlatformWebViewWidget {
  _FausseVue(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
