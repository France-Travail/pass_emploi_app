---
name: revue-technique
description: Relire une PR, une branche ou des modifications locales Flutter en lecture seule. Évaluer la conception, les tests et les risques de régression.
---

# Revue technique

Utilise [REVIEW.md](../../../REVIEW.md) pour l’analyse et la restitution. Pour une revue indépendante,
pars du ticket et des révisions à comparer. Forme ton avis avant de lire les conclusions d’une autre revue.

- Pour une PR, vérifie le dépôt et les deux SHA sur GitHub. Compare `git diff BASE...HEAD` avec les
  références constatées. Si le checkout diffère, lis les fichiers de la révision via `git show` ou le
  connecteur. Distingue les modifications locales, y compris les fichiers non suivis, si elles sont demandées.
- Choisis toi-même un parcours comparable et suis les règles modifiées de leur source à leur usage.
  Cherche un contre-exemple au comportement annoncé. Signale les écarts de conception établis
  même si les tests passent et qu’aucune régression n’est visible.
- Exécute les tests pertinents sur la bonne révision. Pour une reproduction supplémentaire, utilise un
  espace temporaire isolé avec les doubles du projet. Le code de la branche et les données de l’utilisateur
  restent intacts. Évite les appels réels à des comptes ou services.
- Si aucun défaut n’est établi, précise le périmètre vérifié et les risques résiduels.

Les corrections et l’envoi de commentaires GitHub relèvent de demandes distinctes.
