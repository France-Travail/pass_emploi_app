import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/mode_demo/plan_action/mode_demo_plan_action.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_donnees.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_modele.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';

void main() {
  // Le plan, les offres et les événements du jeune fictif sont lus dans assets/mode_demo/.
  TestWidgetsFlutterBinding.ensureInitialized();

  final assistant = PocAssistant.instance;
  final demo = ModeDemoPlanAction.instance;

  Future<PocAssistantContexte> contexte() async {
    return PocAssistantContexte(plan: ActionPlan.fromApiJson(await demo.planJson()), prenom: 'Paul');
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

  List<String> services(PocAssistantMessageIa reponse) {
    return [for (final piece in reponse.pieces.whereType<PocAssistantPieceService>()) piece.service.id];
  }

  List<String> libelles() => [for (final choix in assistant.choix) choix.libelle];

  List<int> jours() => [for (final jour in assistant.fil.whereType<PocAssistantJour>()) jour.jour];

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

  group('ouverture de la conversation', () {
    test('un seul bonjour, avec des idées tirées du plan', () async {
      final plan = await contexte();

      assistant.ouvrir(plan);
      assistant.ouvrir(plan);

      expect(jours(), [0]);
      expect(reponses().map((reponse) => reponse.texte), [PocAssistantTextes.bonjour('Paul')]);
      expect(assistant.titreChoix, PocAssistantTextes.ideesPlan);
      expect(libelles(), [
        PocAssistantTextes.demandePermis,
        PocAssistantTextes.demandeMetier,
        PocAssistantTextes.demandeBenevolat,
        PocAssistantTextes.demandeFinDeMois,
        PocAssistantTextes.demandeBilan,
      ]);
    });

    test('sans plan, l’assistant propose trois points de départ', () {
      assistant.ouvrir(const PocAssistantContexte(plan: null, prenom: 'Paul'));

      expect(libelles(), [
        PocAssistantTextes.vagueMetier,
        PocAssistantTextes.vagueFormer,
        PocAssistantTextes.vagueArgent,
      ]);
    });
  });

  group('réponses', () {
    test('le permis : deux actions du plan, pas encore faites', () async {
      final plan = await contexte();
      assistant.ouvrir(plan);

      await assistant.demander(PocAssistantTextes.demandePermis, plan);

      final jeune = assistant.fil.whereType<PocAssistantMessageJeune>().single;
      expect(jeune.texte, PocAssistantTextes.demandePermis);
      expect(jeune.nonEnvoye, isFalse);
      expect(reponses().last.texte, '${PocAssistantTextes.introPermis} ${PocAssistantTextes.actionsDuPlan(2)}');
      expect(services(reponses().last), ['demo-tache-178', 'demo-tache-181']);
      expect(assistant.choix, isEmpty);
      expect(assistant.recherche, isFalse);
    });

    test('une action déjà faite laisse la place à la suivante de l’objectif', () async {
      await cocher('demo-tache-178');
      final plan = await contexte();

      await assistant.demander('permis', plan);

      expect(services(reponses().last), ['demo-tache-181', 'demo-tache-179']);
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

      expect(reponses().last.texte, '${PocAssistantTextes.introSante} ${PocAssistantTextes.actionsAAjouter(2)}');
      expect(services(reponses().last), ['demo-tache-221', 'demo-tache-218']);
      expect(plan.action('demo-tache-221'), isNull);
    });

    test('le SMA n’est pas ouvert à Lille : l’assistant le dit et propose le SMV', () async {
      final plan = await contexte();

      await assistant.demander('Je veux faire le SMA', plan);

      expect(reponses().last.texte, PocAssistantTextes.nonEligible);
      expect(services(reponses().last), [pocAssistantSmvId]);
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

      await assistant.demander('un job', plan);

      expect(reponses(), hasLength(3));
      expect(reponses()[2].pieces.single, isA<PocAssistantPieceOffres>());
    });

    test('l’objectif accepté est marqué « Nouveau » et la ligne de l’accueil le confirme', () async {
      final plan = await contexte();
      await assistant.demander('Je cherche un boulot', plan);
      final objectif = (reponses().last.pieces.single as PocAssistantPieceObjectif).objectif;
      expect(assistant.objectifRepondu(objectif.id), isNull);

      assistant.objectifAjoute(objectif);

      expect(assistant.objectifRepondu(objectif.id), isTrue);
      expect(assistant.estNouveau(objectif.id), isTrue);
      expect(assistant.motAccueil, PocAssistantTextes.ligneAjoute);
      expect(assistant.pastilleAccueil, isFalse);
      expect(assistant.fil.whereType<PocAssistantLigneSysteme>().single.texte, PocAssistantTextes.objectifAjoute);
      expect(reponses().last.texte, PocAssistantTextes.reponseObjectifAjoute);
    });

    test('le point sur le plan, puis « Que faire ensuite ? »', () async {
      final plan = await contexte();

      await assistant.demander(PocAssistantTextes.demandeBilan, plan);

      expect(reponses().last.texte, PocAssistantTextes.bilan(4, 25));
      expect(reponses().last.pieces.whereType<PocAssistantPieceProgression>().map((p) => '${p.faites}/${p.total}'), [
        '2/8',
        '1/3',
        '0/6',
        '1/5',
        '0/3',
      ]);
      expect(libelles(), [PocAssistantTextes.queFaireEnsuite]);

      await assistant.choisir(assistant.choix.single, plan);

      // L'objectif le plus avancé d'abord : « Découvrir des métiers ».
      final suite = reponses().last;
      expect(suite.texte, PocAssistantTextes.laSuiteGenerique);
      expect((suite.pieces.first as PocAssistantPieceProgression).theme, 'DECOUVRIR_METIERS');
      expect(services(suite), hasLength(1));
    });

    test('hors sujet : l’assistant recadre et repropose ses sujets', () async {
      final plan = await contexte();

      await assistant.demander('Raconte-moi une blague', plan);

      expect(reponses().last.texte, PocAssistantTextes.horsSujet);
      expect(libelles(), hasLength(3));
    });

    test('rien trouvé : l’assistant n’invente pas et renvoie vers le conseiller', () async {
      final plan = await contexte();

      await assistant.demander('zzz', plan);

      expect(reponses().last.texte, PocAssistantTextes.rien);
      expect(reponses().last.pieces, isEmpty);
      expect(assistant.choix.map((choix) => choix.geste), [
        PocAssistantGeste.ecrireConseiller,
        PocAssistantGeste.autreQuestion,
      ]);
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
      expect(services(reponses().single), ['demo-tache-178', 'demo-tache-181']);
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

    test('oui, sur la dernière action de l’objectif : l’assistant fête l’objectif terminé', () async {
      for (final id in ['demo-tache-218', 'demo-tache-219', 'demo-tache-221']) {
        await cocher(id);
      }
      final plan = await contexte();

      assistant.actionDeclaree('demo-tache-221', plan);

      expect(reponses().single.texte, PocAssistantTextes.bravoObjectifTermine('Paul', 'Prendre soin de ma santé'));
      expect(services(reponses().single), isEmpty);
      expect(libelles(), [PocAssistantTextes.autreChose]);
    });

    test('pas encore : l’assistant propose un rappel', () async {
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
      expect(assistant.choix.map((choix) => choix.geste).toSet(), {PocAssistantGeste.raison});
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

  group('rappels du lendemain', () {
    Future<PocAssistantContexte> apresUneActionFaite() async {
      assistant.ouvrir(await contexte());
      assistant.lienOuvert('demo-tache-178');
      await cocher('demo-tache-178');
      final plan = await contexte();
      assistant.actionDeclaree('demo-tache-178', plan);
      return plan;
    }

    test('le lendemain d’une action faite : la ligne de l’accueil et la notification annoncent la suite', () async {
      final plan = await apresUneActionFaite();

      final rappel = assistant.passerAuLendemain(plan);

      expect(rappel, isTrue);
      expect(assistant.jour, 1);
      expect(assistant.motAccueil, PocAssistantTextes.ligneReprise('ton permis'));
      expect(assistant.pastilleAccueil, isTrue);
      expect(assistant.notification!.titre, PocAssistantTextes.notificationRepriseTitre('ton permis'));
      expect(assistant.notification!.corps, PocAssistantTextes.notificationRepriseCorps('les aides au permis'));
      // Rien dans le fil tant que le jeune n'a pas rouvert la conversation.
      expect(jours(), [0]);
    });

    test('à l’ouverture, la reprise s’inscrit sous un nouveau jour et les annonces s’effacent', () async {
      final plan = await apresUneActionFaite();
      assistant.passerAuLendemain(plan);

      assistant.ouvrir(plan);

      expect(jours(), [0, 1]);
      expect(
        reponses().last.texte,
        PocAssistantTextes.repriseApresAction('Paul', 'les aides au permis', 'trouver une auto-école près de chez toi'),
      );
      expect(services(reponses().last), ['demo-tache-179']);
      expect(assistant.choix.map((choix) => (choix.geste, choix.cible)), [
        (PocAssistantGeste.dejaFait, 'demo-tache-179'),
        (PocAssistantGeste.plusTard, null),
      ]);
      expect(assistant.motAccueil, isNull);
      expect(assistant.pastilleAccueil, isFalse);
      expect(assistant.notification, isNull);

      // Rouvrir ne répète pas la relance.
      assistant.ouvrir(plan);
      expect(jours(), [0, 1]);
      expect(reponses(), hasLength(3));
    });

    test('un rappel par jour : la reprise, puis un objectif pas commencé, puis un événement, puis plus rien', () async {
      final plan = await apresUneActionFaite();

      assistant.passerAuLendemain(plan);
      assistant.ouvrir(plan);

      expect(assistant.passerAuLendemain(plan), isTrue);
      expect(assistant.motAccueil, PocAssistantTextes.ligneFil('ta santé'));
      expect(assistant.notification!.titre, PocAssistantTextes.notificationFilTitre('ta santé'));
      assistant.ouvrir(plan);
      expect(
        reponses().last.texte,
        PocAssistantTextes.fil(
          'Paul',
          PocAssistantTextes.filAvance('ton permis', 1, 6),
          'Prendre soin de ma santé',
        ),
      );
      // Une démarche concrète d'abord : la complémentaire santé, plutôt qu'un conseil.
      expect(services(reponses().last), ['demo-tache-221']);
      expect(assistant.choix.map((choix) => choix.geste), [
        PocAssistantGeste.pasMaintenant,
        PocAssistantGeste.plusDActualite,
      ]);

      expect(assistant.passerAuLendemain(plan), isTrue);
      expect(assistant.motAccueil, PocAssistantTextes.ligneEvenement('ton permis'));
      assistant.ouvrir(plan);
      final evenement = (reponses().last.pieces.single as PocAssistantPieceEvenement).evenement;
      expect(evenement.id, 'poc-ev-32');
      expect(evenement.aDistance, isTrue);
      expect(assistant.choix.map((choix) => (choix.geste, choix.cible)), [
        (PocAssistantGeste.evenementOui, 'poc-ev-32'),
        (PocAssistantGeste.evenementNon, null),
      ]);

      expect(assistant.passerAuLendemain(plan), isFalse);
      expect(assistant.motAccueil, isNull);
      expect(assistant.notification, isNull);
      expect(jours(), [0, 1, 2, 3]);
    });

    test('« Oui, demain » : l’assistant rappelle l’action pas encore faite', () async {
      final plan = await contexte();
      assistant.lienOuvert('demo-tache-178');
      await assistant.pasEncore('demo-tache-178');

      await assistant.choisir(assistant.choix.first, plan);

      expect(reponses().last.texte, PocAssistantTextes.reponseRappelDemain);

      expect(assistant.passerAuLendemain(plan), isTrue);
      expect(assistant.notification!.corps, PocAssistantTextes.notificationRepriseCorpsGenerique);
      assistant.ouvrir(plan);
      expect(reponses().last.texte, PocAssistantTextes.repriseRappel('Paul'));
      expect(services(reponses().last), ['demo-tache-178']);
    });

    test('rappels coupés dans les réglages : ni mot sur l’accueil, ni notification, mais la relance attend', () async {
      final plan = await apresUneActionFaite();
      assistant
        ..reglerRappelsAccueil(false)
        ..reglerRappelsNotification(false);

      expect(assistant.passerAuLendemain(plan), isTrue);

      expect(assistant.motAccueil, isNull);
      expect(assistant.pastilleAccueil, isFalse);
      expect(assistant.notification, isNull);

      assistant.ouvrir(plan);
      expect(jours(), [0, 1]);
      expect(services(reponses().last), ['demo-tache-179']);
    });

    test('couper un rappel retire ce qu’il affichait', () async {
      final plan = await apresUneActionFaite();
      assistant.passerAuLendemain(plan);

      assistant.reglerRappelsAccueil(false);
      expect(assistant.motAccueil, isNull);
      expect(assistant.pastilleAccueil, isFalse);
      expect(assistant.notification, isNotNull);

      assistant.reglerRappelsNotification(false);
      expect(assistant.notification, isNull);
    });

    test('« Ce n’est plus d’actualité » : l’assistant ne reparle plus de cet objectif', () async {
      final plan = await apresUneActionFaite();
      assistant.passerAuLendemain(plan);
      assistant.ouvrir(plan);
      assistant.passerAuLendemain(plan);
      assistant.ouvrir(plan);

      await assistant.choisir(assistant.choix.last, plan);

      expect(reponses().last.texte, PocAssistantTextes.reponsePlusDActualite);
      assistant.passerAuLendemain(plan);
      expect(assistant.motAccueil, isNot(PocAssistantTextes.ligneFil('ta santé')));
    });

    test('après un jour sans rappel, le prochain message ouvre quand même un nouveau jour', () async {
      final plan = await contexte();
      assistant.ouvrir(plan);
      // Sans action commencée : deux objectifs pas commencés, puis l'événement, puis plus rien.
      for (var jour = 1; jour <= 3; jour++) {
        expect(assistant.passerAuLendemain(plan), isTrue);
        assistant.ouvrir(plan);
      }
      expect(assistant.passerAuLendemain(plan), isFalse);

      await assistant.demander('merci', plan);

      expect(jours(), [0, 1, 2, 3, 4]);
      expect(reponses().last.texte, PocAssistantTextes.merci);
    });
  });

  group('réglages', () {
    test('effacer vide le fil sans toucher aux réglages', () async {
      final plan = await contexte();
      assistant
        ..accepterIntro()
        ..reglerRappelsAccueil(false)
        ..ouvrir(plan);
      await assistant.demander('permis', plan);
      assistant.donnerAvis(reponses().last.id, utile: true);

      assistant.effacer();

      expect(assistant.fil, isEmpty);
      expect(assistant.choix, isEmpty);
      expect(assistant.introVue, isTrue);
      expect(assistant.rappelsAccueil, isFalse);

      assistant.ouvrir(plan);
      expect(reponses().single.texte, PocAssistantTextes.bonjour('Paul'));
    });

    test('un avis se donne, se change et se retire', () async {
      final plan = await contexte();
      await assistant.demander('permis', plan);
      final id = reponses().last.id;

      assistant.donnerAvis(id, utile: true);
      expect(assistant.avis(id), isTrue);
      assistant.donnerAvis(id, utile: false);
      expect(assistant.avis(id), isFalse);
      assistant.donnerAvis(id, utile: false);
      expect(assistant.avis(id), isNull);
    });

    test('chaque entrée en démo repart de zéro', () async {
      final plan = await contexte();
      assistant
        ..accepterIntro()
        ..reglerRappelsNotification(false)
        ..simulerPanne(true)
        ..ouvrir(plan)
        ..passerAuLendemain(plan);

      assistant.demarrerDemo();

      expect(assistant.introVue, isFalse);
      expect(assistant.rappelsAccueil, isTrue);
      expect(assistant.rappelsNotification, isTrue);
      expect(assistant.panneSimulee, isFalse);
      expect(assistant.jour, 0);
      expect(assistant.fil, isEmpty);
      expect(assistant.motAccueil, isNull);
      expect(assistant.notification, isNull);
    });
  });

  group('notification lue par le lecteur d’écran', () {
    test('un titre qui finit par une question ne reçoit pas de point en plus', () {
      expect(
        PocAssistantTextes.notificationLue(
          PocAssistantTextes.notificationFilTitre('ta santé'),
          PocAssistantTextes.notificationFilCorps,
        ),
        'Notification de ton assistant. Et ta santé\u{00A0}? Ton assistant a une première action à te proposer.',
      );
    });

    test('un titre sans ponctuation finit par un point', () {
      expect(
        PocAssistantTextes.notificationLue(
          PocAssistantTextes.notificationEvenementTitre('ton permis'),
          PocAssistantTextes.notificationEvenementCorps,
        ),
        'Notification de ton assistant. Un événement pour ton permis. '
        'Un webinaire sur les aides, à suivre depuis chez toi.',
      );
    });
  });
}
