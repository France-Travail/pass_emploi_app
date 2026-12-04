import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:pass_emploi_app/features/connectivity/connectivity_state.dart' show ConnectivityResultExtension;
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/poc_aides/poc_aides_simulateur_page.dart';
import 'package:pass_emploi_app/utils/launcher_utils.dart';

// POC « Aides Jeunes » (branche poc) : le simulateur d'aides de 1jeune1solution s'ouvre dans l'app (WebView) quand le
// jeune parle d'argent : sa tâche du plan, l'encart « Ta première suggestion » et l'assistant IA. Tous les autres liens
// partent toujours dans le navigateur. L'app ne lit et n'enregistre rien de ce qui est saisi dans le simulateur.
//
// En mode démo, seul le simulateur se charge depuis internet (exception voulue par Steph le 04/12/2026).

/// Hôte du simulateur. La tâche du plan est reconnue à son adresse, pas à son id : ainsi, elle s'ouvre dans l'app avec
/// le plan de la démo comme avec ceux de l'API (invité, compte connecté).
const pocAidesJeunesHote = 'mes-aides.1jeune1solution.beta.gouv.fr';

/// L'adresse que produit le script d'intégration d'Aides Jeunes : thème DSFR, sans l'en-tête du site.
const pocAidesJeunesAdresse =
    'https://mes-aides.1jeune1solution.beta.gouv.fr/?iframe=true&theme=default-dsfr&data-with-logo=true'
    '&utm_source=app-1j1s-poc';

/// Dans le navigateur (simulateur qui ne s'affiche pas dans l'app) : le site complet, avec son en-tête.
const pocAidesJeunesAdresseNavigateur = 'https://mes-aides.1jeune1solution.beta.gouv.fr/?utm_source=app-1j1s-poc';

/// Correctif d'affichage du site en mode intégré (relevé le 04/12/2026) : son menu « Sommaire » dépasse de 16 px sur
/// un téléphone, la page devient plus large que l'écran et le bouton « Suivant » colle au bord droit. L'app ajoute
/// cette seule règle d'affichage à la page : elle n'y lit rien, et si le site change, la règle ne fait plus rien.
/// À signaler à l'équipe Aides Jeunes, pour une correction chez eux.
const pocAidesCorrectifDAffichage = '''
(function () {
  if (document.getElementById('app-1j1s-correctif')) return;
  var regle = document.createElement('style');
  regle.id = 'app-1j1s-correctif';
  regle.textContent = '.aj-iframe-content { overflow-x: hidden; }';
  (document.head || document.documentElement).appendChild(regle);
})();''';

/// Vrai pour une page du simulateur Aides Jeunes.
bool pocEstLeSimulateurAidesJeunes(String? url) {
  final uri = url == null ? null : Uri.tryParse(url.trim());
  if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) return false;
  return uri.host.toLowerCase() == pocAidesJeunesHote;
}

/// Vrai pour la suggestion du plan qui mène au simulateur (« Je découvre l'ensemble des aides auxquelles je peux
/// prétendre », service « Aides Jeunes »).
bool pocEstLaTacheAidesJeunes(ActionPlanAction action) {
  return action.kind == ActionPlanActionKind.link && pocEstLeSimulateurAidesJeunes(action.url);
}

enum PocAidesNavigation { resteDansLeSimulateur, ouvreDansLeNavigateur, bloquee }

/// Où va une page demandée depuis le simulateur. Le jeune reste sur le simulateur : une page d'un autre domaine (par
/// exemple « Faire la demande », vers caf.fr) s'ouvre dans le navigateur, hors de l'app, comme un e-mail ou un numéro
/// de téléphone. Un cadre intégré à la page (vidéo, carte) ne change pas de page : il reste.
PocAidesNavigation pocAidesNavigation(String url, {bool cadrePrincipal = true}) {
  if (!cadrePrincipal) return PocAidesNavigation.resteDansLeSimulateur;
  final uri = Uri.tryParse(url.trim());
  if (uri == null || uri.scheme.isEmpty) return PocAidesNavigation.bloquee;
  return switch (uri.scheme.toLowerCase()) {
    'about' || 'blob' || 'data' => PocAidesNavigation.resteDansLeSimulateur,
    'javascript' => PocAidesNavigation.bloquee,
    'http' || 'https' =>
      pocEstLeSimulateurAidesJeunes(url)
          ? PocAidesNavigation.resteDansLeSimulateur
          : PocAidesNavigation.ouvreDansLeNavigateur,
    _ => PocAidesNavigation.ouvreDansLeNavigateur,
  };
}

abstract final class PocAidesJeunes {
  /// Ouvre le simulateur dans l'app ; se termine quand le jeune le referme. Les tests le remplacent : un test widget
  /// n'affiche pas de vraie WebView.
  static Future<void> Function(BuildContext context) ouvrirSimulateur = _ouvrirLaPage;

  /// Ouvre une adresse hors de l'app (navigateur, messagerie, téléphone). Les tests le remplacent.
  static Future<bool> Function(String url) ouvrirDansLeNavigateur = launchExternalUrl;

  /// Vrai si le téléphone a un réseau (Wi-Fi, données mobiles). Hors ligne, le simulateur montre tout de suite son
  /// message d'erreur : sinon le téléphone afficherait la page gardée en cache depuis la dernière visite, et le jeune ne
  /// verrait le problème qu'aux résultats. Les tests le remplacent.
  static Future<bool> Function() reseauDisponible = _reseauDisponible;

  /// Le lien d'une suggestion du plan : le simulateur Aides Jeunes s'ouvre dans l'app, tout autre site dans le
  /// navigateur. Rend vrai quand c'était le simulateur et que le jeune vient de le refermer.
  static Future<bool> ouvrirLienDuPlan(BuildContext context, String url) async {
    if (!pocEstLeSimulateurAidesJeunes(url)) {
      ouvrirDansLeNavigateur(url);
      return false;
    }
    await ouvrirSimulateur(context);
    return true;
  }

  static Future<void> _ouvrirLaPage(BuildContext context) => Navigator.of(context).push(PocAidesSimulateurPage.route());

  static Future<bool> _reseauDisponible() async {
    try {
      return (await Connectivity().checkConnectivity()).isOnline();
    } catch (_) {
      // On ne sait pas : on tente le chargement, la page dira si elle échoue.
      return true;
    }
  }
}
