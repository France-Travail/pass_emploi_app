import 'package:dio/dio.dart';
import 'package:pass_emploi_app/crashlytics/crashlytics.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';

enum DecisionDelivery { sent, toRetry, rejected }

class OrientationExplorationRepository {
  final Dio _httpClient;
  final Crashlytics? _crashlytics;

  OrientationExplorationRepository(this._httpClient, [this._crashlytics]);

  Future<OrientationExploration?> create(String userId, List<String> codesCentreInteret) async {
    final url = "/jeunes/$userId/orientation/explorations";
    try {
      final response = await _httpClient.post(url, data: {"codesCentreInteret": codesCentreInteret});
      final data = response.data;
      if (data is! Map<String, dynamic>) return null;
      return OrientationExploration.fromJson(data);
    } catch (e, stack) {
      _crashlytics?.recordNonNetworkExceptionUrl(e, stack, url);
      return null;
    }
  }

  Future<DecisionDelivery> decide(
    String userId, {
    required String idExploration,
    required String idProposition,
    required DecisionProposition decision,
  }) async {
    final url = "/jeunes/$userId/orientation/explorations/$idExploration/propositions/$idProposition";
    try {
      await _httpClient.put(url, data: {"decision": decision.value});
      return DecisionDelivery.sent;
    } catch (e, stack) {
      _crashlytics?.recordNonNetworkExceptionUrl(e, stack, url);
      final status = e is DioException ? e.response?.statusCode : null;
      return _isRefusedByApi(status) ? DecisionDelivery.rejected : DecisionDelivery.toRetry;
    }
  }

  static bool _isRefusedByApi(int? status) {
    if (status == null) return false;
    final isClientError = status >= 400 && status < 500;
    return isClientError && status != 408 && status != 429;
  }
}
