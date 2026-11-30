import 'package:equatable/equatable.dart';

/// Places et inscrits, en présentiel et à distance, tels que France Travail les donne.
class EvenementEmploiPlaces extends Equatable {
  final int totalPresentiel;
  final int inscritsPresentiel;
  final int totalDistance;
  final int inscritsDistance;

  const EvenementEmploiPlaces({
    required this.totalPresentiel,
    required this.inscritsPresentiel,
    required this.totalDistance,
    required this.inscritsDistance,
  });

  // Notre API recopie les noms de France Travail avec une coquille : « Distancel ».
  static EvenementEmploiPlaces? fromJson(dynamic json) {
    final totalPresentiel = _entier(json['nombrePlacesTotalPresentiel']);
    final totalDistance = _entier(json['nombrePlacesTotalDistancel'] ?? json['nombrePlacesTotalDistance']);
    if (totalPresentiel == null && totalDistance == null) return null;
    return EvenementEmploiPlaces(
      totalPresentiel: totalPresentiel ?? 0,
      inscritsPresentiel: _entier(json['nombreInscritsPresentiel']) ?? 0,
      totalDistance: totalDistance ?? 0,
      inscritsDistance: _entier(json['nombreInscritsDistancel'] ?? json['nombreInscritsDistance']) ?? 0,
    );
  }

  int get restantesPresentiel => (totalPresentiel - inscritsPresentiel).clamp(0, totalPresentiel);

  int get restantesDistance => (totalDistance - inscritsDistance).clamp(0, totalDistance);

  bool get sansLimite => totalPresentiel == 0 && totalDistance == 0;

  bool get complet => !sansLimite && restantesPresentiel == 0 && restantesDistance == 0;

  int get restantes => restantesPresentiel + restantesDistance;

  @override
  List<Object?> get props => [totalPresentiel, inscritsPresentiel, totalDistance, inscritsDistance];
}

int? _entier(dynamic valeur) => valeur is num ? valeur.toInt() : null;
