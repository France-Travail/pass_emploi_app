import 'package:dio/dio.dart';
import 'package:pass_emploi_app/crashlytics/crashlytics.dart';
import 'package:pass_emploi_app/models/orientation/exploration_orientation.dart';

class OrientationExplorationRepository {
  final Dio _httpClient;
  final Crashlytics? _crashlytics;

  OrientationExplorationRepository(this._httpClient, [this._crashlytics]);

  Future<ExplorationOrientation?> creer(String userId, List<String> codesCentreInteret) async {
    final url = "/jeunes/$userId/orientation/explorations";
    try {
      final response = await _httpClient.post(url, data: {"codesCentreInteret": codesCentreInteret});
      final data = response.data;
      if (data is! Map<String, dynamic>) return null;
      return ExplorationOrientation.fromJson(data);
    } catch (e, stack) {
      _crashlytics?.recordNonNetworkExceptionUrl(e, stack, url);
      return null;
    }
  }

  Future<bool> decider(
    String userId, {
    required String idExploration,
    required String idProposition,
    required DecisionProposition decision,
  }) async {
    final url = "/jeunes/$userId/orientation/explorations/$idExploration/propositions/$idProposition";
    try {
      await _httpClient.put(url, data: {"decision": decision.value});
      return true;
    } catch (e, stack) {
      _crashlytics?.recordNonNetworkExceptionUrl(e, stack, url);
      return false;
    }
  }
}
