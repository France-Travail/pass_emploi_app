import 'package:dio/dio.dart';
import 'package:pass_emploi_app/crashlytics/crashlytics.dart';
import 'package:pass_emploi_app/models/orientation/orientation_question.dart';

class OrientationQuestionsRepository {
  final Dio _httpClient;
  final Crashlytics? _crashlytics;

  OrientationQuestionsRepository(this._httpClient, [this._crashlytics]);

  Future<List<OrientationQuestion>?> get() async {
    const url = "/referentiels/orientation/questions";
    try {
      final response = await _httpClient.get(url);
      final questions = (response.data as List).map(OrientationQuestion.fromJson).toList();
      return questions.isEmpty ? null : questions;
    } catch (e, stack) {
      _crashlytics?.recordNonNetworkExceptionUrl(e, stack, url);
    }
    return null;
  }
}
