---
name: recette-accessibilite
description: Recetter un parcours Android de 1jeune1solution ou pass emploi en boîte noire avec TalkBack sur un émulateur dédié, relever des preuves ciblées RAAM et restaurer les réglages.
---

# Recette Android avec TalkBack

Pars du binaire de recette identifié, des parcours, profils et résultats attendus. En boîte noire,
reste sur les surfaces utilisateur. Écarte le code, les tests, les arbres de widgets, UIAutomator
et les hypothèses des développeurs. Si le build ou un profil manque, isole les scénarios bloqués.

Suis le [guide Bot](references/bot.md) pour piloter TalkBack. Utilise un AVD de recette disponible.
Ne transpose pas les autorisations de comptes, d’installation ou de suppression d’un précédent ticket.
Prépare des données fictives. Suspends la collecte pendant l’authentification et sur les données personnelles.

- Parcours l’écran par balayages avant puis arrière, active les commandes au double appui et vérifie
  le retour. Note les arrêts, libellés, rôles, états, regroupements et l’accès aux actions hors écran.
- À chaque transition, relève la destination du focus, les messages d’erreur et de chargement, les
  annonces manquantes, répétées ou interrompues. Vérifie aussi une réponse rapide et un retour en arrière
  lorsque ces cas sont accessibles.
- Contrôle la mise en page sur petit écran avec le texte à 200 %, clavier ouvert si pertinent, puis
  en paysage. Distingue les essais TalkBack, clavier matériel et toucher direct.
- Utilise la grille RAAM fournie pour le ticket. Consulte l’[audit Android](../../../docs/accessibilite/audit-raam-android-talkback-2026-10-14.md)
  comme exemple de méthode si son contenu est compatible avec l’indépendance demandée.

Rétablis les paramètres même en cas d’échec. Remets un [rapport](references/rapport.md) avec les
preuves, limites et résultats de contre-recette. Une observation Android ne couvre pas VoiceOver
et une recette ciblée ne certifie pas la conformité globale.
