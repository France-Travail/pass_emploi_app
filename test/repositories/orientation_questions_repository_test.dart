import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/models/orientation/orientation_question.dart';
import 'package:pass_emploi_app/repositories/orientation_questions_repository.dart';

import '../dsl/sut_dio_repository.dart';

void main() {
  group('OrientationQuestionsRepository', () {
    final sut = DioRepositorySut<OrientationQuestionsRepository>();
    sut.givenRepository((client) => OrientationQuestionsRepository(client));

    group('get', () {
      sut.when((repository) => repository.get());

      group('when response is valid', () {
        sut.givenJsonResponse(fromJson: "orientation_questions.json");

        test('request should be valid', () async {
          await sut.expectRequestBody(method: HttpMethod.get, url: "/referentiels/orientation/questions");
        });

        test('response should contain the 3 questions and their pastilles in order', () async {
          await sut.expectResult<List<OrientationQuestion>?>((result) {
            expect(result, hasLength(3));
            expect(result!.first.code, "AIMES_FAIRE");
            expect(result.first.titre, "Qu'est-ce que tu aimes faire ?");
            expect(result.first.pastilles.first, OrientationPastille(codeCentreInteret: "27", libelle: "Cuisiner"));
            expect(result.expand((question) => question.pastilles), hasLength(30));
          });
        });
      });

      group('when response is an empty list', () {
        sut.givenResponse(
          () => Response(
            requestOptions: RequestOptions(path: "sut-path"),
            data: <dynamic>[],
            statusCode: 200,
          ),
        );

        test('response should be null, as there is nothing to ask', () async {
          await sut.expectNullResult();
        });
      });

      group('when body is not a list', () {
        sut.givenRawResponse(data: "not a json list");

        test('response should be null', () async {
          await sut.expectNullResult();
        });
      });

      group('when response code is invalid', () {
        sut.givenResponseCode(500);

        test('response should be null', () async {
          await sut.expectNullResult();
        });
      });

      group('when an exception is thrown', () {
        sut.givenThrowingExceptionResponse();

        test('response should be null', () async {
          await sut.expectNullResult();
        });
      });
    });
  });
}
