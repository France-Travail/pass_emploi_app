#!/usr/bin/env bash
# Contrôles locaux et CI. Compatible avec Bash 3.2 sur macOS.
set -euo pipefail
cd "$(dirname "$0")/.."

usage() {
  cat <<'HELP'
./scripts/check.sh [--base REF] [test/chemin ...]
./scripts/check.sh --full [--base REF] [--app cej|brsa|both]
./scripts/check.sh --analysis-only [--base REF] | --tests-only

Par défaut, contrôle les fichiers Dart modifiés et lance les tests correspondants.
Les chemins explicites remplacent la sélection automatique. --full ajoute la
couverture et les APK de staging debug. --tests-only exécute la suite avec couverture.
HELP
}
fail() { echo "Erreur : $*" >&2; exit 2; }

mode=quick
base=
app=
while (($#)); do
  case "$1" in
    --help|-h) usage; exit 0 ;;
    --full|--analysis-only|--tests-only)
      [[ $mode == quick ]] || fail "Modes incompatibles"
      mode=${1#--} ;;
    --base) base=${2:?Référence manquante}; shift ;;
    --app) app=${2:?Application manquante}; shift ;;
    test/*) break ;;
    *) fail "Argument inconnu $1" ;;
  esac
  shift
done
[[ $mode == quick || $# == 0 ]] || fail "Les chemins de tests sont réservés au mode rapide"
[[ $mode == full || -z $app ]] || fail "--app nécessite --full"
[[ $mode != tests-only || -z $base ]] || fail "--tests-only ne sélectionne aucun diff"
case ${app:=both} in cej|brsa|both) ;; *) fail "Application inconnue $app" ;; esac
for path in "$@"; do
  [[ $path == test/* && -e $path ]] || fail "Test introuvable $path"
done

if [[ -x .fvm/flutter_sdk/bin/flutter ]]; then
  export PATH="$PWD/.fvm/flutter_sdk/bin:$PATH"
fi
command -v flutter >/dev/null || fail "Flutter introuvable dans .fvm/flutter_sdk/bin ou PATH"
expected=$(awk '$1 == "flutter:" && $2 ~ /^[0-9]/ {print $2; exit}' pubspec.yaml)
actual=$(flutter --version --machine | python3 -c 'import json,sys; print(json.load(sys.stdin)["frameworkVersion"])')
[[ $actual == "$expected" ]] || fail "Flutter $expected requis, $actual trouvé"

run_suite() {
  flutter test --coverage --concurrency="${FLUTTER_TEST_CONCURRENCY:-4}"
}

if [[ $mode == tests-only ]]; then
  run_suite
  exit 0
fi

if [[ -z $base ]]; then
  if git rev-parse --verify --quiet origin/main >/dev/null; then
    base=origin/main
  else
    base=HEAD
  fi
fi
[[ $base != -* ]] || fail "Référence invalide"
ancestor=$(git merge-base "$base" HEAD) || fail "Base $base indisponible. Vérifier l’historique Git."
echo "Comparaison depuis $ancestor ($base), modifications locales incluses"
changes=$(mktemp)
trap 'rm -f "$changes"' EXIT
git diff --no-renames --name-only -z "$ancestor" -- > "$changes"
git ls-files --others --exclude-standard -z >> "$changes"

files=()
tests=()
suite=false

select_test() {
  local target=$1 i
  if [[ ! -f $target ]]; then
    suite=true
    return
  fi
  for ((i = 0; i < ${#tests[@]}; i++)); do
    if [[ $target == "${tests[i]}" ]]; then return; fi
  done
  tests+=("$target")
}

while IFS= read -r -d '' path; do
  if [[ $path == *.dart && -f $path ]]; then files+=("./$path"); fi
  case "$path" in
    test/*_test.dart) select_test "$path" ;;
    lib/*.dart) target=test/${path#lib/}; select_test "${target%.dart}_test.dart" ;;
    test/*|pubspec.*|assets/*|fonts/*) suite=true ;;
  esac
done < "$changes"

# L’analyse résout les dépendances avant le formatage sur un clone neuf.
flutter analyze
if ((${#files[@]})); then
  dart format -l 120 --output=none --set-exit-if-changed "${files[@]}"
fi
case "$mode" in
  analysis-only) exit 0 ;;
  full)
    run_suite
    for brand in cej brsa; do
      if [[ $app == both || $app == "$brand" ]]; then
        flutter build apk --debug --flavor "${brand}Staging" -t "lib/${brand}_main.dart"
      fi
    done ;;
  quick)
    if (($#)); then
      flutter test "$@"
    elif [[ $suite == true ]]; then
      echo "Changement partagé ou sans test homonyme, lancement de la suite complète"
      flutter test
    elif ((${#tests[@]})); then
      flutter test "${tests[@]}"
    else
      echo "Aucun test Flutter déduit du diff. Utiliser un chemin explicite si nécessaire."
    fi ;;
esac
