---
name: analyse-figma
description: Analyser des maquettes Figma pour préparer une US Flutter du projet 1J1S ou pass emploi. Produire les écarts, états, variantes et arbitrages DSFR ou RAAM utiles au développement et à la recette.
---

# Relier les maquettes au parcours

Utilise le connecteur Figma et le workflow design-to-code disponible pour lire les nœuds ciblés.
Avec une page entière, commence par l’inventaire puis récupère le contexte et la capture des seules
frames concernées. Garde leurs liens et dimensions. Si le lien est inaccessible, exploite les captures
fournies et indique les états invérifiables.

- Repère les variantes, composants et propriétés partagés, les contraintes de redimensionnement,
  les zones défilantes et les différences entre écrans actuels, cibles et prototypes. Les arbitrages
  explicites de l’utilisateur précisent la référence à suivre en cas d’incohérence.
- Vérifie les équivalents dans Flutter DSFR, les widgets du projet et les ressources centralisées.
  Identifie les assets à exporter, les éléments décoratifs à exclure de la lecture et les informations
  qu’une illustration doit communiquer. Préserve les textes dynamiques et les pluriels.
- Pour chaque action, distingue l’intention du libellé, la validation réelle, la navigation et le suivi.
  Un badge visuel ne suffit pas à définir une nouvelle obligation métier.
- Anticipe petit écran, texte à 200 %, thème pris en charge, clavier et focus après une transition.
  Documente les adaptations d’accessibilité à confronter à la maquette.

Livre une synthèse par écran avec référence, profil et état, composant réutilisable, écart attendu,
critère de recette et décision produit éventuelle. Distingue faits observés et hypothèses.
Pour une demande d’analyse seule, conserve le dépôt et la maquette intacts.
