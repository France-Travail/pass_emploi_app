# Revue technique d’un ticket mobile

Lis le besoin et les contraintes de [conception du projet](AGENTS.md). Compare la révision livrée à
sa base réelle. Lis chaque classe touchée dans son ensemble et remonte jusqu’aux appelants et aux tests
qui exercent la règle. Sélectionne les questions pertinentes pour ce changement.

## Points de décision

| Zone | Contre-exemple à chercher |
|---|---|
| Responsabilités | Si cette règle change seule, combien de couches ou d’écrans faut-il modifier ? Une méthode nommée ou une règle partagée supprimerait-elle une duplication réelle ? |
| Architecture | Sur un parcours comparable, qui prend cette décision ? Le diff respecte-t-il la [répartition des responsabilités](CONTRIBUTING.md#répartition-des-responsabilités) et réutilise-t-il les règles existantes ? |
| Présentation | Suivre une donnée du modèle au rendu, y compris dans les callbacks et méthodes privées. Si deux valeurs sont présentes ou si une manque, qui choisit le contenu affiché ou annoncé ? Quel test vérifie ce choix sans construire le widget ? |
| Redux | Le widget décide-t-il de droits ou d’effets de bord à partir de l’état brut ? Le ViewModel parent peut-il déjà fournir les valeurs et actions nécessaires ? |
| Lisibilité | Quelle contrainte durable disparaîtrait avec ce commentaire ? Peut-on supprimer une condition, un paramètre ou une abstraction sans perdre de comportement ? |
| Variante et profil | Que se passe-t-il sur l’autre marque, en démo, à la première connexion et à la reprise ? Les droits et le wording reposent-ils sur la même règle métier ? |
| Redux et persistance | Une réponse de A arrive après la connexion de B, y compris en erreur. Examiner les écritures **avant** le dispatch, les clés, la déconnexion et le redémarrage. |
| Temps et erreurs | Une réponse immédiate, une seconde action ou une écriture en échec laisse-t-elle l’interface bloquée ou les données incohérentes ? |
| Interface et RAAM | Que lit-on après un changement d’étape, un échec ou la disparition du contrôle actif ? À 200 %, l’action finale reste-t-elle atteignable ? |
| Suivi | Une reconstruction, un retour ou une relance double-t-il un événement ? Vérifier l’[ADR](docs/decisions/ADR-001-tracking-par-composition-de-widget.md) pour le suivi des pages. |
| Tests | Quel test échouerait si la règle était inversée ? Un double à valeur constante, une attente forcée ou une assertion trop tôt masque-t-il la régression ? |

## Restitution

Priorise les constats selon leur impact. Pour chacun, donne le fichier et la ligne de la révision,
le scénario, l’attendu, le résultat, la preuve et la plus petite correction utile. En cas de régression,
propose un test qui échouerait avant correction. Pour un écart de conception à comportement
constant, cite la convention, la décision mal placée et le test qui préserverait le comportement.
Distingue défaut reproduit, risque à confirmer et amélioration
de conception. Attribue au diff uniquement ce qu’il introduit ou aggrave.

Conclue par une recommandation motivée, les vérifications effectuées et les limites. Signale à part
les dettes préexistantes sans lien direct. En contre-revue, vérifie le nouveau SHA, le scénario
initial et les effets sur les contrats voisins.
