---
name: develop-us
description: Développer ou orchestrer une US mobile 1jeune1solution ou pass emploi, du cadrage à la livraison demandée, même pour une seule variante.
---

# Développer une US mobile

## Cadrer la livraison

Si le ticket est fourni par lien, vérifie que tu peux lire ses critères. Rattache chaque critère
à un résultat observable.
Pour les interfaces, utilise [$analyse-figma](../analyse-figma/SKILL.md) si des maquettes sont fournies.

Repère les décisions qui changent le résultat. Selon le ticket, distingue CEJ et BRSA, profils,
première visite et reprise, durée de vie des données, règles métier et présentation, suivi et plateformes.
Regroupe les questions restantes, propose un choix par défaut et respecte une demande de cadrage préalable.
Pour un détail réversible, explicite ton hypothèse et avance.

## Organiser le travail

Applique les [règles de conception du projet](../../../AGENTS.md#conception-et-revue).
Pour un parcours transversal, définis les responsabilités et les contrats communs avant de coder.

- Pour une petite correction, garde un seul intervenant.
- Si l’utilisateur demande une orchestration par agents, respecte le rôle confié et délègue les lots
  indépendants. Transmets à chaque agent le parcours de référence, ses responsabilités, ses fichiers,
  les critères de réussite et les comportements à préserver. Garde un responsable par fichier partagé
  et un seul pilote à la fois sur un même émulateur.
- Si tu travailles seul, sépare développement et relecture. Qualifie cette dernière d’auto-revue.
  Une recette indépendante requiert un contexte vierge et le binaire correspondant au code livré.

## Vérifier et livrer

Applique les [vérifications du projet](../../../AGENTS.md#vérification) et choisis les recettes
selon les risques du ticket.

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
