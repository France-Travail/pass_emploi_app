import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/models/offre_emploi.dart';
import 'package:pass_emploi_app/poc_offres_emploi/infos_offre.dart';
import 'package:pass_emploi_app/poc_offres_emploi/libelles_france_travail.dart';
import 'package:pass_emploi_app/presentation/offre_emploi/offre_emploi_item_view_model.dart';

void main() {
  group('libelleTypeContrat', () {
    test('garde le libellé de l’offre quand France Travail le donne', () {
      expect(libelleTypeContrat(code: 'CDD', libelleDeLOffre: 'CDD - 6 Mois'), 'CDD - 6 Mois');
    });

    test('prend le libellé du référentiel France Travail pour les codes peu parlants', () {
      expect(libelleTypeContrat(code: 'LIB'), 'Profession libérale');
      expect(libelleTypeContrat(code: 'SAI'), 'Contrat travail saisonnier');
      expect(libelleTypeContrat(code: 'DIN'), 'CDI Intérimaire');
      expect(libelleTypeContrat(code: 'DDT'), 'CDD Tremplin');
    });

    test('garde « CDI », « CDD » et « Intérim », comme les offres de France Travail', () {
      expect(libelleTypeContrat(code: 'CDI'), 'CDI');
      expect(libelleTypeContrat(code: 'CDD'), 'CDD');
      expect(libelleTypeContrat(code: 'MIS'), 'Intérim');
    });

    test('laisse un code inconnu tel quel', () {
      expect(libelleTypeContrat(code: 'XYZ'), 'XYZ');
    });
  });

  group('libellePublication', () {
    final maintenant = DateTime(2026, 11, 30, 10);

    test('aujourd’hui, hier, il y a N jours (jours du calendrier)', () {
      expect(libellePublication(DateTime(2026, 11, 30, 1), maintenant: maintenant), 'Publiée aujourd’hui');
      expect(libellePublication(DateTime(2026, 11, 29, 23), maintenant: maintenant), 'Publiée hier');
      expect(libellePublication(DateTime(2026, 11, 27, 12), maintenant: maintenant), 'Publiée il y a 3 jours');
    });
  });

  group('carte d’une offre', () {
    OffreEmploi offre({String type = 'CDD', String? libelle, DateTime? publication, bool? debutant}) => OffreEmploi(
          id: '1',
          title: 'Employé de rayon (H/F)',
          companyName: 'Entreprise',
          contractType: type,
          isAlternance: false,
          location: '69 - LYON 01',
          duration: 'Temps plein',
          origin: null,
          contractTypeLabel: libelle,
          publicationDate: publication,
          debutantAccepte: debutant,
        );

    test('montre le libellé du contrat plutôt que le code', () {
      expect(OffreEmploiItemViewModel.create(offre(type: 'LIB')).contractType, 'Profession libérale');
      expect(OffreEmploiItemViewModel.create(offre(libelle: 'CDD - 6 Mois')).contractType, 'CDD - 6 Mois');
    });

    test('montre la date de publication et « Débutant accepté » quand l’API les donne', () {
      final viewModel = OffreEmploiItemViewModel.create(offre(publication: DateTime.now(), debutant: true));

      expect(viewModel.publicationLabel, 'Publiée aujourd’hui');
      expect(viewModel.tags, ['Débutant accepté']);
    });

    test('sans ces informations (notre API actuelle), la carte reste comme avant', () {
      final viewModel = OffreEmploiItemViewModel.create(offre());

      expect(viewModel.publicationLabel, isNull);
      expect(viewModel.tags, isEmpty);
    });

    test('lit les nouveaux champs dans la réponse de la liste', () {
      final lue = OffreEmploi.fromJson({
        'id': '1',
        'titre': 'Titre',
        'typeContrat': 'CDD',
        'typeContratLibelle': 'CDD - 6 Mois',
        'alternance': false,
        'localisation': {'nom': '69 - LYON 01'},
        'dateCreation': '2026-11-27T08:00:00.000Z',
        'debutantAccepte': true,
      });

      expect(lue.contractTypeLabel, 'CDD - 6 Mois');
      expect(lue.publicationDate, DateTime.utc(2026, 11, 27, 8).toLocal());
      expect(lue.debutantAccepte, isTrue);
      expect(OffreEmploi.fromJson(lue.toJson()), lue);
    });
  });

  group('PocInfosOffre', () {
    final ficheFranceTravail = {
      'dateCreation': '2026-11-20T11:29:00.000Z',
      'dateActualisation': '2026-11-25T08:00:00.000Z',
      'deplacementLibelle': 'Ponctuels Zone départementale',
      'nombrePostes': 3,
      'secteurActiviteLibelle': 'Supermarchés',
      'trancheEffectifEtab': '100 à 199 salariés',
      'romeCode': 'D1507',
      'romeLibelle': 'Mise en rayon libre-service',
      'lieuTravail': {
        'libelle': '69 - VENISSIEUX',
        'commune': '69259',
        'codePostal': '69200',
        'latitude': 45.697,
        'longitude': 4.886,
      },
      'salaire': {
        'commentaire': 'Selon convention collective',
        'complement1': 'Complémentaire santé',
        'listeComplements': [
          {'code': '7', 'libelle': 'Complémentaire santé'},
          {'code': '9', 'libelle': 'Véhicule'},
        ],
      },
      'contexteTravail': {
        'horaires': ['35H/semaine\nTravail en journée'],
        'conditionsExercice': ['En environnement climatique difficile', ''],
      },
    };

    test('reprend les informations de la fiche France Travail', () {
      final infos = PocInfosOffre.fromJson(ficheFranceTravail);

      expect(infos.datePublication, DateTime.utc(2026, 11, 20, 11, 29).toLocal());
      expect(infos.dateActualisation, DateTime.utc(2026, 11, 25, 8).toLocal());
      expect(infos.conditionsExercice, ['En environnement climatique difficile']);
      expect(infos.deplacements, 'Ponctuels Zone départementale');
      expect(infos.avantages, ['Complémentaire santé', 'Véhicule']);
      expect(infos.salaireCommentaire, 'Selon convention collective');
      expect(infos.nombrePostes, 3);
      expect(infos.secteur, 'Supermarchés');
      expect(infos.taille, '100 à 199 salariés');
      expect(infos.metierCode, 'D1507');
      expect(infos.metierLibelle, 'Mise en rayon libre-service');
      expect(infos.communeCode, '69259');
      expect(infos.latitude, 45.697);
      expect(infos.aDesConditions, isTrue);
    });

    test('le commentaire de salaire ne s’affiche pas quand le montant est donné', () {
      final infos = PocInfosOffre.fromJson({
        'salaire': {'libelle': 'Horaire de 12.31 Euros', 'commentaire': 'Selon profil'},
      });

      expect(infos.salaireCommentaire, isNull);
    });

    test('un seul poste à pourvoir ne fait pas une section « Conditions de travail »', () {
      expect(PocInfosOffre.fromJson({'nombrePostes': 1}).aDesConditions, isFalse);
      expect(PocInfosOffre.fromJson({}).aDesConditions, isFalse);
    });
  });
}
