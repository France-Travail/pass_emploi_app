import 'package:dio/dio.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi.dart';
import 'package:pass_emploi_app/poc_evenements/filtres_poc_evenements.dart';

/// Recherche des événements à distance de toute la France, pour l'onglet « À distance » du POC.
/// Même route que la recherche par ville, sans code postal : notre API l'exige encore, d'où l'onglet réservé
/// au mode démo, où l'intercepteur de démo répond sans réseau.
class PocEvenementsClient {
  PocEvenementsClient._();

  static final instance = PocEvenementsClient._();

  static const _limite = 50;

  late Dio _dio;

  void utiliser(Dio dio) => _dio = dio;

  Future<PocEvenementsADistance> rechercherADistance(PocFiltresADistance filtres) async {
    final response = await _dio.get<dynamic>(
      '/evenements-emploi',
      queryParameters: {
        'perimetre': 'france',
        'modalite': 'ADIST',
        'page': '1',
        'limit': '$_limite',
        ...filtres.parametres(),
      },
    );
    final data = response.data as Map<String, dynamic>;
    final evenements = (data['results'] as List)
        .map((evenement) => JsonEvenementEmploi.fromJson(evenement).toEvenementEmploi())
        .toList();
    final total = ((data['pagination'] as Map?)?['total'] as num?)?.toInt() ?? evenements.length;
    return PocEvenementsADistance(evenements: evenements, total: total);
  }
}

class PocEvenementsADistance {
  final List<EvenementEmploi> evenements;
  final int total;

  PocEvenementsADistance({required this.evenements, required this.total});
}
