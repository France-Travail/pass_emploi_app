import 'package:dio/dio.dart';
import 'package:pass_emploi_app/crashlytics/crashlytics.dart';

class AutoInscriptionRepository {
  final Dio _httpClient;
  final Crashlytics? _crashlytics;

  AutoInscriptionRepository(this._httpClient, [this._crashlytics]);

  Future<AutoInscriptionResult> inscrire(String userId, String eventId) async {
    final url = "/jeunes/milo/$userId/sessions/$eventId/inscrire";
    try {
      await _httpClient.post(url);
      return AutoInscriptionSuccess();
    } catch (e, stack) {
      if (e is DioException) {
        final data = e.response?.data;
        if (data is Map) {
          switch (data["code"]) {
            case "NOMBRE_PLACE_INSUFFISANT":
              return AutoInscriptionNombrePlacesInsuffisantes();
            case "CONFLIT_HORAIRE":
              return AutoInscriptionConflitHoraire.fromJson(eventId, data["evenement"]);
          }
        }
        if (e.response?.statusCode == 422) return AutoInscriptionConseillerInactif();
      }

      _crashlytics?.recordNonNetworkExceptionUrl(e, stack, url);
    }
    return AutoInscriptionGenericError();
  }
}

sealed class AutoInscriptionResult {
  bool get isSuccess => this is AutoInscriptionSuccess;
}

class AutoInscriptionSuccess extends AutoInscriptionResult {}

sealed class AutoInscriptionError extends AutoInscriptionResult {}

class AutoInscriptionNombrePlacesInsuffisantes extends AutoInscriptionError {}

class AutoInscriptionConseillerInactif extends AutoInscriptionError {}

class AutoInscriptionConflitHoraire extends AutoInscriptionError {
  final String sessionId;
  final EvenementEnConflit? evenement;

  AutoInscriptionConflitHoraire({required this.sessionId, this.evenement});

  factory AutoInscriptionConflitHoraire.fromJson(String sessionId, dynamic json) {
    return AutoInscriptionConflitHoraire(sessionId: sessionId, evenement: EvenementEnConflit.fromJson(json));
  }
}

class EvenementEnConflit {
  final String titre;
  final DateTime debut;
  final DateTime fin;

  EvenementEnConflit({required this.titre, required this.debut, required this.fin});

  static EvenementEnConflit? fromJson(dynamic json) {
    if (json is! Map) return null;
    final titre = json["titre"];
    final debut = DateTime.tryParse(json["dateHeureDebut"]?.toString() ?? "");
    final fin = DateTime.tryParse(json["dateHeureFin"]?.toString() ?? "");
    if (titre is! String || debut == null || fin == null) return null;
    return EvenementEnConflit(titre: titre, debut: debut.toLocal(), fin: fin.toLocal());
  }
}

class AutoInscriptionGenericError extends AutoInscriptionError {}
