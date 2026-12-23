import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';
import 'package:pass_emploi_app/repositories/orientation/orientation_exploration_repository.dart';

import '../../dsl/sut_dio_repository.dart';

void main() {
  group('OrientationExplorationRepository', () {
    final sut = DioRepositorySut<OrientationExplorationRepository>();
    sut.givenRepository((client) => OrientationExplorationRepository(client));

    group('create', () {
      sut.when((repository) => repository.create("userId", ["27", "14", "17"]));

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
          await sut.expectResult<OrientationExploration?>((result) {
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

    group('create, lecture d’une réponse incomplète', () {
      sut.when((repository) => repository.create("userId", ["27"]));

      Map<String, dynamic> proposition(Map<String, dynamic> overrides) => {
        "id": "proposition-1",
        "ordre": 1,
        "codeRome": "D1102",
        "libelle": "Boulanger / Boulangère",
        "definition": "Le Boulanger fabrique le pain.",
        "accesEmploi": null,
        "contextesTravail": [],
        "raisons": [],
        "lienMetierScope": "https://candidat.francetravail.fr/metierscope/fiche-metier/D1102",
        ...overrides,
      };

      void givenPropositions(List<Map<String, dynamic>> propositions) {
        sut.givenResponse(
          () => Response(
            requestOptions: RequestOptions(),
            statusCode: 201,
            data: {"id": "exploration-1", "propositions": propositions},
          ),
        );
      }

      group('quand la définition est null', () {
        givenPropositions([
          proposition({"definition": null}),
        ]);

        test('la définition est vide et la proposition reste lisible', () async {
          await sut.expectResult<OrientationExploration?>((result) {
            expect(result?.propositions.single.definition, "");
          });
        });
      });

      group('quand les contextes de travail et les raisons sont absents', () {
        givenPropositions([
          proposition({"contextesTravail": null, "raisons": null}),
        ]);

        test('les deux listes sont vides', () async {
          await sut.expectResult<OrientationExploration?>((result) {
            expect(result?.propositions.single.contextesTravail, isEmpty);
            expect(result?.propositions.single.raisons, isEmpty);
          });
        });
      });

      group('quand une catégorie de contexte est inconnue', () {
        givenPropositions([
          proposition({
            "contextesTravail": [
              {"categorie": "CATEGORIE_DU_FUTUR", "libelle": "Inconnu"},
              {"categorie": "CONDITIONS_TRAVAIL", "libelle": "Travail en extérieur"},
            ],
          }),
        ]);

        test('seul ce contexte passe en catégorie « autre », les autres sont lus', () async {
          await sut.expectResult<OrientationExploration?>((result) {
            expect(result?.propositions.single.contextesTravail, [
              ContexteTravail(categorie: CategorieContexteTravail.autre, libelle: "Inconnu"),
              ContexteTravail(categorie: CategorieContexteTravail.conditionsTravail, libelle: "Travail en extérieur"),
            ]);
          });
        });
      });

      group('quand le lien MétierScope n’est pas en https', () {
        givenPropositions([
          proposition({"lienMetierScope": "javascript:alert(1)"}),
        ]);

        test('le lien est écarté', () async {
          await sut.expectResult<OrientationExploration?>((result) {
            expect(result?.propositions.single.lienMetierScope, isNull);
          });
        });
      });
    });

    group('decide', () {
      sut.when(
        (repository) => repository.decide(
          "userId",
          idExploration: "exploration-1",
          idProposition: "proposition-1",
          decision: DecisionProposition.aime,
        ),
      );

      group('quand la réponse est valide', () {
        sut.givenResponse(
          () => Response(requestOptions: RequestOptions(), statusCode: 200, data: {"resultat": null}),
        );

        test('la requête envoie la décision', () async {
          await sut.expectRequestBody(
            method: HttpMethod.put,
            url: "/jeunes/userId/orientation/explorations/exploration-1/propositions/proposition-1",
            rawBody: {"decision": "AIME"},
          );
        });

        test('la décision est envoyée sans métier retenu', () async {
          await sut.expectResult<DecisionResponse>((result) {
            expect(result, DecisionResponse(delivery: DecisionDelivery.sent));
            expect(result.metiersRetenus, isNull);
          });
        });
      });

      group('quand la réponse porte les métiers retenus', () {
        sut.givenJsonResponse(fromJson: "orientation_decision_resultat.json");

        test('les métiers sont lus dans l’ordre de la réponse', () async {
          await sut.expectResult<DecisionResponse>((result) {
            expect(result.delivery, DecisionDelivery.sent);
            expect(result.metiersRetenus?.map((metier) => metier.id), ["proposition-5", "proposition-2"]);
            final boulanger = result.metiersRetenus!.last;
            expect(boulanger.codeRome, "D1102");
            expect(boulanger.libelle, "Boulanger / Boulangère");
            expect(boulanger.raisons.first, RaisonProposition(codeCentreInteret: "27", libelle: "Cuisiner"));
          });
        });
      });

      group('quand la réponse porte un résultat sans métier', () {
        sut.givenResponse(
          () => Response(
            requestOptions: RequestOptions(),
            statusCode: 200,
            data: {
              "resultat": {"metiers": []},
            },
          ),
        );

        test('la liste des métiers retenus est vide, pas nulle', () async {
          await sut.expectResult<DecisionResponse>((result) => expect(result.metiersRetenus, isEmpty));
        });
      });

      group('quand le résultat est illisible', () {
        sut.givenResponse(
          () => Response(
            requestOptions: RequestOptions(),
            statusCode: 200,
            data: {
              "resultat": {
                "metiers": [
                  {"libelle": "sans id"},
                ],
              },
            },
          ),
        );

        test('la décision reste envoyée, sans métier retenu : la rejouer ne changerait rien', () async {
          await sut.expectResult<DecisionResponse>(
            (result) => expect(result, DecisionResponse(delivery: DecisionDelivery.sent)),
          );
        });
      });

      group('quand la réponse est un 204 sans corps', () {
        sut.givenResponseCode(204);

        test('la décision est envoyée sans métier retenu', () async {
          await sut.expectResult<DecisionResponse>(
            (result) => expect(result, DecisionResponse(delivery: DecisionDelivery.sent)),
          );
        });
      });

      for (final code in [500, 503, 408, 429]) {
        group('quand le code HTTP est $code', () {
          sut.givenResponseCode(code);

          test('la décision est à rejouer', () async {
            await sut.expectResult<DecisionResponse>((result) {
              expect(result, DecisionResponse(delivery: DecisionDelivery.toRetry));
            });
          });
        });
      }

      for (final code in [400, 403, 404]) {
        group('quand le code HTTP est $code', () {
          sut.givenResponseCode(code);

          test('la décision est refusée : la rejouer échouerait toujours', () async {
            await sut.expectResult<DecisionResponse>((result) {
              expect(result, DecisionResponse(delivery: DecisionDelivery.rejected));
            });
          });
        });
      }

      group('quand une exception est levée', () {
        sut.givenThrowingExceptionResponse();

        test('la décision est à rejouer', () async {
          await sut.expectResult<DecisionResponse>((result) {
            expect(result, DecisionResponse(delivery: DecisionDelivery.toRetry));
          });
        });
      });
    });
  });
}
