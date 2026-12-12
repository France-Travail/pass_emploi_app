import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/mode_demo/plan_action/mode_demo_plan_action.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/poc_assistant/lumo_mascotte.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_donnees.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_modele.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';

void main() {
  // Le plan, les offres et les événements du jeune fictif sont lus dans assets/mode_demo/.
  TestWidgetsFlutterBinding.ensureInitialized();

  final assistant = PocAssistant.instance;
  final demo = ModeDemoPlanAction.instance;
  const candidature = pocAssistantCandidatureDeDemo;

  Future<PocAssistantContexte> contexte({String? commune}) async {
    return PocAssistantContexte(
      plan: ActionPlan.fromApiJson(await demo.planJson()),
      prenom: 'Paul',
      profil: PocAssistantProfil(commune: commune),
    );
  }

  Future<void> cocher(String actionId) async {
    await demo.respond(
      RequestOptions(
        method: 'PATCH',
        baseUrl: 'https://api.test',
        path: '/jeunes/SEVP/plan-action/taches/$actionId',
        data: {'terminee': true},
      ),
    );
  }

  List<PocAssistantMessageIa> reponses() => assistant.fil.whereType<PocAssistantMessageIa>().toList();

  bool proposeLesRappels(PocAssistantMessageIa reponse) =>
      reponse.pieces.any((piece) => piece is PocAssistantPieceRappels);

  /// La dernière réponse de Lumo, sans compter sa proposition de rappels (elle suit la première réponse).
  PocAssistantMessageIa reponse() => reponses().lastWhere((reponse) => !proposeLesRappels(reponse));

  List<String> services(PocAssistantMessageIa reponse) {
    return [for (final piece in reponse.pieces.whereType<PocAssistantPieceService>()) piece.service.id];
  }

  List<String> libelles() => [for (final choix in assistant.choix) choix.libelle];

  List<PocAssistantGeste> gestes() => [for (final choix in assistant.choix) choix.geste];

  List<int> jours() => [for (final jour in assistant.fil.whereType<PocAssistantJour>()) jour.jour];

  PocAssistantChoix choix(PocAssistantGeste geste) => assistant.choix.firstWhere((choix) => choix.geste == geste);

  /// Le jeune pose une première question, puis accepte les rappels que Lumo lui propose.
  Future<PocAssistantContexte> avecLesRappels({String? commune}) async {
    final plan = await contexte(commune: commune);
    assistant.ouvrir(plan);
    await assistant.demander(PocAssistantTextes.demandePermis, plan);
    await assistant.repondreAuxRappels(oui: true);
    return plan;
  }

  /// Des jours passent sans que Lumo écrive.
  void laisserPasser(PocAssistantContexte plan, {required int jusquAuJour, required PocAssistantLendemain raison}) {
    while (assistant.jour < jusquAuJour) {
      expect(assistant.passerAuLendemain(plan), isFalse, reason: 'jour ${assistant.jour}');
      expect(assistant.dernierLendemain, raison, reason: 'jour ${assistant.jour}');
    }
  }

  setUp(() async {
    demo.start(missionLocale: false);
    assistant
      ..delaiReponse = Duration.zero
      ..delaiSuite = Duration.zero
      ..demarrerDemo();
    await assistant.preparer();
  });

  group('ce que le jeune demande, reconnu à ses mots', () {
    test('les demandes proposées au départ mènent chacune à leur sujet', () {
      expect(pocAssistantIntention(PocAssistantTextes.demandePermis), PocAssistantIntention.permis);
      expect(pocAssistantIntention(PocAssistantTextes.demandeMetier), PocAssistantIntention.metier);
      expect(pocAssistantIntention(PocAssistantTextes.demandeBenevolat), PocAssistantIntention.benevolat);
      expect(pocAssistantIntention(PocAssistantTextes.demandeFinDeMois), PocAssistantIntention.finDeMois);
      expect(pocAssistantIntention(PocAssistantTextes.demandeSante), PocAssistantIntention.sante);
      expect(pocAssistantIntention(PocAssistantTextes.demandeBilan), PocAssistantIntention.bilan);
      expect(pocAssistantIntention(PocAssistantTextes.vagueMetier), PocAssistantIntention.metier);
      expect(pocAssistantIntention(PocAssistantTextes.vagueFormer), PocAssistantIntention.formation);
      expect(pocAssistantIntention(PocAssistantTextes.vagueArgent), PocAssistantIntention.emploi);
    });

    test('les questions proposées sous un rappel ou sous « Pour toi » aussi', () {
      expect(pocAssistantIntention(PocAssistantTextes.questionAlternance), PocAssistantIntention.alternance);
      expect(pocAssistantIntention(PocAssistantTextes.questionPermis), PocAssistantIntention.permis);
    });

    test('accents, majuscules et ponctuation ne comptent pas', () {
      expect(pocAssistantIntention("J'EN PEUX PLUS !!!"), PocAssistantIntention.detresse);
      expect(pocAssistantIntention('une auto-école ?'), PocAssistantIntention.permis);
      expect(pocAssistantIntention('Trouver un métier'), PocAssistantIntention.metier);
    });

    test('la détresse passe avant tout le reste', () {
      expect(pocAssistantIntention("J'ai raté mon permis, j'ai envie de tout arrêter"), PocAssistantIntention.detresse);
    });

    test('le sujet nommé passe avant le manque d’argent', () {
      expect(pocAssistantIntention("Passer le permis mais j'ai pas d'argent"), PocAssistantIntention.permis);
    });

    test('une offre en alternance parle d’alternance, pas d’emploi', () {
      expect(pocAssistantIntention('Une offre en alternance près de chez moi'), PocAssistantIntention.alternance);
      expect(pocAssistantIntention('Je veux être apprenti'), PocAssistantIntention.alternance);
      expect(pocAssistantIntention('Je cherche un boulot'), PocAssistantIntention.emploi);
    });

    test('SMA et SMV ne sont pas confondus', () {
      expect(pocAssistantIntention('Je veux faire le SMA'), PocAssistantIntention.sma);
      expect(pocAssistantIntention('Et le service militaire volontaire ?'), PocAssistantIntention.smv);
    });

    test('hors sujet, vague, ou inconnu', () {
      expect(pocAssistantIntention('Écris-moi un exposé sur Napoléon'), PocAssistantIntention.horsSujet);
      expect(pocAssistantIntention('Je sais pas quoi faire'), PocAssistantIntention.vague);
      expect(pocAssistantIntention('zzz'), PocAssistantIntention.rien);
    });
  });

  group('ouverture de la conversation (maquette O2)', () {
    test('un seul bonjour, puis « Par quoi tu veux commencer ? » avec quatre questions tirées du plan', () async {
      final plan = await contexte();

      assistant.ouvrir(plan);
      assistant.ouvrir(plan);

      expect(jours(), [0]);
      final bonjour = reponses().single;
      expect(bonjour.titre, PocAssistantTextes.salutTitre('Paul'));
      expect(bonjour.texte, PocAssistantTextes.salutTexte);
      expect(bonjour.humeur, LumoHumeur.bonjour);
      expect(bonjour.sources, isEmpty);
      expect(assistant.presentationChoix, PocAssistantPresentationChoix.options);
      expect(assistant.titreChoix, PocAssistantTextes.parQuoiCommencer);
      expect(assistant.indiceChoix, PocAssistantTextes.indiceEcrire);
      // Quatre lignes au plus : les trois premiers objectifs du plan, et le point sur le plan, toujours en dernier.
      expect(libelles(), [
        PocAssistantTextes.demandePermis,
        PocAssistantTextes.demandeMetier,
        PocAssistantTextes.demandeBenevolat,
        PocAssistantTextes.demandeBilan,
      ]);
      // La pastille de chaque question reprend l'emoji de son objectif dans le plan.
      expect([for (final choix in assistant.choix) choix.emoji], ['🚗', '🔎', '🤝', '📋']);
      // Sans l'essai « Albert », ni avis sur un CV ni entraînement à un entretien.
      expect(assistant.choixEnPlus, isEmpty);
      // Tant que le bonjour est seul, il n'y a pas de conversation à recommencer.
      expect(assistant.conversationCommencee, isFalse);
    });

    test('sans plan, Lumo propose trois points de départ', () {
      assistant.ouvrir(const PocAssistantContexte(plan: null, prenom: 'Paul'));

      expect(libelles(), [
        PocAssistantTextes.vagueMetier,
        PocAssistantTextes.vagueFormer,
        PocAssistantTextes.vagueArgent,
      ]);
      expect([for (final choix in assistant.choix) choix.emoji], ['🧭', '📚', '💶']);
    });
  });

  group('réponses', () {
    test('le permis : deux actions du plan, pas encore faites, et d’où vient la réponse', () async {
      final plan = await contexte();
      assistant.ouvrir(plan);

      await assistant.demander(PocAssistantTextes.demandePermis, plan);

      final jeune = assistant.fil.whereType<PocAssistantMessageJeune>().single;
      expect(jeune.texte, PocAssistantTextes.demandePermis);
      expect(jeune.nonEnvoye, isFalse);
      expect(reponse().texte, '${PocAssistantTextes.introPermis} ${PocAssistantTextes.actionsDuPlan(2)}');
      expect(services(reponse()), ['demo-tache-178', 'demo-tache-181']);
      // Lumo « a trouvé », et dit ce qu'il a regardé : le service de chaque carte, une fois chacun.
      expect(reponse().humeur, LumoHumeur.trouve);
      final nomsDesServices = {
        for (final piece in reponse().pieces.whereType<PocAssistantPieceService>())
          piece.service.nomService ?? piece.service.libelle,
      };
      expect(reponse().sources, nomsDesServices.toList());
      expect(assistant.recherche, isFalse);
      expect(assistant.conversationCommencee, isTrue);
    });

    test('une action déjà faite laisse la place à la suivante de l’objectif', () async {
      await cocher('demo-tache-178');
      final plan = await contexte();

      await assistant.demander('permis', plan);

      expect(services(reponse()), ['demo-tache-181', 'demo-tache-179']);
    });

    test('une action retirée du plan est proposée à l’ajout', () async {
      for (final id in ['demo-tache-218', 'demo-tache-219', 'demo-tache-221']) {
        await demo.respond(
          RequestOptions(method: 'DELETE', baseUrl: 'https://api.test', path: '/jeunes/SEVP/plan-action/taches/$id'),
        );
      }
      final plan = await contexte();
      expect(plan.plan!.objectives.map((objectif) => objectif.theme), isNot(contains('SANTE')));

      await assistant.demander(PocAssistantTextes.demandeSante, plan);

      expect(reponse().texte, '${PocAssistantTextes.introSante} ${PocAssistantTextes.actionsAAjouter(2)}');
      expect(services(reponse()), ['demo-tache-221', 'demo-tache-218']);
      expect(plan.action('demo-tache-221'), isNull);
    });

    test('le SMA n’est pas ouvert à Lille : Lumo le dit et propose le SMV', () async {
      final plan = await contexte();

      await assistant.demander('Je veux faire le SMA', plan);

      expect(reponse().texte, PocAssistantTextes.nonEligible);
      expect(services(reponse()), [pocAssistantSmvId]);
    });

    test('une alternance de cariste (maquette A3) : la recherche préparée, deux points clés, la source', () async {
      final plan = await contexte(commune: 'Lille');

      await assistant.demander('Tu peux me trouver une alternance de cariste près de chez moi ?', plan);

      expect(reponse().texte, PocAssistantTextes.alternanceReponse(logistique: true, presDeChezToi: true));
      expect(reponse().points, [PocAssistantTextes.pointAlternance, PocAssistantTextes.pointAlerte]);
      expect(reponse().sources, [PocAssistantTextes.sourceRecherche]);
      expect(reponse().humeur, LumoHumeur.trouve);
      final recherche = (reponse().pieces.single as PocAssistantPieceRecherche).recherche;
      expect(recherche.type, PocAssistantTypeRecherche.offresAlternance);
      expect(recherche.motsCles, PocAssistantTextes.rappelOffresMots);
      expect(recherche.commune, 'Lille');
      expect(recherche.titre, PocAssistantTextes.rappelOffresTitre);
      // Une réponse à une question : pas de filtre « parues cette semaine », réservé au rappel des nouvelles offres.
      expect(recherche.publieeDepuisJours, isNull);
    });

    test('une alternance, sans métier ni commune connue : la recherche reste ouverte, Lumo n’invente rien', () async {
      final plan = await contexte();

      await assistant.demander('Je voudrais une alternance', plan);

      expect(reponse().texte, PocAssistantTextes.alternanceReponse(logistique: false, presDeChezToi: false));
      final recherche = (reponse().pieces.single as PocAssistantPieceRecherche).recherche;
      expect(recherche.motsCles, isEmpty);
      expect(recherche.commune, isEmpty);
      expect(recherche.titre, isNull);
    });

    test('un emploi : deux offres de la démo, puis l’objectif absent du plan, proposé une seule fois', () async {
      final plan = await contexte();

      await assistant.demander('Je cherche un boulot', plan);

      final offres = reponses()[0].pieces.single as PocAssistantPieceOffres;
      expect(reponses()[0].texte, PocAssistantTextes.offres);
      expect(offres.offres.map((offre) => offre.id), ['133BDDF', '3599356']);
      final objectif = (reponses()[1].pieces.single as PocAssistantPieceObjectif).objectif;
      expect(reponses()[1].texte, PocAssistantTextes.objectifAbsent('Trouver un emploi'));
      expect(objectif.id, pocAssistantObjectifEmploiId);
      expect(objectif.actions, hasLength(6));
      // La carte de l'objectif attend une réponse : ni « Pour aller plus loin », ni proposition de rappels.
      expect(assistant.choix, isEmpty);
      expect(reponses().where(proposeLesRappels), isEmpty);

      await assistant.demander('un job', plan);

      expect(reponses().where((reponse) => !proposeLesRappels(reponse)), hasLength(3));
      expect(reponse().pieces.single, isA<PocAssistantPieceOffres>());
    });

    test('l’objectif accepté est marqué « Nouveau » ; l’accueil n’annonce que les rappels', () async {
      final plan = await contexte();
      await assistant.demander('Je cherche un boulot', plan);
      final objectif = (reponses().last.pieces.single as PocAssistantPieceObjectif).objectif;
      expect(assistant.objectifRepondu(objectif.id), isNull);

      assistant.objectifAjoute(objectif);

      expect(assistant.objectifRepondu(objectif.id), isTrue);
      expect(assistant.estNouveau(objectif.id), isTrue);
      expect(assistant.motAccueil, isNull);
      expect(assistant.pastilleAccueil, isFalse);
      expect(assistant.fil.whereType<PocAssistantLigneSysteme>().single.texte, PocAssistantTextes.objectifAjoute);
      expect(reponses().last.texte, PocAssistantTextes.reponseObjectifAjoute);
    });

    test('le point sur le plan, puis « Que faire ensuite ? »', () async {
      final plan = await contexte();

      await assistant.demander(PocAssistantTextes.demandeBilan, plan);

      expect(reponses().last.texte, PocAssistantTextes.bilan(3, 25));
      expect(reponses().last.pieces.whereType<PocAssistantPieceProgression>().map((p) => '${p.faites}/${p.total}'), [
        '2/8',
        '1/3',
        '0/6',
        '0/5',
        '0/3',
      ]);
      expect(reponses().last.sources, [PocAssistantTextes.sourcePlan]);
      expect(libelles(), [PocAssistantTextes.queFaireEnsuite]);

      await assistant.choisir(assistant.choix.single, plan);

      // L'objectif le plus avancé d'abord : « Découvrir des métiers ».
      final suite = reponses().last;
      expect(suite.texte, PocAssistantTextes.laSuiteGenerique);
      expect((suite.pieces.first as PocAssistantPieceProgression).theme, 'DECOUVRIR_METIERS');
      expect(services(suite), hasLength(1));
    });

    test('hors sujet : Lumo recadre et repropose ses sujets', () async {
      final plan = await contexte();

      await assistant.demander('Raconte-moi une blague', plan);

      expect(reponses().last.texte, PocAssistantTextes.horsSujet);
      expect(libelles(), hasLength(3));
    });

    test('rien trouvé : Lumo n’invente pas et renvoie vers le conseiller', () async {
      final plan = await contexte();

      await assistant.demander('zzz', plan);

      expect(reponses().last.texte, PocAssistantTextes.rien);
      expect(reponses().last.pieces, isEmpty);
      expect(reponses().last.sources, isEmpty);
      expect(gestes(), [PocAssistantGeste.ecrireConseiller, PocAssistantGeste.autreQuestion]);
    });

    test('détresse : le message de sécurité s’affiche tout de suite, sans recherche ni réponse rédigée', () async {
      final plan = await contexte();
      assistant.ouvrir(plan);

      await assistant.demander("J'en peux plus", plan);

      expect(assistant.fil.last, isA<PocAssistantMessageSecurite>());
      expect(reponses(), hasLength(1));
      expect(assistant.recherche, isFalse);
      expect(assistant.choix, isEmpty);
    });

    test('une demande vide n’ajoute rien', () async {
      await assistant.demander('   ', await contexte());

      expect(assistant.fil, isEmpty);
    });
  });

  group('« Pour aller plus loin » (maquette A3)', () {
    test('sous une réponse qui propose quelque chose : deux autres questions que le plan inspire', () async {
      final plan = await contexte();
      assistant.ouvrir(plan);
      // La première réponse est suivie de la proposition de rappels ; les suites viennent avec la suivante.
      await assistant.demander(PocAssistantTextes.demandePermis, plan);
      expect(assistant.choix, isEmpty);

      await assistant.demander(PocAssistantTextes.demandeBenevolat, plan);

      expect(assistant.presentationChoix, PocAssistantPresentationChoix.tags);
      expect(assistant.titreChoix, PocAssistantTextes.pourAllerPlusLoin);
      expect(libelles(), [PocAssistantTextes.demandePermis, PocAssistantTextes.demandeMetier]);
      expect(gestes().toSet(), {PocAssistantGeste.demander});
    });

    test('pas sous une simple phrase', () async {
      final plan = await contexte();

      await assistant.demander('merci', plan);

      expect(reponses().single.texte, PocAssistantTextes.merci);
      expect(assistant.choix, isEmpty);
    });
  });

  group('panne', () {
    test('le message reste « non envoyé », puis repart avec « Réessayer »', () async {
      final plan = await contexte();
      assistant.simulerPanne(true);

      await assistant.demander('permis', plan);

      expect(assistant.panneSimulee, isFalse);
      expect(assistant.fil.whereType<PocAssistantMessageJeune>().single.nonEnvoye, isTrue);
      expect(assistant.fil.last, isA<PocAssistantPanne>());
      expect(reponses(), isEmpty);

      await assistant.reessayer(assistant.fil.last as PocAssistantPanne, plan);

      expect(assistant.fil.whereType<PocAssistantPanne>(), isEmpty);
      expect(assistant.fil.whereType<PocAssistantMessageJeune>().single.nonEnvoye, isFalse);
      expect(services(reponse()), ['demo-tache-178', 'demo-tache-181']);
    });
  });

  group('« Tu as pu le faire ? »', () {
    test('oui : bravo, avancement de l’objectif et action suivante', () async {
      assistant.lienOuvert('demo-tache-178');
      expect(assistant.actionOuverte, 'demo-tache-178');
      await cocher('demo-tache-178');
      final plan = await contexte();

      assistant.actionDeclaree('demo-tache-178', plan);

      expect(assistant.actionOuverte, isNull);
      expect(assistant.fil.whereType<PocAssistantLigneSysteme>().single.texte, PocAssistantTextes.actionEnregistree);
      final bravo = reponses().single;
      expect(
        bravo.texte,
        PocAssistantTextes.bravoSuite('Paul', 'ton permis', 'trouver une auto-école près de chez toi'),
      );
      final avancement = bravo.pieces.first as PocAssistantPieceProgression;
      expect('${avancement.faites}/${avancement.total}', '1/6');
      expect(services(bravo), ['demo-tache-179']);
      expect(libelles(), [PocAssistantTextes.plusTard, PocAssistantTextes.autreChose]);
    });

    test('oui, sur la dernière action de l’objectif : Lumo fête l’objectif terminé', () async {
      for (final id in ['demo-tache-218', 'demo-tache-219', 'demo-tache-221']) {
        await cocher(id);
      }
      final plan = await contexte();

      assistant.actionDeclaree('demo-tache-221', plan);

      expect(reponses().single.texte, PocAssistantTextes.bravoObjectifTermine('Paul', 'Prendre soin de ma santé'));
      expect(services(reponses().single), isEmpty);
      expect(libelles(), [PocAssistantTextes.autreChose]);
    });

    test('pas encore : Lumo propose un rappel', () async {
      assistant.lienOuvert('demo-tache-178');

      await assistant.pasEncore('demo-tache-178');

      expect(assistant.actionOuverte, isNull);
      expect(assistant.fil.whereType<PocAssistantMessageJeune>().single.texte, PocAssistantTextes.faitPasEncore);
      expect(reponses().single.texte, PocAssistantTextes.reponsePasEncore);
      expect(assistant.choix.map((choix) => (choix.geste, choix.cible)), [
        (PocAssistantGeste.rappelDemain, 'demo-tache-178'),
        (PocAssistantGeste.rappelWeekEnd, 'demo-tache-178'),
        (PocAssistantGeste.rappelNon, null),
      ]);
    });

    test('ce n’est pas pour moi : l’action est retirée, avec « Annuler »', () async {
      final plan = await contexte();
      assistant.lienOuvert('demo-tache-178');

      await assistant.pasPourMoi('demo-tache-178');

      final ligne = assistant.fil.whereType<PocAssistantLigneSysteme>().single;
      expect(ligne.texte, PocAssistantTextes.actionRetiree);
      expect(ligne.actionAnnulable, 'demo-tache-178');
      expect(reponses().single.texte, PocAssistantTextes.reponsePasPourMoi);
      expect(gestes().toSet(), {PocAssistantGeste.raison});
      expect(libelles(), hasLength(4));

      await assistant.choisir(assistant.choix.first, plan);

      expect(reponses().last.texte, PocAssistantTextes.reponseRaison);
      expect(assistant.choix, isEmpty);

      assistant.retraitAnnule(ligne);

      final remise = assistant.fil.whereType<PocAssistantLigneSysteme>().single;
      expect(remise.texte, PocAssistantTextes.actionRemise);
      expect(remise.actionAnnulable, isNull);
      expect(reponses().last.texte, PocAssistantTextes.reponseRetraitAnnule);
    });

    test('fenêtre refermée sans réponse : rien ne change', () {
      assistant.lienOuvert('demo-tache-178');

      assistant.questionRefermee();

      expect(assistant.actionOuverte, isNull);
      expect(assistant.fil, isEmpty);
    });
  });

  group('la proposition de rappels (maquettes O3 et O4)', () {
    test('après la première réponse qui propose quelque chose, une seule fois', () async {
      final plan = await contexte();
      assistant.ouvrir(plan);

      await assistant.demander(PocAssistantTextes.demandePermis, plan);

      final proposition = reponses().last;
      expect(proposition.texte, PocAssistantTextes.rappelsProposition);
      expect(proposition.pieces.single, isA<PocAssistantPieceRappels>());
      // Ni la mascotte « j'ai trouvé », ni sources : ce n'est pas une réponse.
      expect(proposition.humeur, isNull);
      expect(proposition.sources, isEmpty);
      expect(assistant.rappelsRepondus, isNull);
      expect(assistant.rappelsAccueil, isFalse);
      expect(assistant.choix, isEmpty);

      await assistant.demander(PocAssistantTextes.demandeBenevolat, plan);

      expect(reponses().where(proposeLesRappels), hasLength(1));
    });

    test('pas après une simple phrase, ni quand le jeune a déjà activé les rappels dans les réglages', () async {
      final plan = await contexte();
      await assistant.demander('merci', plan);
      expect(reponses().where(proposeLesRappels), isEmpty);

      assistant.reglerRappelsAccueil(true);
      await assistant.demander(PocAssistantTextes.demandePermis, plan);

      expect(reponses().where(proposeLesRappels), isEmpty);
      expect(assistant.titreChoix, PocAssistantTextes.pourAllerPlusLoin);
    });

    test('« Oui, active les rappels » : c’est noté, deux fois par semaine au plus, sans notification', () async {
      final plan = await contexte();
      assistant.ouvrir(plan);
      await assistant.demander(PocAssistantTextes.demandePermis, plan);

      await assistant.repondreAuxRappels(oui: true);

      expect(assistant.fil.whereType<PocAssistantMessageJeune>().last.texte, PocAssistantTextes.rappelsOui);
      expect(assistant.rappelsRepondus, isTrue);
      expect(assistant.rappelsAccueil, isTrue);
      // La notification reste un choix à part : Lumo la propose, il ne l'active pas.
      expect(assistant.rappelsNotification, isFalse);
      final note = reponses().last;
      expect(note.titre, PocAssistantTextes.rappelsNoteTitre);
      expect(note.texte, '${PocAssistantTextes.rappelsNoteTexte}\n\n${PocAssistantTextes.rappelsFrequenceTexte(2)}');
      expect(note.humeur, LumoHumeur.trouve);
      expect(gestes(), [PocAssistantGeste.rappelsNotification, PocAssistantGeste.rappelsFrequence]);
      expect(assistant.indiceChoix, PocAssistantTextes.rappelsArreter);

      // Répondre deux fois ne change rien.
      await assistant.repondreAuxRappels(oui: false);
      expect(assistant.rappelsRepondus, isTrue);

      await assistant.choisir(choix(PocAssistantGeste.rappelsNotification), plan);

      expect(assistant.rappelsNotification, isTrue);
      expect(reponses().last.texte, PocAssistantTextes.rappelsNotificationActivee);
      expect(gestes(), [PocAssistantGeste.rappelsFrequence]);
    });

    test('« Pas maintenant » : Lumo n’insiste pas, et ne les propose plus', () async {
      final plan = await contexte();
      assistant.ouvrir(plan);
      await assistant.demander(PocAssistantTextes.demandePermis, plan);

      await assistant.repondreAuxRappels(oui: false);

      expect(assistant.fil.whereType<PocAssistantMessageJeune>().last.texte, PocAssistantTextes.pasMaintenant);
      expect(reponses().last.texte, PocAssistantTextes.rappelsRefuses);
      expect(assistant.rappelsRepondus, isFalse);
      expect(assistant.rappelsAccueil, isFalse);
      expect(assistant.choix, isEmpty);

      await assistant.demander(PocAssistantTextes.demandeBenevolat, plan);
      expect(reponses().where(proposeLesRappels), hasLength(1));
    });

    test('la fréquence se règle à un ou deux jours par semaine, jamais plus', () {
      expect(assistant.rappelsParSemaine, 2);

      assistant.reglerRappelsParSemaine(1);
      expect(assistant.rappelsParSemaine, 1);

      assistant.reglerRappelsParSemaine(5);
      expect(assistant.rappelsParSemaine, pocAssistantRappelsParSemaineAuPlus);

      assistant.reglerRappelsParSemaine(0);
      expect(assistant.rappelsParSemaine, 1);
    });
  });

  group('les rappels de Lumo (maquettes R1, R2 et B1)', () {
    test('sans rappels activés, le lendemain n’amène rien, et la démo dit pourquoi', () async {
      final plan = await contexte();
      assistant.ouvrir(plan);
      await assistant.demander(PocAssistantTextes.demandePermis, plan);

      expect(assistant.passerAuLendemain(plan), isFalse);

      expect(assistant.dernierLendemain, PocAssistantLendemain.rappelsCoupes);
      expect(assistant.jour, 1);
      expect(assistant.motAccueil, isNull);
      expect(assistant.pastilleAccueil, isFalse);
      expect(assistant.notification, isNull);
    });

    test('le lendemain : la candidature sans réponse, sur l’accueil, sans notification', () async {
      final plan = await avecLesRappels();

      expect(assistant.passerAuLendemain(plan), isTrue);

      expect(assistant.dernierLendemain, PocAssistantLendemain.rappel);
      expect(assistant.jour, 1);
      expect(assistant.motAccueil, PocAssistantTextes.tuileCandidature(candidature.entreprise, candidature.jours));
      expect(assistant.pastilleAccueil, isTrue);
      expect(assistant.notification, isNull);
      // La conversation de la veille est effacée ; le rappel s'écrira quand le jeune ouvrira Lumo.
      expect(assistant.fil, isEmpty);
    });

    test('avec « Me prévenir aussi par notification » : la notification annonce la même chose', () async {
      final plan = await avecLesRappels();
      await assistant.choisir(choix(PocAssistantGeste.rappelsNotification), plan);

      assistant.passerAuLendemain(plan);

      expect(assistant.notification!.titre, PocAssistantTextes.notificationCandidatureTitre(candidature.entreprise));
      expect(assistant.notification!.corps, PocAssistantTextes.notificationCandidatureCorps(candidature.jours));
    });

    test('à l’ouverture, le rappel s’écrit dans un fil neuf, signé « Rappel », et la tuile s’en va', () async {
      final plan = await avecLesRappels();
      assistant.passerAuLendemain(plan);

      assistant.ouvrir(plan);

      expect(jours(), [1]);
      final rappel = reponses().single;
      expect(rappel.rappel, isTrue);
      expect(
        rappel.texte,
        PocAssistantTextes.rappelCandidature('Paul', candidature.entreprise, candidature.jours),
      );
      expect(rappel.pieces, isEmpty);
      expect(rappel.sources, isEmpty);
      expect(gestes(), [
        PocAssistantGeste.preparerRelance,
        PocAssistantGeste.relancePlusTard,
        PocAssistantGeste.pourquoiRappel,
      ]);
      expect(assistant.indiceChoix, PocAssistantTextes.indiceAutreQuestion);
      expect(assistant.motAccueil, isNull);
      expect(assistant.pastilleAccueil, isFalse);
      expect(assistant.notification, isNull);
      expect(assistant.conversationCommencee, isTrue);

      // Rouvrir ne répète pas le rappel.
      assistant.ouvrir(plan);
      expect(reponses(), hasLength(1));
    });

    test('« Pourquoi ce rappel ? » : Lumo dit ce qu’il sait, et ce qu’il ne sait pas', () async {
      final plan = await avecLesRappels();
      assistant.passerAuLendemain(plan);
      assistant.ouvrir(plan);

      await assistant.choisir(choix(PocAssistantGeste.pourquoiRappel), plan);

      expect(
        reponses().last.texte,
        PocAssistantTextes.reponsePourquoiRappel(candidature.entreprise, candidature.jours),
      );
      expect(gestes(), [PocAssistantGeste.preparerRelance, PocAssistantGeste.relancePlusTard]);
    });

    test('« Oui, prépare un message » : la relance à copier, puis les nouvelles offres (maquette B1)', () async {
      final plan = await avecLesRappels(commune: 'Lille');
      assistant.passerAuLendemain(plan);
      assistant.ouvrir(plan);

      await assistant.choisir(choix(PocAssistantGeste.preparerRelance), plan);

      expect(assistant.fil.whereType<PocAssistantMessageJeune>().single.texte, PocAssistantTextes.relanceOui);
      final relance = reponses()[1];
      expect(relance.texte, PocAssistantTextes.relanceIntro);
      expect(relance.rappel, isFalse);
      // Sans l'essai « Albert », le message est écrit à l'avance : personne ne l'a « rédigé ».
      expect(relance.parAlbert, isFalse);
      final message = relance.pieces.single as PocAssistantPieceRelance;
      expect(
        message.message,
        PocAssistantTextes.relanceMessage(candidature.poste, candidature.entreprise, candidature.jours),
      );
      expect(message.message, endsWith(PocAssistantTextes.relanceSignature));
      expect(message.message, isNot(contains('Paul')));
      expect(message.conseils, PocAssistantTextes.relanceConseil);
      expect(assistant.candidatureARelancer, isNull);

      final offres = reponses()[2];
      expect(offres.rappel, isTrue);
      expect(offres.texte, PocAssistantTextes.rappelOffres);
      final recherche = (offres.pieces.single as PocAssistantPieceRecherche).recherche;
      expect(recherche.type, PocAssistantTypeRecherche.offresAlternance);
      expect(recherche.motsCles, PocAssistantTextes.rappelOffresMots);
      expect(recherche.commune, 'Lille');
      expect(recherche.rayonKm, PocAssistantTextes.rappelOffresRayonKm);
      expect(recherche.publieeDepuisJours, PocAssistantTextes.rappelOffresPublieesDepuisJours);
      expect(gestes(), [PocAssistantGeste.offresPasInteresse]);
      expect(assistant.indiceChoix, PocAssistantTextes.rappelAutreQuestion);
      expect(assistant.choixEnPlus.map((choix) => choix.libelle), [
        PocAssistantTextes.questionPermis,
        PocAssistantTextes.demandeMetier,
        PocAssistantTextes.demandeBenevolat,
        PocAssistantTextes.demandeFinDeMois,
      ]);
      expect(assistant.aideHumaine, isTrue);
    });

    test('« Ça ne m’intéresse pas » : Lumo ne propose plus ces offres', () async {
      final plan = await avecLesRappels();
      assistant.passerAuLendemain(plan);
      assistant.ouvrir(plan);
      await assistant.choisir(choix(PocAssistantGeste.preparerRelance), plan);

      await assistant.choisir(choix(PocAssistantGeste.offresPasInteresse), plan);

      expect(reponses().last.texte, PocAssistantTextes.reponseOffresPasInteresse);
      expect(assistant.aideHumaine, isTrue);
      expect(gestes().toSet(), {PocAssistantGeste.demander});

      // Le lendemain, « Pour toi » n'en reparle pas non plus.
      assistant.passerAuLendemain(plan);
      assistant.ouvrir(plan);
      final pourToi = assistant.fil.whereType<PocAssistantPourToi>().firstOrNull;
      expect(
        pourToi?.suggestions.map((suggestion) => suggestion.type),
        isNot(contains(PocAssistantTypeSuggestion.offres)),
      );
    });

    test('« Plus tard » : Lumo reparle de la candidature quelques jours après, pas le lendemain', () async {
      final plan = await avecLesRappels();
      assistant.passerAuLendemain(plan);
      assistant.ouvrir(plan);

      await assistant.choisir(choix(PocAssistantGeste.relancePlusTard), plan);

      expect(reponses()[1].texte, PocAssistantTextes.relancePlusTardReponse);
      // Le second rappel du jour suit : les nouvelles offres.
      expect(reponses()[2].texte, PocAssistantTextes.rappelOffres);
      expect(assistant.candidatureARelancer, isNotNull);

      // Le lendemain, un autre rappel : un objectif du plan pas commencé.
      expect(assistant.passerAuLendemain(plan), isTrue);
      expect(assistant.motAccueil, PocAssistantTextes.ligneFil('ton permis'));
      assistant.ouvrir(plan);

      // Deux jours avec un rappel cette semaine : Lumo se tait jusqu'à la suivante.
      laisserPasser(plan, jusquAuJour: 7, raison: PocAssistantLendemain.limiteAtteinte);

      expect(assistant.passerAuLendemain(plan), isTrue);
      expect(assistant.jour, 8);
      expect(
        assistant.motAccueil,
        PocAssistantTextes.tuileCandidature(candidature.entreprise, candidature.jours + 7),
      );
    });

    test('au plus deux jours de rappel par semaine : la candidature, les offres, puis plus rien', () async {
      final plan = await avecLesRappels();

      expect(assistant.passerAuLendemain(plan), isTrue);
      assistant.ouvrir(plan);
      expect(assistant.passerAuLendemain(plan), isTrue);
      expect(assistant.motAccueil, PocAssistantTextes.tuileOffres);
      assistant.ouvrir(plan);
      expect(reponses().single.texte, PocAssistantTextes.rappelOffres);
      expect(reponses().single.rappel, isTrue);

      expect(assistant.passerAuLendemain(plan), isFalse);
      expect(assistant.dernierLendemain, PocAssistantLendemain.limiteAtteinte);
      expect(assistant.motAccueil, isNull);
    });

    test('un seul jour par semaine si le jeune le choisit', () async {
      final plan = await avecLesRappels();
      assistant.reglerRappelsParSemaine(1);

      expect(assistant.passerAuLendemain(plan), isTrue);
      assistant.ouvrir(plan);

      expect(assistant.passerAuLendemain(plan), isFalse);
      expect(assistant.dernierLendemain, PocAssistantLendemain.limiteAtteinte);
    });

    test('après le scénario : l’action commencée, puis un objectif pas commencé, puis un événement', () async {
      await avecLesRappels();
      assistant.lienOuvert('demo-tache-178');
      await cocher('demo-tache-178');
      final plan = await contexte();
      assistant.actionDeclaree('demo-tache-178', plan);

      // Jour 1 : la candidature ; le jeune fait préparer la relance, les offres suivent le même jour.
      assistant.passerAuLendemain(plan);
      assistant.ouvrir(plan);
      await assistant.choisir(choix(PocAssistantGeste.preparerRelance), plan);

      // Jour 2 : la suite de l'action faite la veille.
      expect(assistant.passerAuLendemain(plan), isTrue);
      expect(assistant.motAccueil, PocAssistantTextes.ligneReprise('ton permis'));
      assistant.ouvrir(plan);
      expect(jours(), [2]);
      expect(reponses().single.rappel, isTrue);
      expect(
        reponses().single.texte,
        PocAssistantTextes.repriseApresAction('Paul', 'les aides au permis', 'trouver une auto-école près de chez toi'),
      );
      expect(services(reponses().single), ['demo-tache-179']);
      expect(assistant.choix.map((choix) => (choix.geste, choix.cible)), [
        (PocAssistantGeste.dejaFait, 'demo-tache-179'),
        (PocAssistantGeste.plusTard, null),
      ]);

      laisserPasser(plan, jusquAuJour: 7, raison: PocAssistantLendemain.limiteAtteinte);

      // Jour 8 : un objectif pas commencé, avec une démarche concrète d'abord (la complémentaire santé).
      expect(assistant.passerAuLendemain(plan), isTrue);
      expect(assistant.motAccueil, PocAssistantTextes.ligneFil('ta santé'));
      assistant.ouvrir(plan);
      expect(
        reponses().single.texte,
        PocAssistantTextes.fil(
          'Paul',
          PocAssistantTextes.filAvance('ton permis', 1, 6),
          'Prendre soin de ma santé',
        ),
      );
      expect(services(reponses().single), ['demo-tache-221']);
      expect(gestes(), [PocAssistantGeste.pasMaintenant, PocAssistantGeste.plusDActualite]);

      // « Ce n'est plus d'actualité » : Lumo ne reparle plus de cet objectif.
      await assistant.choisir(choix(PocAssistantGeste.plusDActualite), plan);
      expect(reponses().last.texte, PocAssistantTextes.reponsePlusDActualite);

      // Jour 9 : un événement qui sert un objectif du plan.
      expect(assistant.passerAuLendemain(plan), isTrue);
      expect(assistant.motAccueil, PocAssistantTextes.ligneEvenement('ton permis'));
      assistant.ouvrir(plan);
      final evenement = (reponses().single.pieces.single as PocAssistantPieceEvenement).evenement;
      expect(evenement.id, 'poc-ev-32');
      expect(evenement.aDistance, isTrue);
      expect(assistant.choix.map((choix) => (choix.geste, choix.cible)), [
        (PocAssistantGeste.evenementOui, 'poc-ev-32'),
        (PocAssistantGeste.evenementNon, null),
      ]);

      // Ensuite, la limite de la semaine ; puis Lumo n'a plus rien à rappeler.
      laisserPasser(plan, jusquAuJour: 14, raison: PocAssistantLendemain.limiteAtteinte);
      laisserPasser(plan, jusquAuJour: 17, raison: PocAssistantLendemain.rien);
    });

    test('« Oui, demain » : le rappel demandé passe même sans les rappels activés, et Lumo dit où le lire', () async {
      final plan = await contexte();
      assistant.lienOuvert('demo-tache-178');
      await assistant.pasEncore('demo-tache-178');

      await assistant.choisir(assistant.choix.first, plan);

      expect(reponses().last.texte, PocAssistantTextes.reponseRappelDemain + PocAssistantTextes.rappelsCoupes);

      expect(assistant.passerAuLendemain(plan), isTrue);
      // Rien sur l'accueil ni en notification : le jeune ne les a pas activés.
      expect(assistant.motAccueil, isNull);
      expect(assistant.notification, isNull);
      assistant.ouvrir(plan);
      expect(reponses().single.rappel, isTrue);
      expect(reponses().single.texte, PocAssistantTextes.repriseRappel('Paul'));
      expect(services(reponses().single), ['demo-tache-178']);
    });

    test('« Oui, demain », rappels activés : la tuile de l’accueil et la notification l’annoncent', () async {
      final plan = await contexte();
      assistant
        ..reglerRappelsAccueil(true)
        ..reglerRappelsNotification(true)
        ..lienOuvert('demo-tache-178');
      await assistant.pasEncore('demo-tache-178');

      await assistant.choisir(assistant.choix.first, plan);

      expect(reponses().last.texte, PocAssistantTextes.reponseRappelDemain);

      expect(assistant.passerAuLendemain(plan), isTrue);
      expect(assistant.motAccueil, PocAssistantTextes.ligneReprise('ton permis'));
      expect(assistant.notification!.titre, PocAssistantTextes.notificationRepriseTitre('ton permis'));
      expect(assistant.notification!.corps, PocAssistantTextes.notificationRepriseCorpsGenerique);
    });

    test('couper un rappel retire ce qu’il affichait', () async {
      final plan = await avecLesRappels();
      assistant.reglerRappelsNotification(true);
      assistant.passerAuLendemain(plan);
      expect(assistant.motAccueil, isNotNull);

      assistant.reglerRappelsAccueil(false);
      expect(assistant.motAccueil, isNull);
      expect(assistant.pastilleAccueil, isFalse);
      expect(assistant.notification, isNotNull);

      assistant.reglerRappelsNotification(false);
      expect(assistant.notification, isNull);
    });
  });

  group('« Pour toi » (maquette A1) et la conversation effacée chaque jour', () {
    test('le lendemain, sans rappel : la conversation est vide, puis « Pour toi » et « Pose ta question »', () async {
      final plan = await contexte(commune: 'Lille');
      assistant.ouvrir(plan);
      await assistant.demander(PocAssistantTextes.demandePermis, plan);

      expect(assistant.passerAuLendemain(plan), isFalse);
      expect(assistant.fil, isEmpty);
      assistant.ouvrir(plan);

      final pourToi = assistant.fil.single as PocAssistantPourToi;
      expect(pourToi.suggestions.map((suggestion) => suggestion.type), [
        PocAssistantTypeSuggestion.offres,
        PocAssistantTypeSuggestion.relance,
        PocAssistantTypeSuggestion.evenement,
      ]);
      final offres = pourToi.suggestions[0];
      expect(offres.recherche!.commune, 'Lille');
      expect(offres.recherche!.publieeDepuisJours, PocAssistantTextes.rappelOffresPublieesDepuisJours);
      final relance = pourToi.suggestions[1];
      expect(relance.titre, PocAssistantTextes.pourToiRelanceTitre(candidature.entreprise));
      expect(relance.texte, PocAssistantTextes.pourToiRelanceTexte(candidature.poste, candidature.jours));
      expect(pourToi.suggestions[2].cible, 'poc-ev-32');
      // Pas de séparateur « Aujourd'hui » au-dessus de « Pour toi », et pas de conversation à recommencer.
      expect(jours(), isEmpty);
      expect(assistant.conversationCommencee, isFalse);
      expect(assistant.presentationChoix, PocAssistantPresentationChoix.poseTaQuestion);
      expect(libelles(), [
        PocAssistantTextes.questionAlternance,
        PocAssistantTextes.questionPermis,
        PocAssistantTextes.demandeMetier,
        PocAssistantTextes.demandeBenevolat,
      ]);

      // Le séparateur arrive avec le premier message du jour.
      await assistant.demander('merci', plan);
      expect(jours(), [1]);
      expect(reponses().single.texte, PocAssistantTextes.merci);
    });

    test('« Plus tard » retire la carte jusqu’au lendemain ; la dernière emporte le bloc', () async {
      final plan = await contexte();
      assistant.ouvrir(plan);
      await assistant.demander('merci', plan);
      assistant.effacer();
      assistant.ouvrir(plan);
      List<PocAssistantSuggestion> suggestions() {
        return assistant.fil.whereType<PocAssistantPourToi>().firstOrNull?.suggestions ?? const [];
      }

      final identifiant = assistant.fil.single.id;

      assistant.ecarterSuggestion(suggestions().first);

      expect(suggestions().map((suggestion) => suggestion.type), [
        PocAssistantTypeSuggestion.relance,
        PocAssistantTypeSuggestion.evenement,
      ]);
      // Le bloc garde son identifiant : à l'écran, il garde sa place.
      expect(assistant.fil.single.id, identifiant);

      assistant.ecarterSuggestion(suggestions().first);
      assistant.ecarterSuggestion(suggestions().first);
      expect(assistant.fil.whereType<PocAssistantPourToi>(), isEmpty);

      // Une nouvelle conversation le même jour ne les ramène pas ; le lendemain, si.
      assistant.effacer();
      assistant.ouvrir(plan);
      expect(assistant.fil.whereType<PocAssistantPourToi>(), isEmpty);
      expect(reponses().single.humeur, LumoHumeur.bonjour);

      assistant.passerAuLendemain(plan);
      assistant.ouvrir(plan);
      expect(suggestions(), hasLength(3));
    });

    test('« Pourquoi cette suggestion ? » : Lumo dit ce qu’il a regardé', () async {
      final plan = await contexte();
      assistant.ouvrir(plan);
      await assistant.demander('merci', plan);
      assistant.effacer();
      assistant.ouvrir(plan);
      final relance = (assistant.fil.single as PocAssistantPourToi).suggestions[1];

      assistant.expliquerSuggestion(relance);

      expect(
        reponses().single.texte,
        PocAssistantTextes.pourToiRelancePourquoi(candidature.entreprise, candidature.jours - 1),
      );
    });

    test('« Écrire la relance » : le message à copier, et la carte s’en va', () async {
      final plan = await contexte();
      assistant.ouvrir(plan);
      await assistant.demander('merci', plan);
      assistant.effacer();
      assistant.ouvrir(plan);
      final relance = (assistant.fil.single as PocAssistantPourToi).suggestions[1];

      await assistant.preparerRelance(plan, libelle: relance.action);

      expect(assistant.fil.whereType<PocAssistantMessageJeune>().single.texte, PocAssistantTextes.pourToiRelanceAction);
      expect(reponses().single.pieces.single, isA<PocAssistantPieceRelance>());
      expect(assistant.fil.whereType<PocAssistantPourToi>().single.suggestions.map((suggestion) => suggestion.type), [
        PocAssistantTypeSuggestion.offres,
        PocAssistantTypeSuggestion.evenement,
      ]);
      expect(assistant.candidatureARelancer, isNull);

      // Une relance déjà préparée ne se prépare pas deux fois.
      await assistant.preparerRelance(plan);
      expect(reponses(), hasLength(1));
    });
  });

  group('réglages', () {
    test(
      '« Nouvelle conversation » vide le fil sans toucher aux réglages, puis Lumo accueille avec « Pour toi »',
      () async {
        final plan = await contexte();
        assistant
          ..accepterIntro()
          ..reglerRappelsAccueil(true)
          ..reglerRappelsParSemaine(1)
          ..ouvrir(plan);
        await assistant.demander('permis', plan);
        assistant.donnerAvis(reponses().last.id, utile: true);

        assistant.effacer();

        expect(assistant.fil, isEmpty);
        expect(assistant.choix, isEmpty);
        expect(assistant.introVue, isTrue);
        expect(assistant.rappelsAccueil, isTrue);
        expect(assistant.rappelsParSemaine, 1);
        expect(assistant.conversationCommencee, isFalse);

        assistant.ouvrir(plan);
        expect(assistant.fil.single, isA<PocAssistantPourToi>());
        expect(reponses(), isEmpty);
      },
    );

    test('un avis se donne, se change et se retire', () async {
      final plan = await contexte();
      await assistant.demander('permis', plan);
      final id = reponse().id;

      assistant.donnerAvis(id, utile: true);
      expect(assistant.avis(id), isTrue);
      assistant.donnerAvis(id, utile: false);
      expect(assistant.avis(id), isFalse);
      assistant.donnerAvis(id, utile: false);
      expect(assistant.avis(id), isNull);
    });

    test('chaque entrée en démo repart de zéro : rappels coupés, bonjour de la première fois', () async {
      final plan = await avecLesRappels();
      assistant
        ..accepterIntro()
        ..reglerRappelsNotification(true)
        ..reglerRappelsParSemaine(1)
        ..simulerPanne(true)
        ..passerAuLendemain(plan);

      assistant.demarrerDemo();

      expect(assistant.introVue, isFalse);
      expect(assistant.rappelsAccueil, isFalse);
      expect(assistant.rappelsNotification, isFalse);
      expect(assistant.rappelsParSemaine, 2);
      expect(assistant.rappelsRepondus, isNull);
      expect(assistant.panneSimulee, isFalse);
      expect(assistant.jour, 0);
      expect(assistant.fil, isEmpty);
      expect(assistant.motAccueil, isNull);
      expect(assistant.notification, isNull);
      expect(assistant.candidatureARelancer, isNotNull);

      assistant.ouvrir(plan);
      expect(reponses().single.humeur, LumoHumeur.bonjour);
    });
  });

  group('notification lue par le lecteur d’écran', () {
    test('un titre qui finit par une question ne reçoit pas de point en plus', () {
      expect(
        PocAssistantTextes.notificationLue(
          PocAssistantTextes.notificationFilTitre('ta santé'),
          PocAssistantTextes.notificationFilCorps,
        ),
        'Notification de Lumo. Et ta santé\u{00A0}? Lumo a une première action à te proposer.',
      );
    });

    test('un titre sans ponctuation finit par un point', () {
      expect(
        PocAssistantTextes.notificationLue(
          PocAssistantTextes.notificationEvenementTitre('ton permis'),
          PocAssistantTextes.notificationEvenementCorps,
        ),
        'Notification de Lumo. Un événement pour ton permis. '
        'Un webinaire sur les aides, à suivre depuis chez toi.',
      );
    });
  });
}
