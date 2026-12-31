#!/usr/bin/env bash
# Installe la consigne (SOUL.md) de chaque bot de l'equipe qui existe deja dans Orca.
# Ne cree et ne supprime aucun bot. L'ancienne consigne est gardee dans SOUL.prev.md.
# Code de sortie : 0 tout est installe, 2 des bots restent a creer, 1 erreur.
set -euo pipefail
ICI="$(cd "$(dirname "$0")" && pwd)"
BOTS="${ORCA_BOTS_DIR:-$HOME/.orca/bots}"

# Le dossier de travail et le prefixe viennent de l'endroit ou le modele est range : <dossier>/<prefixe>modele-equipe-bots
MODELE="$(dirname "$ICI")"
if [ -f "$MODELE/.git" ]; then MODELE="$(dirname "$(git -C "$MODELE" rev-parse --path-format=absolute --git-common-dir)")"; fi
DOSSIER="$(dirname "$MODELE")"; MODELE="$(basename "$MODELE")"
case "$DOSSIER" in "$HOME"/*) DOSSIER="~${DOSSIER#"$HOME"}" ;; esac
case "$MODELE" in *modele-equipe-bots) PREFIXE="${MODELE%modele-equipe-bots}" ;; *) PREFIXE=sev_ ;; esac
consigne() {
  { cat "$ICI/$1.md"; echo; cat "$ICI/regles-communes.md"; } | sed -E \
    -e "s#~/Documents/sev_FactoryAI#@DOSSIER@#g" -e "s#sev_modele-equipe-bots#@MODELE@#g" \
    -e "s#(^|[^A-Za-z0-9_])sev_#\1$PREFIXE#g" -e "s#@DOSSIER@#$DOSSIER#g" -e "s#@MODELE@#$MODELE#g"
}
# --consigne <nom> : affiche la consigne sans rien installer
if [ "${1:-}" = --consigne ]; then consigne "$2"; exit 0; fi

manquants=""
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT

for nom in foreman sponsor design-marque verificateur dev controle-securite controle-finops; do
  [ -f "$ICI/$nom.md" ] || { echo "Fichier absent : $ICI/$nom.md" >&2; exit 1; }
  if [ ! -f "$BOTS/$nom/bot.json" ]; then
    manquants="$manquants $nom"
    continue
  fi
  consigne "$nom" > "$TMP"
  cible="$BOTS/$nom/SOUL.md"
  if [ -f "$cible" ] && cmp -s "$TMP" "$cible"; then
    echo "$nom : déjà à jour"
    continue
  fi
  if [ -f "$cible" ]; then cp "$cible" "$BOTS/$nom/SOUL.prev.md"; fi
  cat "$TMP" > "$cible"
  echo "$nom : consigne installée"
done

if [ -n "$manquants" ]; then
  echo "À créer dans Orca :$manquants"
  exit 2
fi
echo "Les 7 bots ont leur consigne."
