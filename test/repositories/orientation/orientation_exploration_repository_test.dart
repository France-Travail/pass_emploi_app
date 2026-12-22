import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/models/orientation/exploration_orientation.dart';
import 'package:pass_emploi_app/repositories/orientation/orientation_exploration_repository.dart';

import '../../dsl/sut_dio_repository.dart';

void main() {
  group('OrientationExplorationRepository', () {
    final sut = DioRepositorySut<OrientationExplorationRepository>();
    sut.givenRepository((client) => OrientationExplorationRepository(client));

    group('creer', () {
      sut.when((repository) => repository.creer("userId", ["27", "14", "17"]));

      group('quand la réponse est valide', () {
        sut.givenJsonResponse(fromJson: "orientation_exploration.json");

        test('la requête envoie les centres d’intérêt choisis', () async {
          await sut.expectRequestBody(
            method: HttpMethod.post,
            url: "/jeunes/userId/orientation/explorations",
            rawBody: {
              "codesCentreInteret": ["27", "14", "17"],
            },
          );
        });

        test('la réponse est lue et les propositions rangées dans leur ordre', () async {
          await sut.expectResult<ExplorationOrientation?>((result) {
            expect(result?.id, "exploration-1");
            expect(result?.propositions.map((proposition) => proposition.id), ["proposition-1", "proposition-2"]);
            final boulanger = result!.propositions.first;
            expect(boulanger.codeRome, "D1102");
            expect(boulanger.libelle, "Boulanger / Boulangère");
            expect(boulanger.definition, startsWith("Le Boulanger, artisan essentiel"));
            expect(boulanger.accesEmploi, startsWith("Cet emploi est accessible avec un CAP Boulanger"));
            expect(
              boulanger.contextesTravail.first,
              ContexteTravail(
                categorie: CategorieContexteTravail.horaireEtDureeTravail,
                libelle: "Travail de nuit",
              ),
            );
            expect(boulanger.raisons, [
              RaisonProposition(codeCentreInteret: "27", libelle: "Cuisiner"),
              RaisonProposition(codeCentreInteret: "14", libelle: "Travailler de mes mains"),
            ]);
            expect(boulanger.lienMetierScope, "https://candidat.francetravail.fr/metierscope/fiche-metier/D1102");
          });
        });
      });

      group('quand le code HTTP est invalide', () {
        sut.givenResponseCode(400);

        test('le résultat est null', () async {
          await sut.expectNullResult();
        });
      });

      group('quand une exception est levée', () {
        sut.givenThrowingExceptionResponse();

        test('le résultat est null', () async {
          await sut.expectNullResult();
        });
      });
    });

    group('decider', () {
      sut.when(
        (repository) => repository.decider(
          "userId",
          idExploration: "exploration-1",
          idProposition: "proposition-1",
          decision: DecisionProposition.aime,
        ),
      );

      group('quand la réponse est valide', () {
        sut.givenResponseCode(204);

        test('la requête envoie la décision', () async {
          await sut.expectRequestBody(
            method: HttpMethod.put,
            url: "/jeunes/userId/orientation/explorations/exploration-1/propositions/proposition-1",
            rawBody: {"decision": "AIME"},
          );
        });

        test('le résultat est vrai', () async {
          await sut.expectTrueAsResult();
        });
      });

      group('quand le code HTTP est invalide', () {
        sut.givenResponseCode(500);

        test('le résultat est faux', () async {
          await sut.expectFalseAsResult();
        });
      });

      group('quand une exception est levée', () {
        sut.givenThrowingExceptionResponse();

        test('le résultat est faux', () async {
          await sut.expectFalseAsResult();
        });
      });
    });
  });
}
