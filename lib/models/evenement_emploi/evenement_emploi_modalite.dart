enum EvenementEmploiModalite {
  enPhysique,
  aDistance;

  // France Travail écrit « à distance » avec un accent ; les anciens jeux de données, « a distance ».
  static EvenementEmploiModalite? from(String value) {
    return switch (value.trim().toLowerCase().replaceAll('à', 'a').replaceAll('é', 'e')) {
      'en physique' || 'en presentiel' || 'presentiel' => EvenementEmploiModalite.enPhysique,
      'a distance' || 'en ligne' => EvenementEmploiModalite.aDistance,
      _ => null,
    };
  }
}

extension EvenementEmploiModalites on List<EvenementEmploiModalite> {
  bool get estEnLigneSeulement => contains(EvenementEmploiModalite.aDistance) && !contains(EvenementEmploiModalite.enPhysique);

  bool get estHybride => contains(EvenementEmploiModalite.aDistance) && contains(EvenementEmploiModalite.enPhysique);
}
