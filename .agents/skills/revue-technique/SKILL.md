---
name: revue-technique
description: Relire une PR, une branche ou des modifications locales Flutter de ce dépôt, chercher des contre-exemples et évaluer conception, tests et régressions. Revue en lecture seule par défaut.
---

# Revue technique

Applique [REVIEW.md](../../../REVIEW.md) et les conventions du projet. Pour une revue indépendante,
pars du ticket, de la base et de la tête, sans lire les conclusions d’une précédente revue avant ta propre analyse.

- Pour une PR, vérifie le dépôt et les deux SHA sur GitHub. Compare `git diff BASE...HEAD` avec les
  références constatées. Si le checkout diffère, lis les fichiers de la révision via `git show` ou le
  connecteur. Distingue les modifications locales, y compris les fichiers non suivis, si elles sont demandées.
- Lis les classes modifiées en entier, leurs appelants et les tests associés. Cherche un exemple qui
  invaliderait le comportement annoncé. Appuie ta conclusion sur le diff, un test ou une trace reproductible.
- Évalue la conception même si les tests passent. Choisis toi-même un parcours comparable et suis
  les règles modifiées de leur source à leur usage. Pour une interface, applique les questions de
  présentation de REVIEW.md aux widgets et à leurs appelants. Vérifie la réutilisation, la simplicité
  et le niveau des tests. Signale tout écart architectural établi, même sans régression observable.
- Exécute les tests pertinents sur la bonne révision. Pour une reproduction supplémentaire, utilise un
  espace temporaire isolé avec les doubles du projet. Le code de la branche et les données de l’utilisateur
  restent intacts. Évite les appels réels à des comptes ou services.
- Livre les constats hiérarchisés au demandeur. Précise ce qui reste hypothétique et les contrôles omis.
  Si aucun défaut n’est établi, donne le périmètre et les risques résiduels.

Les corrections et l’envoi de commentaires GitHub relèvent de demandes distinctes.
