import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_repository.dart';
import 'package:pass_emploi_app/utils/date_extensions.dart';

import '../../doubles/dio_mock.dart';
import '../../doubles/spies.dart';
import '../../dsl/sut_dio_repository.dart';

void main() {
  group('ActionPlanRepository', () {
    final sut = DioRepositorySut<ActionPlanRepository>();
    late FlutterSecureStorageSpy preferences;

    sut.givenRepository((client) {
      preferences = FlutterSecureStorageSpy(delay: Duration.zero);
      return ActionPlanRepository(client, preferences);
    });

    group('generate', () {
      const answers = OnboardingQuestionnaireAnswers(
        situation: QuestionnaireSituation.lycee,
        objectifs: {QuestionnaireObjectif.alternance},
        domaine: 'mécanique',
      );

      sut.when((repository) => repository.generate('userId', answers));

      group('when response is valid', () {
        sut.givenJsonResponse(fromJson: 'action_plan.json');

        test('request should be valid', () async {
          await sut.expectRequestBody(
            method: HttpMethod.post,
            url: '/jeunes/userId/plan-action',
            rawBody: {
              'situation': 'LYCEE',
              'goals': ['ALTERNANCE'],
              'domaine': 'mécanique',
              'domaineInconnu': false,
              'obstacles': <String>[],
            },
          );
        });

        test('response should be valid and persisted', () async {
          await sut.expectResult<ActionPlan?>((result) {
            expect(result, isNotNull);
            expect(result!.id, '0b7956f3-0064-4070-906e-53f47845506d');
            expect(
              result.greeting,
              "Voici ton plan d'action, coche les actions au fur et à mesure.",
            );
            expect(result.generator, 'fallback');
            expect(result.objectives, hasLength(1));
            expect(result.objectives.first.title, 'Trouver une alternance');
            expect(result.objectives.first.theme, 'ALTERNANCE');
            expect(result.objectives.first.actions, [
              const ActionPlanAction(
                id: 'p-134',
                label: "Je me renseigne sur l'alternance",
                kind: ActionPlanActionKind.link,
                url: 'https://labonnealternance.apprentissage.beta.gouv.fr/guide-alternant',
                serviceName: 'La Bonne Alternance',
                serviceDescription: "Faciliter la recherche d'alternance pour les jeunes",
              ),
              const ActionPlanAction(
                id: 'c-alternance-1',
                label: "Je consulte les offres d'alternance",
                kind: ActionPlanActionKind.app,
                deepLink: 'OFFRES_ALTERNANCE',
              ),
              const ActionPlanAction(
                id: 'p-139',
                label: "J'envoie une candidature spontanée à une entreprise",
                kind: ActionPlanActionKind.advice,
              ),
            ]);
          });

          final storedRaw = await preferences.read(key: 'actionPlan');
          expect(storedRaw, isNotNull);
          final stored = ActionPlan.fromJson(
            jsonDecode(storedRaw!) as Map<String, dynamic>,
          );
          expect(stored.id, '0b7956f3-0064-4070-906e-53f47845506d');
          expect(stored.objectives.first.actions, hasLength(3));
        });
      });

      group('when response is invalid', () {
        sut.givenResponseCode(500);

        test('response should be null', () async {
          await sut.expectNullResult();
        });
      });
    });

    group('fetch', () {
      sut.when((repository) => repository.fetch('userId'));

      group('when response is valid', () {
        sut.givenJsonResponse(fromJson: 'action_plan.json');

        test('request should be valid', () async {
          await sut.expectRequestBody(method: HttpMethod.get, url: '/jeunes/userId/plan-action');
        });

        test('response should be valid and persisted', () async {
          await sut.expectResult<ActionPlanFetchResult>((result) {
            expect(result, isA<ActionPlanFetchFound>());
            final plan = (result as ActionPlanFetchFound).plan;
            expect(plan.id, '0b7956f3-0064-4070-906e-53f47845506d');
            expect(plan.objectives.first.actions, hasLength(3));
          });

          expect(await preferences.read(key: 'actionPlan'), isNotNull);
        });
      });

      group('when jeune has no plan', () {
        sut.givenResponseCode(404);

        test('response should be not found', () async {
          await sut.expectResult<ActionPlanFetchResult>((result) {
            expect(result, isA<ActionPlanFetchNotFound>());
          });
        });
      });

      for (final (status, data, expected) in [
        (204, null, ActionPlanFetchNotFound()),
        (204, '', ActionPlanFetchNotFound()),
        (200, null, ActionPlanFetchFailure()),
        (200, '', ActionPlanFetchFailure()),
      ]) {
        group('when HTTP $status returns ${jsonEncode(data)}', () {
          sut.givenResponse(
            () => Response<dynamic>(
              requestOptions: RequestOptions(path: '/jeunes/userId/plan-action'),
              statusCode: status,
              data: data,
            ),
          );

          test('response should be ${expected.runtimeType}', () async {
            await sut.expectResult<ActionPlanFetchResult>((result) => expect(result, expected));
          });
        });
      }

      group('when response is invalid', () {
        sut.givenResponseCode(500);

        test('response should be a failure', () async {
          await sut.expectResult<ActionPlanFetchResult>((result) {
            expect(result, isA<ActionPlanFetchFailure>());
          });
        });
      });
    });

    group('fetchQuestionnaire', () {
      sut.when((repository) => repository.fetchQuestionnaire('userId', const OnboardingQuestionnaireAnswers()));

      group('when response is valid', () {
        sut.givenJsonResponse(fromJson: 'questionnaire.json');

        test('request should be valid', () async {
          await sut.expectRequestBody(method: HttpMethod.get, url: '/jeunes/userId/questionnaire');
        });

        test('response should be mapped to answers', () async {
          await sut.expectResult<OnboardingQuestionnaireAnswers?>((result) {
            expect(
              result,
              OnboardingQuestionnaireAnswers(
                dateNaissance: DateTime(2008, 3, 15),
                habitation: const QuestionnaireCommune(code: '75056', nom: 'Paris'),
                situation: QuestionnaireSituation.lycee,
                objectifs: {QuestionnaireObjectif.decouvrirMetiers},
                domaine: 'informatique',
                villeRecherche: const QuestionnaireCommune(code: '75056', nom: 'Paris'),
                rayonKm: 10,
              ),
            );
          });
        });
      });

      group('when jeune has no questionnaire', () {
        sut.givenResponseCode(404);

        test('result is null', () async {
          await sut.expectResult<OnboardingQuestionnaireAnswers?>((result) => expect(result, isNull));
        });
      });

      group('when request fails', () {
        sut.givenResponseCode(500);

        test('result is null', () async {
          await sut.expectResult<OnboardingQuestionnaireAnswers?>((result) => expect(result, isNull));
        });
      });
    });
  });

  group('ActionPlanRepository remote sync', () {
    const actionId = '11111111-1111-1111-1111-111111111111';

    group('sendDone', () {
      final sut = DioRepositorySut<ActionPlanRepository>();
      sut.givenRepository((client) => ActionPlanRepository(client, FlutterSecureStorageSpy(delay: Duration.zero)));
      sut.when((repository) => repository.sendDone('userId', actionId, isCurrent: () => true, done: true));
      sut.givenResponseCode(204);

      test('request should be valid', () async {
        await sut.expectRequestBody(
          method: HttpMethod.patch,
          url: '/jeunes/userId/plan-action/taches/$actionId',
          rawBody: {'terminee': true},
        );
      });

      test('should succeed', () async {
        await sut.expectResult<bool>((result) => expect(result, isTrue));
      });
    });

    group('sendDone when server fails', () {
      final sut = DioRepositorySut<ActionPlanRepository>();
      sut.givenRepository((client) => ActionPlanRepository(client, FlutterSecureStorageSpy(delay: Duration.zero)));
      sut.when((repository) => repository.sendDone('userId', actionId, isCurrent: () => true, done: false));
      sut.givenResponseCode(500);

      test('should fail without throwing', () async {
        await sut.expectResult<bool>((result) => expect(result, isFalse));
      });
    });

    group('sendDelete', () {
      final sut = DioRepositorySut<ActionPlanRepository>();
      sut.givenRepository((client) => ActionPlanRepository(client, FlutterSecureStorageSpy(delay: Duration.zero)));
      sut.when((repository) => repository.sendDelete('userId', actionId));
      sut.givenResponseCode(204);

      test('request should be valid', () async {
        await sut.expectRequestBody(
          method: HttpMethod.delete,
          url: '/jeunes/userId/plan-action/taches/$actionId',
        );
      });

      test('should succeed', () async {
        await sut.expectResult<bool>((result) => expect(result, isTrue));
      });
    });

    group('sendDelete when server fails', () {
      final sut = DioRepositorySut<ActionPlanRepository>();
      sut.givenRepository((client) => ActionPlanRepository(client, FlutterSecureStorageSpy(delay: Duration.zero)));
      sut.when((repository) => repository.sendDelete('userId', actionId));
      sut.givenResponseCode(500);

      test('should fail without throwing', () async {
        await sut.expectResult<bool>((result) => expect(result, isFalse));
      });
    });

    group('sendDeclaration Mission Locale', () {
      final date = DateTime(2026, 9, 30);
      final sut = DioRepositorySut<ActionPlanRepository>();
      sut.givenRepository((client) => ActionPlanRepository(client, FlutterSecureStorageSpy(delay: Duration.zero)));
      sut.when(
        (repository) =>
            repository.sendDeclaration('userId', actionId, isCurrent: () => true, date: date, commentaire: 'Mon CV'),
      );
      sut.givenResponseCode(204);

      test('request should carry the date with its offset and the commentaire', () async {
        await sut.expectRequestBody(
          method: HttpMethod.patch,
          url: '/jeunes/userId/plan-action/taches/$actionId',
          rawBody: {'terminee': true, 'date': date.toIso8601WithOffsetDateTime(), 'commentaire': 'Mon CV'},
        );
      });

      test('should succeed', () async {
        await sut.expectResult<ActionPlanDeclarationResult>(
          (result) => expect(result, ActionPlanDeclarationSuccess()),
        );
      });
    });

    group('sendDeclaration France Travail', () {
      final date = DateTime(2026, 9, 30);
      final sut = DioRepositorySut<ActionPlanRepository>();
      sut.givenRepository((client) => ActionPlanRepository(client, FlutterSecureStorageSpy(delay: Duration.zero)));
      sut.when((repository) => repository.sendDeclaration('userId', actionId, isCurrent: () => true, date: date));
      sut.givenResponseCode(204);

      test('request should not carry a commentaire', () async {
        await sut.expectRequestBody(
          method: HttpMethod.patch,
          url: '/jeunes/userId/plan-action/taches/$actionId',
          rawBody: {'terminee': true, 'date': date.toIso8601WithOffsetDateTime()},
        );
      });
    });

    for (final (code, reason) in [
      (410, ActionPlanDeclarationFailureReason.solutionRetiree),
      (500, ActionPlanDeclarationFailureReason.indisponible),
      (503, ActionPlanDeclarationFailureReason.indisponible),
      (400, ActionPlanDeclarationFailureReason.autre),
    ]) {
      group('sendDeclaration when server answers $code', () {
        final sut = DioRepositorySut<ActionPlanRepository>();
        sut.givenRepository((client) => ActionPlanRepository(client, FlutterSecureStorageSpy(delay: Duration.zero)));
        sut.when(
          (repository) =>
              repository.sendDeclaration('userId', actionId, isCurrent: () => true, date: DateTime(2026, 9, 30)),
        );
        sut.givenResponseCode(code);

        test('should fail with $reason', () async {
          await sut.expectResult<ActionPlanDeclarationResult>(
            (result) => expect(result, ActionPlanDeclarationFailure(reason)),
          );
        });
      });
    }

    group('sendDeclaration when the network fails', () {
      final sut = DioRepositorySut<ActionPlanRepository>();
      sut.givenRepository((client) => ActionPlanRepository(client, FlutterSecureStorageSpy(delay: Duration.zero)));
      sut.when(
        (repository) =>
            repository.sendDeclaration('userId', actionId, isCurrent: () => true, date: DateTime(2026, 9, 30)),
      );
      sut.givenResponse(
        () => throw DioException(
          requestOptions: RequestOptions(path: '/jeunes/userId/plan-action/taches/$actionId'),
          type: DioExceptionType.connectionError,
        ),
      );

      test('should fail as unavailable', () async {
        await sut.expectResult<ActionPlanDeclarationResult>(
          (result) => expect(result, ActionPlanDeclarationFailure(ActionPlanDeclarationFailureReason.indisponible)),
        );
      });
    });
  });

  group('ActionPlanRepository across generations', () {
    const answers = OnboardingQuestionnaireAnswers(
      situation: QuestionnaireSituation.lycee,
      objectifs: {QuestionnaireObjectif.alternance},
    );

    late DioMock client;
    late FlutterSecureStorageSpy preferences;
    late ActionPlanRepository repository;

    setUp(() {
      client = DioMock();
      preferences = FlutterSecureStorageSpy(delay: Duration.zero);
      repository = ActionPlanRepository(client, preferences);
    });

    test(
      'keeps previous actions when the same theme is generated with a new id',
      () async {
        await _stubGenerate(client, _plan(objectives: [_objectiveX()]));
        await repository.generate('userId', answers);
        await repository.toggleDone('a');

        await _stubGenerate(
          client,
          _plan(
            objectives: [
              _objectiveX(id: 'objective-x-new'),
            ],
          ),
        );
        final next = await repository.generate('userId', answers);

        expect(next!.objectives.single.id, 'objective-x-new');
        expect(next.findAction('a')?.done, isTrue);
        expect(next.findAction('b')?.done, isFalse);
      },
    );

    test(
      'keeps previous actions when the same objective is generated again',
      () async {
        await _stubGenerate(client, _plan(objectives: [_objectiveX()]));
        await repository.generate('userId', answers);
        await repository.toggleDone('a');
        await repository.toggleDone('b');

        await _stubGenerate(
          client,
          _plan(
            objectives: [
              _objectiveX(actions: [_actionA, _actionB, _actionE]),
            ],
          ),
        );
        final next = await repository.generate('userId', answers);

        expect(next!.findAction('a')?.done, isTrue);
        expect(next.findAction('b')?.done, isTrue);
        expect(next.findAction('e'), isNull);
      },
    );

    test(
      'hides deleted actions when the same objective is generated again',
      () async {
        await _stubGenerate(client, _plan(objectives: [_objectiveY()]));
        await repository.generate('userId', answers);
        await repository.deleteAction('c');
        await repository.deleteAction('d');

        await _stubGenerate(client, _plan(objectives: [_objectiveY()]));
        final next = await repository.generate('userId', answers);

        expect(next!.findAction('c'), isNull);
        expect(next.findAction('d'), isNull);
        expect(next.findAction('e')?.done, isFalse);
        expect(next.objectives, hasLength(1));
      },
    );

    test(
      'keeps checked actions when an objective is dropped then selected again',
      () async {
        await _stubGenerate(
          client,
          _plan(objectives: [_objectiveX(), _objectiveY()]),
        );
        await repository.generate('userId', answers);
        await repository.toggleDone('c');

        await _stubGenerate(client, _plan(objectives: [_objectiveX()]));
        await repository.generate('userId', answers);

        await _stubGenerate(
          client,
          _plan(objectives: [_objectiveX(), _objectiveY()]),
        );
        final withYAgain = await repository.generate('userId', answers);

        expect(withYAgain!.findAction('c')?.done, isTrue);
        expect(withYAgain.findAction('d')?.done, isFalse);
        expect(withYAgain.findAction('e')?.done, isFalse);
      },
    );

    test(
      'restores deleted actions but keeps checks after an objective is dropped then selected again',
      () async {
        await _stubGenerate(
          client,
          _plan(objectives: [_objectiveX(), _objectiveY()]),
        );
        await repository.generate('userId', answers);
        await repository.toggleDone('a');
        await repository.toggleDone('c');
        await repository.deleteAction('c');
        await repository.deleteAction('d');

        await _stubGenerate(client, _plan(objectives: [_objectiveX()]));
        final withoutY = await repository.generate('userId', answers);
        expect(withoutY!.findAction('a')?.done, isTrue);
        expect(withoutY.findAction('c'), isNull);
        expect(withoutY.objectives.map((objective) => objective.id), [
          'objective-x',
        ]);

        await _stubGenerate(
          client,
          _plan(objectives: [_objectiveX(), _objectiveY()]),
        );
        final withYAgain = await repository.generate('userId', answers);

        expect(withYAgain!.findAction('a')?.done, isTrue);
        expect(withYAgain.findAction('c')?.done, isTrue);
        expect(withYAgain.findAction('d')?.done, isFalse);
        expect(withYAgain.findAction('e')?.done, isFalse);
      },
    );

    test('keeps an emptied objective empty after a new generation', () async {
      await _stubGenerate(client, _plan(objectives: [_objectiveY()]));
      await repository.generate('userId', answers);
      await repository.deleteAction('c');
      await repository.deleteAction('d');
      await repository.deleteAction('e');

      await _stubGenerate(client, _plan(objectives: [_objectiveY()]));
      final next = await repository.generate('userId', answers);

      expect(next!.objectives, isEmpty);
      expect(next.findAction('c'), isNull);
      expect(next.findAction('e'), isNull);
    });

    group('objective feedback', () {
      test('marks only the answered objective and keeps it on reload', () async {
        await _stubGenerate(
          client,
          _plan(objectives: [_objectiveX(), _objectiveY()]),
        );
        await repository.generate('userId', answers);

        final plan = await repository.giveFeedback('objective-x');

        expect(plan!.findObjective('objective-x')?.feedbackGiven, isTrue);
        expect(plan.findObjective('objective-y')?.feedbackGiven, isFalse);
        final reloaded = await repository.getStoredPlan();
        expect(reloaded!.findObjective('objective-x')?.feedbackGiven, isTrue);
      });

      test('keeps feedback when an action is checked or deleted', () async {
        await _stubGenerate(client, _plan(objectives: [_objectiveX()]));
        await repository.generate('userId', answers);
        await repository.giveFeedback('objective-x');

        await repository.toggleDone('a');
        final plan = await repository.deleteAction('b');

        expect(plan!.findObjective('objective-x')?.feedbackGiven, isTrue);
      });

      test('ignores an unknown objective', () async {
        await _stubGenerate(client, _plan(objectives: [_objectiveX()]));
        await repository.generate('userId', answers);

        expect(await repository.giveFeedback('unknown'), isNull);
        expect((await repository.getStoredPlan())!.findObjective('objective-x')?.feedbackGiven, isFalse);
      });

      test(
        'keeps feedback of objectives kept by a new generation, asks it again for new ones',
        () async {
          await _stubGenerate(client, _plan(objectives: [_objectiveX()]));
          await repository.generate('userId', answers);
          await repository.giveFeedback('objective-x');

          await _stubGenerate(
            client,
            _plan(
              objectives: [
                _objectiveX(id: 'objective-x-new'),
                _objectiveY(),
              ],
            ),
          );
          final next = await repository.generate('userId', answers);

          expect(next!.findObjective('objective-x-new')?.feedbackGiven, isTrue);
          expect(next.findObjective('objective-y')?.feedbackGiven, isFalse);
        },
      );

      test(
        'asks feedback again when an objective is dropped then selected again',
        () async {
          await _stubGenerate(
            client,
            _plan(objectives: [_objectiveX(), _objectiveY()]),
          );
          await repository.generate('userId', answers);
          await repository.giveFeedback('objective-x');
          await repository.giveFeedback('objective-y');

          await _stubGenerate(client, _plan(objectives: [_objectiveX()]));
          await repository.generate('userId', answers);

          await _stubGenerate(
            client,
            _plan(objectives: [_objectiveX(), _objectiveY()]),
          );
          final withYAgain = await repository.generate('userId', answers);

          expect(withYAgain!.findObjective('objective-x')?.feedbackGiven, isTrue);
          expect(withYAgain.findObjective('objective-y')?.feedbackGiven, isFalse);
        },
      );

      test('is forgotten on clear', () async {
        await _stubGenerate(client, _plan(objectives: [_objectiveX()]));
        await repository.generate('userId', answers);
        await repository.giveFeedback('objective-x');

        await repository.clear();

        expect(await preferences.read(key: 'actionPlanFeedbackThemes'), isNull);
      });
    });

    test('generation without local progress keeps the server state as is', () async {
      await _stubGenerate(client, _plan(objectives: [_objectiveX()]));
      await repository.generate('userId', answers);
      await repository.toggleDone('a');

      await _stubGenerate(
        client,
        _plan(
          objectives: [
            _objectiveX(actions: [_actionB, _actionE]),
          ],
        ),
      );
      final next = await repository.generate('userId', answers, keepLocalProgress: false);

      expect(next!.findAction('a'), isNull);
      expect(next.findAction('b')?.done, isFalse);
      expect(next.findAction('e')?.done, isFalse);
    });

    test('fetch reads the checked state from the server and ignores local progress', () async {
      await _stubGenerate(client, _plan(objectives: [_objectiveX()]));
      await repository.generate('userId', answers);
      await repository.toggleDone('a');
      final serverPlan = _plan(
        objectives: [
          _objectiveX(actions: [_actionA, _actionB.copyWith(done: true)]),
        ],
      );
      when(() => client.get(any())).thenAnswer(
        (_) async => Response<dynamic>(
          requestOptions: RequestOptions(path: '/jeunes/userId/plan-action'),
          statusCode: 200,
          data: _toApiJson(serverPlan),
        ),
      );

      final result = await repository.fetch('userId');

      final plan = (result as ActionPlanFetchFound).plan;
      expect(plan.findAction('a')?.done, isFalse);
      expect(plan.findAction('b')?.done, isTrue);
    });

    test('applies stored progress once then clears it', () async {
      await preferences.write(
        key: 'actionPlan',
        value: jsonEncode(
          _plan(objectives: [_objectiveX(), _objectiveY()]).toJson(),
        ),
      );
      await preferences.write(
        key: 'actionPlanProgress',
        value: jsonEncode({
          'byObjectiveId': {
            'objective-x': {
              'doneActionIds': ['a'],
              'deletedActionIds': ['b'],
            },
          },
        }),
      );

      final plan = await repository.getStoredPlan();

      expect(plan!.findAction('a')?.done, isTrue);
      expect(plan.findAction('b'), isNull);
      expect(plan.findAction('c')?.done, isFalse);
      expect(await preferences.read(key: 'actionPlanProgress'), isNull);

      final stored = ActionPlan.fromJson(
        jsonDecode((await preferences.read(key: 'actionPlan'))!) as Map<String, dynamic>,
      );
      expect(stored.findAction('a')?.done, isTrue);
      expect(stored.findAction('b'), isNull);
    });
  });
}

