import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/repositories/auto_inscription_repository.dart';

import '../dsl/sut_dio_repository.dart';

void main() {
  group('AutoInscriptionRepository', () {
    final sut = DioRepositorySut<AutoInscriptionRepository>();
    sut.givenRepository((client) => AutoInscriptionRepository(client));

    group('get', () {
      sut.when((repository) => repository.inscrire("userId", "eventId"));

      group('when response is valid', () {
        sut.givenResponseCode(200);

        test('request should be valid', () async {
          await sut.expectRequestBody(
            method: HttpMethod.post,
            url: "/jeunes/milo/userId/sessions/eventId/inscrire",
          );
        });

        test('response should be valid', () async {
          await sut.expectResult<AutoInscriptionSuccess>((result) => true);
        });
      });

      group('when response is invalid', () {
        sut.givenResponseCode(500);

        test('response should be null', () async {
          await sut.expectResult<AutoInscriptionGenericError>((result) => true);
        });
      });

      group('when response has NOMBRE_PLACE_INSUFFISANT code', () {
        sut.givenResponseCode(400, responseData: {"code": "NOMBRE_PLACE_INSUFFISANT"});

        test('response should be null', () async {
          await sut.expectResult<AutoInscriptionNombrePlacesInsuffisantes>((result) => true);
        });
      });

      group('when response has CONFLIT_HORAIRE code', () {
        sut.givenResponseCode(
          400,
          responseData: {
            "code": "CONFLIT_HORAIRE",
            "evenement": {
              "id": "id-rdv",
              "titre": "Atelier CV",
              "type": "RENDEZ_VOUS",
              "dateHeureDebut": "2026-07-17T07:00:00.000Z",
              "dateHeureFin": "2026-07-17T08:00:00.000Z",
            },
          },
        );

        test('response should contain the conflicting event', () async {
          await sut.expectResult<AutoInscriptionConflitHoraire>((result) {
            return result.sessionId == "eventId" &&
                result.evenement?.titre == "Atelier CV" &&
                result.evenement?.debut == DateTime.utc(2026, 7, 17, 7).toLocal() &&
                result.evenement?.fin == DateTime.utc(2026, 7, 17, 8).toLocal();
          });
        });
      });

      group('when response has CONFLIT_HORAIRE code without event', () {
        sut.givenResponseCode(400, responseData: {"code": "CONFLIT_HORAIRE"});

        test('response should still be a conflict', () async {
          await sut.expectResult<AutoInscriptionConflitHoraire>((result) => result.evenement == null);
        });
      });

      group('when response is invalid with 422', () {
        sut.givenResponseCode(422);

        test('response should be null', () async {
          await sut.expectResult<AutoInscriptionConseillerInactif>((result) => true);
        });
      });
    });
  });
}
