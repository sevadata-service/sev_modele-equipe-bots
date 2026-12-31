#!/usr/bin/env bash
# Seul passage permis vers Z Code et Mistral. Refuse si la classe du projet, un secret ou une adresse l'interdit.
# Usage :
#   envoi-externe.sh controle <projet> [dossier de code]
#   envoi-externe.sh avis zcode|mistral <projet> <consigne.md> <reponse.md>
#   envoi-externe.sh code <projet> <worktree> <consigne.md>
# Code de sortie : 0 fait, 1 erreur, 3 classe qui interdit, 4 contenu suspect, 5 outil absent ou en échec.
set -euo pipefail
export LC_ALL=C
RACINE="${SEV_RACINE:-$(cd "$(dirname "$0")/../.." && pwd)}"   # le dossier de travail : celui qui contient le modele
APP_ZCODE="${SEV_ZCODE_APP:-/Applications/ZCode.app/Contents/Resources/glm/zcode.cjs}"
DELAI_AVIS=600
DELAI_CODE=1800

SECRETS='-----BEGIN [A-Z ]*PRIVATE KEY|AKIA[0-9A-Z]{16}|gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}|(^|[^A-Za-z])sk-[A-Za-z0-9_-]{20,}|tvly-[A-Za-z0-9_-]{16,}|xox[abprs]-[A-Za-z0-9-]{10,}|AIza[A-Za-z0-9_-]{30,}|eyJ[A-Za-z0-9_-]{15,}[.]eyJ|[a-z]+://[^/ :@]+:[^/ @]+@'
MOTS_DE_PASSE='(password|passwd|mot de passe|api[_-]?key|secret|token)[" ]*[:=][" ]*[^" <]{8,}'
IP='(^|[^0-9.])([0-9]{1,3}[.]){3}[0-9]{1,3}([^0-9.]|$)'
COURRIEL='[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+[.][A-Za-z]{2,}'

refus() { echo "REFUSÉ : $2" >&2; exit "$1"; }

classe_ok() {
  local h="$RACINE/$1/Work/$1-handoff.md" c
  [ -f "$h" ] || refus 3 "handoff absent, classe inconnue ($h)"
  c="$(sed -n 's/^> Classe du projet : *//p' "$h" | head -1 | sed 's/ *$//')"
  case "$c" in
    "non confidentiel") ;;
    *anonymisation*) refus 3 "confidentiel + anonymisation : la passerelle n'est ni construite ni testée, rien ne part" ;;
    *) refus 3 "classe « ${c:-absente} » : Claude ou modèle local seulement" ;;
  esac
  if ! grep -Eq '^> Classe annoncée le : *[0-9]' "$h"; then
    refus 3 "la classe n'a pas encore été annoncée à l'utilisateur"
  fi
}

texte_ok() {
  local trouve
  trouve="$(grep -nEi -e "$MOTS_DE_PASSE" "$1" | cut -d: -f1 || true)
$(grep -nE -e "$SECRETS" -e "$COURRIEL" "$1" | cut -d: -f1 || true)
$(grep -nE -e "$IP" "$1" | grep -vE '127[.]0[.]0[.]1|0[.]0[.]0[.]0' | cut -d: -f1 || true)"
  trouve="$(echo "$trouve" | grep . | sort -nu | tr '\n' ' ' || true)"
  [ -z "$trouve" ] || refus 4 "secret, adresse IP ou e-mail possible dans $1, ligne(s) : $trouve"
}

code_ok() {
  local d="$1" trouve
  git -C "$d" rev-parse --git-dir >/dev/null 2>&1 || refus 1 "pas un dépôt Git : $d"
  trouve="$(cd "$d" && find . \( -name node_modules -o -name .git \) -prune -o -type f -name '.env*' ! -name '.env.example' -print | head -3)"
  [ -z "$trouve" ] || refus 4 "fichier de clés présent : $trouve"
  trouve="$(git -C "$d" grep -lE --untracked -e "$SECRETS" -- . ':!bots/envoi-externe.sh' ':!docs/methode' | head -5 || true)"
  [ -z "$trouve" ] || refus 4 "secret possible dans : $trouve"
}

avec_delai() { perl -e 'alarm shift; exec @ARGV or exit 127' "$@"; }

zcode_lance() {
  local delai="$1"; shift
  if command -v zcode >/dev/null 2>&1; then avec_delai "$delai" zcode "$@"
  elif [ -f "$APP_ZCODE" ]; then avec_delai "$delai" node "$APP_ZCODE" "$@"
  else refus 5 "Z Code n'est pas installé (bonus 1 du guide) : Claude prend sa place"; fi
}

action="${1:-}"
case "$action" in
  controle)
    [ $# -ge 2 ] || refus 1 "usage : controle <projet> [dossier]"
    classe_ok "$2"
    if [ $# -ge 3 ]; then code_ok "$3"; fi
    echo "OK : $2 peut être envoyé à Z Code ou Mistral."
    ;;
  avis)
    [ $# -eq 5 ] || refus 1 "usage : avis zcode|mistral <projet> <consigne.md> <reponse.md>"
    qui="$2"; consigne="$4"; reponse="$5"
    [ -s "$consigne" ] || refus 1 "consigne vide ou absente : $consigne"
    classe_ok "$3"
    texte_ok "$consigne"
    texte="$(cat "$consigne")"
    vide="$(mktemp -d)" # dossier vide : l'outil ne voit que la consigne
    trap 'rm -rf "$vide"' EXIT
    cd "$vide"
    r="$vide/reponse.txt"
    case "$qui" in
      zcode) zcode_lance "$DELAI_AVIS" --prompt "$texte" --cwd "$vide" --mode plan --output-format text --no-color > "$r" || refus 5 "Z Code n'a pas répondu" ;;
      mistral)
        command -v vibe >/dev/null 2>&1 || refus 5 "Mistral Vibe n'est pas installé (bonus 1 du guide) : Claude prend sa place"
        avec_delai "$DELAI_AVIS" vibe --prompt "$texte" --disabled-tools '*' --max-turns 3 --output text > "$r" || refus 5 "Mistral n'a pas répondu" ;;
      *) refus 1 "fournisseur inconnu : $qui" ;;
    esac
    [ -s "$r" ] || refus 5 "réponse vide de $qui"
    cd - >/dev/null
    cp "$r" "$reponse"
    echo "OK : réponse de $qui dans $reponse"
    ;;
  code)
    [ $# -eq 4 ] || refus 1 "usage : code <projet> <worktree> <consigne.md>"
    [ -s "$4" ] || refus 1 "consigne vide ou absente : $4"
    classe_ok "$2"
    code_ok "$3"
    texte_ok "$4"
    [ -z "$(git -C "$3" status --porcelain)" ] || refus 1 "worktree non propre : faire un commit d'abord"
    zcode_lance "$DELAI_CODE" --prompt "$(cat "$4")" --cwd "$3" --mode edit --output-format text --no-color || refus 5 "Z Code a échoué"
    echo "Fichiers modifiés par Z Code :"
    git -C "$3" status --porcelain --untracked-files=all
    interdits="$(git -C "$3" status --porcelain --untracked-files=all | cut -c4- | grep -E '^"?(tests?|e2e|docs|bots|[.]claude|Work)/|^"?CLAUDE[.]md|[.](test|spec)[.]' || true)"
    [ -z "$interdits" ] || refus 4 "Z Code a touché à des fichiers interdits, à annuler : $interdits"
    ;;
  *) sed -n '2,7p' "$0"; exit 1 ;;
esac
