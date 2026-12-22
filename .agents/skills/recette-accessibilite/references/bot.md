# Piloter un émulateur Android dédié

Utiliser Python 3.8 ou plus récent et les outils Android SDK avec `adb` dans le PATH.
Depuis la racine du dépôt, relever le numéro de série et vérifier le nom de l’AVD.
La commande refuse les appareils physiques et les noms différents de celui attendu.

```bash
adb devices -l
bot=.agents/skills/recette-accessibilite/scripts/bot.py
export ANDROID_SERIAL=emulator-5554
python3 "$bot" status
```

Le nom attendu est `Bot`. Pour un autre AVD de recette autorisé, passer `--avd NOM` avant chaque
sous-commande. Vérifier la disponibilité de l’appareil, la langue, la version de TalkBack et le build
de staging ciblé. Si TalkBack manque, l’installation d’Android Accessibility Suite via le Play Store
dépend de l’autorisation donnée pour cet appareil.

## Préparer puis restaurer

`start` crée une sauvegarde temporaire exclusive des cinq réglages utilisés. Garder le même utilisateur,
le même répertoire temporaire, le même AVD et le même numéro de série jusqu’à la restauration.
Une sauvegarde existante peut signaler une recette active. Identifier son propriétaire avant toute reprise.

```bash
python3 "$bot" start
python3 "$bot" set --talkback on --scale 100 --orientation portrait
python3 "$bot" status
```

Sur Android, activer si nécessaire « Afficher la sortie vocale » dans les paramètres développeur
de TalkBack. Noter sa valeur initiale et la remettre manuellement après le test. La bannière montre
le texte envoyé à la synthèse. Elle ne prouve ni l’audibilité ni la lecture jusqu’au bout.
Ne pas collecter de journaux vocaux lors d’une connexion. L’outil ne change ni langue, ni volume,
ni configuration interne de TalkBack, ni données d’application.

## Gestes et preuves

Depuis un écran avec données fictives, attendre le démarrage du service. Lire le cadre de focus et
la bannière sur la capture. L’émulateur doit accepter `adb emu event mouse` et signaler TalkBack
dans les services liés. En cas de doute, utiliser les gestes manuels de l’émulateur.

```bash
preuves=$(mktemp -d)
python3 "$bot" next
python3 "$bot" shot "$preuves/01-suivant.png"
python3 "$bot" previous
python3 "$bot" shot "$preuves/02-precedent.png"
```

Après vérification de la cible, `python3 "$bot" activate` effectue un double appui.
Les gestes passent par la console de l’AVD. Une commande réussie indique l’envoi du geste.
Vérifier l’effet réel à chaque étape. Pour le clavier et le toucher direct, utiliser
`python3 "$bot" set --talkback off` et préciser le mode dans le rapport.

```bash
python3 "$bot" set --scale 200 --orientation portrait
python3 "$bot" set --orientation landscape
```

Vérifier la rotation effective de l’application. Une police à 200 % et une petite fenêtre sont deux
conditions distinctes. Si la taille cible est indisponible, documenter la largeur observée.

## Fin de session, même après interruption

```bash
python3 "$bot" restore
python3 "$bot" status
```

Pour une séquence automatisée, dans un même script Bash, immédiatement après un `start` réussi,
installer `trap 'python3 "$bot" restore' EXIT` et laisser ce piège faire la restauration.
En cas de perte de connexion, retrouver le même AVD puis reprendre à `restore`. La sauvegarde
reste disponible tant que la relecture des cinq paramètres échoue. Signaler toute différence.
Conserver uniquement les preuves utiles, anonymisées et hors du dépôt.
