import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/repositories/auto_inscription_repository.dart';

import '../dsl/sut_dio_repository.dart';

void main() {
  group('AutoInscriptionRepository', () {
    final sut = DioRepositorySut<AutoInscriptionRepository>();
    sut.givenRepository((client) => AutoInscriptionRepository(client));

    group('inscrire', () {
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
          await sut.expectResult<AutoInscriptionSuccess>((result) => expect(result.isSuccess, isTrue));
        });
      });

      group('when response is invalid', () {
        sut.givenResponseCode(500);

        test('response should be a generic error', () async {
          await sut.expectResult<AutoInscriptionGenericError>((result) => expect(result.isSuccess, isFalse));
        });
      });

      group('when response has NOMBRE_PLACE_INSUFFISANT code', () {
        sut.givenResponseCode(400, responseData: {"code": "NOMBRE_PLACE_INSUFFISANT"});

        test('response should be an insufficient places error', () async {
          await sut.expectResult<AutoInscriptionNombrePlacesInsuffisantes>(
            (result) => expect(result.isSuccess, isFalse),
          );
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
            expect(result.sessionId, "eventId");
            expect(result.evenement?.titre, "Atelier CV");
            expect(result.evenement?.debut, DateTime.utc(2026, 7, 17, 7).toLocal());
            expect(result.evenement?.fin, DateTime.utc(2026, 7, 17, 8).toLocal());
          });
        });
      });

      group('when response has CONFLIT_HORAIRE code without event', () {
        sut.givenResponseCode(400, responseData: {"code": "CONFLIT_HORAIRE"});

        test('response should still be a conflict', () async {
          await sut.expectResult<AutoInscriptionConflitHoraire>((result) => expect(result.evenement, isNull));
        });
      });

      group('when the conflicting event has an invalid date', () {
        sut.givenResponseCode(
          400,
          responseData: {
            "code": "CONFLIT_HORAIRE",
            "evenement": {"titre": "Atelier", "dateHeureDebut": "invalid", "dateHeureFin": "2026-07-17T08:00:00Z"},
          },
        );

        test('keeps the conflict without event details', () async {
          await sut.expectResult<AutoInscriptionConflitHoraire>((result) => expect(result.evenement, isNull));
        });
      });

      group('when the server returns plain text', () {
        sut.givenResponseCode(500, responseData: "Server error");

        test('falls back to a generic error', () async {
          await sut.expectResult<AutoInscriptionGenericError>((result) => expect(result.isSuccess, isFalse));
        });
      });

      group('when response is invalid with 422', () {
        sut.givenResponseCode(422);

        test('response should be an inactive advisor error', () async {
          await sut.expectResult<AutoInscriptionConseillerInactif>((result) => expect(result.isSuccess, isFalse));
        });
      });
    });
  });
}
