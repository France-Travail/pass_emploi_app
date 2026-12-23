import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/crashlytics/crashlytics.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';

enum DecisionDelivery { sent, toRetry, rejected }

class DecisionResponse extends Equatable {
  final DecisionDelivery delivery;
  final List<PropositionMetier>? metiersRetenus;

  const DecisionResponse({required this.delivery, this.metiersRetenus});

  @override
  List<Object?> get props => [delivery, metiersRetenus];
}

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

  Future<DecisionResponse> decide(
    String userId, {
    required String idExploration,
    required String idProposition,
    required DecisionProposition decision,
  }) async {
    final url = "/jeunes/$userId/orientation/explorations/$idExploration/propositions/$idProposition";
    final Response<dynamic> response;
    try {
      response = await _httpClient.put(url, data: {"decision": decision.value});
    } catch (e, stack) {
      _crashlytics?.recordNonNetworkExceptionUrl(e, stack, url);
      final status = e is DioException ? e.response?.statusCode : null;
      final delivery = _isRefusedByApi(status) ? DecisionDelivery.rejected : DecisionDelivery.toRetry;
      return DecisionResponse(delivery: delivery);
    }
    return DecisionResponse(delivery: DecisionDelivery.sent, metiersRetenus: _metiersRetenus(response.data, url));
  }

  List<PropositionMetier>? _metiersRetenus(dynamic data, String url) {
    try {
      final resultat = data is Map<String, dynamic> ? data["resultat"] : null;
      if (resultat is! Map<String, dynamic>) return null;
      return (resultat["metiers"] as List<dynamic>? ?? [])
          .map((metier) => PropositionMetier.fromJson(metier as Map<String, dynamic>))
          .toList();
    } catch (e, stack) {
      _crashlytics?.recordNonNetworkExceptionUrl(e, stack, url);
      return null;
    }
  }

  static bool _isRefusedByApi(int? status) {
    if (status == null) return false;
    final isClientError = status >= 400 && status < 500;
    return isClientError && status != 408 && status != 429;
  }
}
