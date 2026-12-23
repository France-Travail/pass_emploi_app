import 'package:flutter/painting.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';

abstract final class OrientationCentreInteretVisuel {
  static ({String? emoji, Color fond}) of(String? codeCentreInteret) => switch (codeCentreInteret) {
    '1' => (emoji: '🧱', fond: DsfrColors.brownCaramel950),
    '2' => (emoji: '👔', fond: DsfrColors.brownCafeCreme950),
    '3' => (emoji: '🛒', fond: DsfrColors.yellowTournesol950),
    '4' => (emoji: '👋', fond: DsfrColors.greenEmeraude950),
    '5' => (emoji: '🏛️', fond: DsfrColors.blueEcume950),
    '6' => (emoji: '🧩', fond: DsfrColors.pinkMacaron950),
    '7' => (emoji: '✏️', fond: DsfrColors.greenTilleulVerveine950),
    '8' => (emoji: '💬', fond: DsfrColors.greenArchipel950),
    '9' => (emoji: '🌳', fond: DsfrColors.greenMenthe975),
    '10' => (emoji: '🔭', fond: DsfrColors.blueCumulus950),
    '11' => (emoji: '⚖️', fond: DsfrColors.beigeGrisGalet950),
    '12' => (emoji: '📝', fond: DsfrColors.brownOpera950),
    '13' => (emoji: '🏃', fond: DsfrColors.greenBourgeon950),
    '14' => (emoji: '🔨', fond: DsfrColors.brownCaramel950),
    '15' => (emoji: '🧮', fond: DsfrColors.blueEcume950),
    '16' => (emoji: '✈️', fond: DsfrColors.greenArchipel950),
    '17' => (emoji: '🐶', fond: DsfrColors.purpleGlycine950),
    '18' => (emoji: '📋', fond: DsfrColors.blueFrance950),
    '19' => (emoji: '🚗', fond: DsfrColors.orangeTerreBattue950),
    '20' => (emoji: '🌱', fond: DsfrColors.greenBourgeon950),
    '21' => (emoji: '🧸', fond: DsfrColors.pinkTuile950),
    '22' => (emoji: '🤗', fond: DsfrColors.pinkMacaron950),
    '23' => (emoji: '🚑', fond: DsfrColors.redMarianne950),
    '24' => (emoji: '📚', fond: DsfrColors.blueCumulus950),
    '25' => (emoji: '🎢', fond: DsfrColors.orangeTerreBattue950),
    '26' => (emoji: '🎭', fond: DsfrColors.purpleGlycine925),
    '27' => (emoji: '🍳', fond: DsfrColors.yellowMoutarde950),
    '28' => (emoji: '🌍', fond: DsfrColors.greenEmeraude950),
    '29' => (emoji: '💻', fond: DsfrColors.blueEcume950),
    '30' => (emoji: '🎨', fond: DsfrColors.pinkMacaron950),
    _ => (emoji: null, fond: DsfrColors.blueCumulus950),
  };
}
