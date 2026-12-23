import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';
import 'package:pass_emploi_app/repositories/orientation/orientation_favoris_repository.dart';

import '../../dsl/sut_dio_repository.dart';

void main() {
  group('OrientationFavorisRepository', () {
    final sut = DioRepositorySut<OrientationFavorisRepository>();
    sut.givenRepository((client) => OrientationFavorisRepository(client));

    group('get', () {
      sut.when((repository) => repository.get("userId"));

      group('quand la réponse est valide', () {
        sut.givenJsonResponse(fromJson: "orientation_favoris.json");

        test('la requête interroge les favoris du jeune', () async {
          await sut.expectRequestBody(
            method: HttpMethod.get,
            url: "/jeunes/userId/orientation/favoris",
          );
        });

        test('les métiers sont lus dans l’ordre de la réponse', () async {
          await sut.expectResult<List<PropositionMetier>?>((result) {
            expect(result?.map((metier) => metier.codeRome), ["G1602", "D1102"]);
            final boulanger = result!.last;
            expect(boulanger.libelle, "Boulanger / Boulangère");
            expect(boulanger.raisons, [
              RaisonProposition(codeCentreInteret: "27", libelle: "Cuisiner"),
              RaisonProposition(codeCentreInteret: "14", libelle: "Travailler de mes mains"),
            ]);
          });
        });
      });

      group('quand il n’y a aucun favori', () {
        sut.givenResponse(
          () => Response(requestOptions: RequestOptions(), statusCode: 200, data: {"metiers": []}),
        );

        test('la liste est vide, pas nulle', () async {
          await sut.expectResult<List<PropositionMetier>?>((result) => expect(result, isEmpty));
        });
      });

      group('quand la réponse est illisible', () {
        sut.givenResponse(
          () => Response(
            requestOptions: RequestOptions(),
            statusCode: 200,
            data: {
              "metiers": [
                {"libelle": "sans id"},
              ],
            },
          ),
        );

        test('le résultat est null', () async {
          await sut.expectNullResult();
        });
      });

      group('quand la réponse n’a pas de corps', () {
        sut.givenResponseCode(204);

        test('le résultat est null', () async {
          await sut.expectNullResult();
        });
      });

      group('quand le code HTTP est invalide', () {
        sut.givenResponseCode(500);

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

    group('retirer', () {
      sut.when((repository) => repository.retirer("userId", "D1102"));

      group('quand la réponse est valide', () {
        sut.givenResponseCode(204);

        test('la requête supprime le favori du code ROME', () async {
          await sut.expectRequestBody(
            method: HttpMethod.delete,
            url: "/jeunes/userId/orientation/favoris/D1102",
          );
        });

        test('le retrait est confirmé', () async {
          await sut.expectResult<bool>((result) => expect(result, isTrue));
        });
      });

      group('quand le code HTTP est invalide', () {
        sut.givenResponseCode(500);

        test('le retrait est refusé', () async {
          await sut.expectResult<bool>((result) => expect(result, isFalse));
        });
      });

      group('quand une exception est levée', () {
        sut.givenThrowingExceptionResponse();

        test('le retrait est refusé', () async {
          await sut.expectResult<bool>((result) => expect(result, isFalse));
        });
      });
    });
  });
}
