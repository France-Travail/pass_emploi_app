import 'package:pass_emploi_app/features/criteres_recherche_persist/criteres_recherche_persist_state.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_state.dart';
import 'package:pass_emploi_app/features/recherche/emploi/emploi_criteres_recherche.dart';
import 'package:pass_emploi_app/features/recherche/emploi/emploi_filtres_recherche.dart';
import 'package:pass_emploi_app/features/recherche/recherche_actions.dart';
import 'package:pass_emploi_app/features/recherche/service_civique/service_civique_criteres_recherche.dart';
import 'package:pass_emploi_app/features/recherche/service_civique/service_civique_filtres_recherche.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/models/location.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/models/recherche/recherche_request.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_modele.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:redux/redux.dart';

// Lumo (maquettes A3 et B1) : « J'ai préparé ta recherche ». La carte d'une recherche ouvre l'écran de recherche de
// l'application déjà rempli : mots-clés, commune, rayon et, pour les nouvelles offres, « parues cette semaine ».
// C'est la recherche de l'app, lancée comme si le jeune l'avait remplie lui-même ; elle devient donc « sa » dernière
// recherche. Quand la commune n'est pas une commune que l'app connaît déjà pour ce jeune (celle de son questionnaire
// ou de sa dernière recherche), rien n'est rempli : la carte ouvre la page de recherche, et le dit.

/// Les valeurs que le filtre « Publiée depuis » de l'app accepte, en jours.
const pocLumoPublieeDepuisAcceptes = [1, 3, 7, 14, 31];

/// La recherche d'offres d'emploi ou d'alternance à lancer ; null si l'écran ne peut pas être rempli.
RechercheRequest<EmploiCriteresRecherche, EmploiFiltresRecherche>? pocLumoRequeteEmploi(
  Store<AppState> store,
  PocAssistantRechercheComprise recherche,
) {
  final alternance = switch (recherche.type) {
    PocAssistantTypeRecherche.offresEmploi => false,
    PocAssistantTypeRecherche.offresAlternance => true,
    _ => null,
  };
  if (alternance == null) return null;
  final mots = recherche.motsCles.trim();
  final commune = recherche.commune.trim();
  final criteres = store.criteresRechercheUtilisateur;
  // Sans commune sur la carte, la recherche garde le lieu de la dernière recherche du jeune.
  final lieu = commune.isEmpty ? criteres.location : pocLumoLieu(store, commune);
  if (commune.isNotEmpty && lieu == null) return null;
  if (mots.isEmpty && lieu == null) return null;
  final rayon = lieu?.type == LocationType.COMMUNE ? recherche.rayonKm ?? criteres.rayon : null;
  final depuis = recherche.publieeDepuisJours;
  final publieeDepuis = depuis != null && pocLumoPublieeDepuisAcceptes.contains(depuis) ? depuis : null;
  return RechercheRequest(
    EmploiCriteresRecherche(
      keyword: mots,
      location: lieu,
      rechercheType: store.state.configurationState.getBrand().isPassEmploi
          ? RechercheType.offreEmploiAndAlternance
          : RechercheType.from(alternance),
    ),
    rayon != null || publieeDepuis != null
        ? EmploiFiltresRecherche.withFiltres(distance: rayon, publieeDepuis: publieeDepuis)
        : EmploiFiltresRecherche.noFiltre(),
    1,
  );
}

/// La recherche de missions de service civique à lancer : elle ne se remplit qu'avec une commune.
RechercheRequest<ServiceCiviqueCriteresRecherche, ServiceCiviqueFiltresRecherche>? pocLumoRequeteServiceCivique(
  Store<AppState> store,
  PocAssistantRechercheComprise recherche,
) {
  if (recherche.type != PocAssistantTypeRecherche.offresServiceCivique) return null;
  final commune = recherche.commune.trim();
  final lieu = commune.isEmpty ? null : pocLumoLieu(store, commune);
  if (lieu == null) return null;
  return RechercheRequest(
    ServiceCiviqueCriteresRecherche(location: lieu),
    ServiceCiviqueFiltresRecherche.noFiltre(),
    1,
  );
}

