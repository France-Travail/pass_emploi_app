---
name: develop-us
description: Prendre en charge un ticket fonctionnel 1jeune1solution ou pass emploi, du cadrage à la livraison demandée. Utiliser pour une US complète ou une orchestration, y compris si le ticket se limite à une variante.
---

# Développer une US mobile

## Cadrer la livraison

Lis le besoin, [AGENTS.md](../../../AGENTS.md) et les conventions pertinentes. Si un ticket
est fourni par lien, vérifie que tu peux lire ses critères. Rattache chaque critère à un résultat observable.
Pour les interfaces, utilise [$analyse-figma](../analyse-figma/SKILL.md) si des maquettes sont fournies.

Repère les décisions qui changent le résultat. Selon le ticket, distingue CEJ et BRSA, profils,
première visite et reprise, durée de vie des données, règles métier et présentation, suivi et plateformes.
Regroupe les questions restantes, propose un choix par défaut et respecte une demande de cadrage préalable.
Pour un détail réversible, explicite ton hypothèse et avance.

## Concevoir avant de coder

Suis un cas comparable du dépôt jusqu’à ses tests. Pour chaque règle nouvelle ou modifiée,
identifie la [couche responsable](../../../CONTRIBUTING.md#répartition-des-responsabilités),
les éléments réutilisables et le test qui détecterait une inversion de la règle.
Même pour une retouche graphique, distingue le choix du contenu de sa mise en page.
En cas de délégation, transmets la référence et les responsabilités aux agents de développement.

## Organiser le travail

- Sur une petite correction, garde un seul intervenant. Pour un parcours transversal, répartis les
  responsabilités et définis les contrats communs avant les modifications. Vérifie que le changement
  s'intègre sans ajouter une responsabilité étrangère à une classe existante.
- Si l’utilisateur demande une orchestration par agents, délègue les lots indépendants avec leurs critères,
  leurs fichiers et les comportements à préserver. Garde un responsable par fichier partagé et un seul
  pilote à la fois sur un même émulateur. Respecte le rôle que l’utilisateur te donne.
- Si tu travailles seul, sépare développement et relecture. Qualifie cette dernière d’auto-revue.
  Une recette indépendante requiert un contexte vierge et le binaire correspondant au code livré.

## Vérifier et livrer

Lance `./scripts/check.sh` avec les chemins utiles, puis adapte les contrôles au risque selon
[CONTRIBUTING.md](../../../CONTRIBUTING.md). Un changement de logique partagée mérite aussi un scénario
de non-régression sur l’autre variante.

| Besoin | Ressource | Entrées minimales |
|---|---|---|
| Conception ou comportement à risque | [$revue-technique](../revue-technique/SKILL.md) | Base, commit, besoin, invariants |
| Écrans modifiés | [$recette-visuelle](../recette-visuelle/SKILL.md) | Build, références, écarts acceptés |
| Parcours, annonces ou focus Android | [$recette-accessibilite](../recette-accessibilite/SKILL.md) | Build, AVD, parcours et profils de recette |

Pour une recette externe, transmets uniquement les entrées utiles, sans sources ni hypothèses de correction.
Recoupe les constats et ajoute un test discriminant quand c’est possible. Rejoue sur le nouveau build
les scénarios touchés, en indiquant ceux vérifiés uniquement sur une version antérieure.

Avant livraison, l’orchestrateur relit lui-même le diff consolidé, y compris après les corrections.
Compare la répartition des responsabilités au parcours de référence, recherche les doublons entre
lots et les abstractions superflues. Résous ou signale les écarts qui subsistent.

Respecte la livraison convenue. Si une PR est demandée, prépare-la en brouillon sauf indication contraire.
Résume les comportements, choix, commandes et résultats, preuves partageables et limites.
Une demande de développement seule ne vaut pas autorisation de publier, fusionner ou déployer.
Si un obstacle récurrent mérite un test, une modification de skill ou une décision d’architecture, signale-le.
