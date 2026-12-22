---
name: recette-visuelle
description: Comparer visuellement des écrans de 1jeune1solution ou pass emploi aux références Figma sur une application exécutée. Vérifier la mise en page responsive et les écarts sur plusieurs configurations.
---

# Recette visuelle sur binaire

Identifie le build, la variante, le profil, l’état des données et la frame de référence. Utilise
les maquettes ou captures et les décisions produit fournies. Pour une recette externe, travaille
uniquement depuis l’interface et ces références.

1. Reproduis l’état de la frame à une taille et une échelle de texte comparables. Sur Android,
   le [guide Bot](../recette-accessibilite/references/bot.md) permet de capturer le rendu et de rétablir
   les paramètres. Pour la comparaison graphique, désactive TalkBack temporairement sur l’AVD de recette
   si autorisé, afin d’éviter la bannière et le cadre de focus.
2. Compare les dimensions en unités logiques (pixels Android × 160 / densité en dpi), en tenant compte
   des barres système. Examine hiérarchie, styles, couleurs, assets, alignements, retours à la ligne,
   zones tactiles et partie visible avant défilement.
3. Vérifie une petite largeur, du texte à 200 % et le paysage. Pour les compositions superposées,
   teste aussi une taille intermédiaire et redimensionne dans les deux sens. Contrôle les ancrages
   entre éléments, les débordements, le défilement et l’accès à la dernière action.
4. Si le composant est partagé, compare à périmètre égal l’autre variante, ou précise la limite.
   Rejoue les écarts corrigés sur le build final.

Utilise le [modèle de rapport](../recette-accessibilite/references/rapport.md). Pour chaque écart,
lie la référence et la capture, précise la configuration et distingue anomalie, adaptation
d’accessibilité validée et arbitrage à confirmer. Sans rendu réel, limite la conclusion à
l’analyse des références disponibles. Une capture seule ne valide ni le focus ni les annonces.
