import 'package:dio/dio.dart';
import 'package:pass_emploi_app/crashlytics/crashlytics.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';

class OrientationFavorisRepository {
  final Dio _httpClient;
  final Crashlytics? _crashlytics;

  OrientationFavorisRepository(this._httpClient, [this._crashlytics]);

  Future<List<PropositionMetier>?> get(String userId) async {
    final url = "/jeunes/$userId/orientation/favoris";
    try {
      final response = await _httpClient.get(url);
      final data = response.data;
      if (data is! Map<String, dynamic>) return null;
      return (data["metiers"] as List<dynamic>)
          .map((metier) => PropositionMetier.fromJson(metier as Map<String, dynamic>))
          .toList();
    } catch (e, stack) {
      _crashlytics?.recordNonNetworkExceptionUrl(e, stack, url);
      return null;
    }
  }

  Future<bool> retirer(String userId, String codeRome) async {
    final url = "/jeunes/$userId/orientation/favoris/$codeRome";
    try {
      await _httpClient.delete(url);
      return true;
    } catch (e, stack) {
      _crashlytics?.recordNonNetworkExceptionUrl(e, stack, url);
      return false;
    }
  }
}