const _actionA = ActionPlanAction(
  id: 'a',
  label: 'A',
  kind: ActionPlanActionKind.advice,
);
const _actionB = ActionPlanAction(
  id: 'b',
  label: 'B',
  kind: ActionPlanActionKind.advice,
);
const _actionC = ActionPlanAction(
  id: 'c',
  label: 'C',
  kind: ActionPlanActionKind.advice,
);
const _actionD = ActionPlanAction(
  id: 'd',
  label: 'D',
  kind: ActionPlanActionKind.advice,
);
const _actionE = ActionPlanAction(
  id: 'e',
  label: 'E',
  kind: ActionPlanActionKind.advice,
);

ActionPlanObjective _objectiveX({
  String id = 'objective-x',
  List<ActionPlanAction>? actions,
}) {
  return ActionPlanObjective(
    id: id,
    title: 'X',
    theme: 'x',
    actions: actions ?? const [_actionA, _actionB],
  );
}

ActionPlanObjective _objectiveY() {
  return const ActionPlanObjective(
    id: 'objective-y',
    title: 'Y',
    theme: 'y',
    actions: [_actionC, _actionD, _actionE],
  );
}

ActionPlan _plan({required List<ActionPlanObjective> objectives}) {
  return ActionPlan(id: 'plan', greeting: 'Salut', objectives: objectives);
}

Future<void> _stubGenerate(DioMock client, ActionPlan plan) async {
  when(() => client.post(any(), data: any(named: 'data'))).thenAnswer(
    (_) async => Response<dynamic>(
      requestOptions: RequestOptions(path: '/jeunes/userId/plan-action'),
      statusCode: 200,
      data: _toApiJson(plan),
    ),
  );
}

Map<String, dynamic> _toApiJson(ActionPlan plan) {
  return {
    'id': plan.id,
    'accroche': plan.greeting,
    'objectives': [
      for (final objective in plan.objectives)
        {
          'id': objective.id,
          'titre': objective.title,
          'theme': objective.theme,
          'actions': [
            for (final action in objective.actions)
              {
                'id': action.id,
                'libelle': action.label,
                'type': switch (action.kind) {
                  ActionPlanActionKind.link => 'LIEN',
                  ActionPlanActionKind.app => 'NAVIGATION',
                  ActionPlanActionKind.advice => 'CONSEIL',
                },
                'terminee': action.done,
              },
          ],
        },
    ],
  };
}
