import 'package:dio/dio.dart';
import 'package:pass_emploi_app/crashlytics/crashlytics.dart';
import 'package:pass_emploi_app/models/orientation/orientation_question.dart';

class OrientationQuestionsRepository {
  final Dio _httpClient;
  final Crashlytics? _crashlytics;

  OrientationQuestionsRepository(this._httpClient, [this._crashlytics]);

  Future<OrientationQuestionnaire?> get() async {
    const url = "/referentiels/orientation/questions";
    try {
      final response = await _httpClient.get(url);
      final questionnaire = OrientationQuestionnaire.fromJson(response.data);
      return questionnaire.questions.isEmpty ? null : questionnaire;
    } catch (e, stack) {
      _crashlytics?.recordNonNetworkExceptionUrl(e, stack, url);
    }
    return null;
  }
}
