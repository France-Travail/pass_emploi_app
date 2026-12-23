# Travailler sur 1jeune1solution et pass emploi

Les conventions de code, de test et de Git sont dans [CONTRIBUTING.md](CONTRIBUTING.md).
Pour le suivi des écrans, consulte l’[ADR sur le tracking](docs/decisions/ADR-001-tracking-par-composition-de-widget.md).

## Conception et revue

- Avant de coder, compare le changement à un parcours voisin et à ses tests pour repérer les
  règles et composants réutilisables. Cette comparaison est inutile pour une simple coquille.
- Respecte la [répartition des responsabilités](CONTRIBUTING.md#répartition-des-responsabilités).
  Même pour une retouche graphique, distingue le choix du contenu de sa mise en page.
  Justifie tout écart par une contrainte du ticket.
- Relis la classe concernée dans son ensemble. Avant d’ajouter une condition à une méthode déjà complexe,
  identifie la règle qui change et donne-lui un nom. Si elle peut évoluer indépendamment du reste de la
  classe, cherche où l’isoler. Une méthode privée suffit souvent.
- Tu peux refactorer le code qui complique directement la tâche. Si le comportement à préserver est mal
  couvert, écris d’abord un test qui le décrit. Quand cela facilite la revue, sépare le refactoring et
  le changement fonctionnel en deux commits. Signale séparément les dettes hors périmètre.
- Réserve les commentaires aux contraintes durables difficiles à déduire du code. Si un commentaire
  décrit ce que fait un bloc, cherche un nom plus clair. Explique les arbitrages propres au ticket dans la PR.

## Comportements à préserver

- Si tu modifies du code partagé, vérifie un scénario sur chaque variante (`cej` pour 1jeune1solution,
  `brsa` pour pass emploi). Si une seule application est ciblée, l’autre doit conserver son comportement.
- Si une opération asynchrone écrit des données liées à un profil, teste le cas où l’utilisateur change
  de compte avant la réponse. Vérifie l’état Redux et les données persistées.
- Pour une interface, privilégie l’accessibilité RAAM en cas de conflit avec la maquette. Vérifie le
  parcours sur petit écran avec le texte à 200 %, l’ordre du focus et les annonces lors des changements
  d’état. L’[audit Android](docs/accessibilite/audit-raam-android-talkback-2026-10-14.md) décrit des cas concrets.

## Vérification

Pour chaque règle ajoutée ou modifiée, quel test échouerait si elle était supprimée ou inversée ?
Ajoute les cas manquants au niveau où le comportement est observable.

Pour une modification Dart, lance `./scripts/check.sh` avec les chemins des tests concernés.
Corrige les échecs dus à tes changements et relance les contrôles concernés. Signale à part
les échecs préexistants.
Les [modes de vérification](CONTRIBUTING.md#vérifier-ses-changements) précisent la sélection automatique,
la couverture et les builds de staging. Pour une revue technique, utilise [REVIEW.md](REVIEW.md).

En fin de tâche, indique les comportements vérifiés et les limites de la vérification. Pour l’accessibilité,
distingue les tests de sémantique Flutter des parcours réellement effectués avec TalkBack ou VoiceOver.
