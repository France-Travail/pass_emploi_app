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
          await sut.expectResult<OrientationQuestionnaire?>((result) {
            expect(result!.nbMinimumChoix, 3);
            expect(result.questions, hasLength(3));
            expect(result.questions.first.code, "AIMES_FAIRE");
            expect(result.questions.first.titre, "Qu'est-ce que tu aimes faire ?");
            expect(
              result.questions.first.pastilles.first,
              OrientationPastille(codeCentreInteret: "27", libelle: "Cuisiner"),
            );
            expect(result.questions.expand((question) => question.pastilles), hasLength(30));
          });
        });
      });

      group('when there is no question', () {
        sut.givenResponse(
          () => Response(
            requestOptions: RequestOptions(path: "sut-path"),
            data: {"nbMinimumChoix": 3, "questions": <dynamic>[]},
            statusCode: 200,
          ),
        );

        test('response should be null, as there is nothing to ask', () async {
          await sut.expectNullResult();
        });
      });

      group('when nbMinimumChoix is missing', () {
        sut.givenResponse(
          () => Response(
            requestOptions: RequestOptions(path: "sut-path"),
            data: {"questions": <dynamic>[]},
            statusCode: 200,
          ),
        );

        test('response should be null', () async {
          await sut.expectNullResult();
        });
      });

      group('when nbMinimumChoix is not an integer', () {
        sut.givenResponse(
          () => Response(
            requestOptions: RequestOptions(path: "sut-path"),
            data: {"nbMinimumChoix": "3", "questions": <dynamic>[]},
            statusCode: 200,
          ),
        );

        test('response should be null', () async {
          await sut.expectNullResult();
        });
      });

      group('when body is not an object', () {
        sut.givenRawResponse(data: "not a json object");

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