/// Le rayon, en kilomètres, que la recherche de la carte appliquera vraiment : celui de la carte, sinon celui de la
/// dernière recherche du jeune. null quand aucun rayon ne sera appliqué, ou que l'écran s'ouvrira vide.
int? pocLumoRayonKm(Store<AppState> store, PocAssistantRechercheComprise recherche) {
  return pocLumoRequeteEmploi(store, recherche)?.filtres.distance;
}

/// Vrai quand la carte ouvrira un écran de recherche déjà rempli.
bool pocLumoRecherchePrete(Store<AppState> store, PocAssistantRechercheComprise recherche) {
  return pocLumoRequeteEmploi(store, recherche) != null || pocLumoRequeteServiceCivique(store, recherche) != null;
}

/// Lance la recherche de la carte dans l'app. Rend vrai si l'écran de recherche s'ouvrira rempli.
bool pocLumoLancerRecherche(Store<AppState> store, PocAssistantRechercheComprise recherche) {
  final emploi = pocLumoRequeteEmploi(store, recherche);
  if (emploi != null) {
    store.dispatch(RechercheRequestAction<EmploiCriteresRecherche, EmploiFiltresRecherche>(emploi));
    return true;
  }
  final serviceCivique = pocLumoRequeteServiceCivique(store, recherche);
  if (serviceCivique != null) {
    store.dispatch(
      RechercheRequestAction<ServiceCiviqueCriteresRecherche, ServiceCiviqueFiltresRecherche>(serviceCivique),
    );
    return true;
  }
  return false;
}

/// La commune nommée par la carte, telle que l'app la connaît déjà : la ville de recherche ou d'habitation du
/// questionnaire, sinon le lieu de la dernière recherche. null pour toute autre commune.
Location? pocLumoLieu(Store<AppState> store, String commune) {
  final cherchee = _cle(commune);
  if (cherchee.isEmpty) return null;
  final questionnaire = store.state.onboardingQuestionnaireState;
  if (questionnaire is OnboardingQuestionnaireSuccessState) {
    final reponses = questionnaire.answers;
    for (final ville in [reponses.villeRecherche, reponses.habitation].whereType<QuestionnaireCommune>()) {
      if (_cle(ville.nomCourt) == cherchee || _cle(ville.nom) == cherchee) {
        return Location(
          libelle: ville.nom,
          code: ville.code,
          type: LocationType.COMMUNE,
          codePostal: ville.codePostal,
          latitude: ville.latitude,
          longitude: ville.longitude,
        );
      }
    }
  }
  final derniere = store.criteresRechercheUtilisateur.location;
  if (derniere != null && derniere.type == LocationType.COMMUNE && _cle(derniere.libelle) == cherchee) return derniere;
  return null;
}

const _sansAccent = {
  'à': 'a', 'â': 'a', 'ä': 'a', 'ç': 'c', 'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', 'î': 'i', 'ï': 'i', //
  'ô': 'o', 'ö': 'o', 'ù': 'u', 'û': 'u', 'ü': 'u', 'ÿ': 'y', 'œ': 'oe', 'æ': 'ae',
};

/// « Saint-Étienne », « saint etienne » et « SAINT ETIENNE » sont la même commune.
String _cle(String texte) {
  final sortie = StringBuffer();
  for (final rune in texte.toLowerCase().runes) {
    final lettre = String.fromCharCode(rune);
    final simple = _sansAccent[lettre] ?? lettre;
    sortie.write(RegExp(r'[a-z0-9]').hasMatch(simple) ? simple : ' ');
  }
  return sortie.toString().trim().replaceAll(RegExp(r'\s+'), ' ');
}
