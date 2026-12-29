#!/usr/bin/env bash
# Installe la consigne (SOUL.md) de chaque bot de l'equipe qui existe deja dans Orca.
# Ne cree et ne supprime aucun bot. L'ancienne consigne est gardee dans SOUL.prev.md.
# Code de sortie : 0 tout est installe, 2 des bots restent a creer, 1 erreur.
set -euo pipefail
ICI="$(cd "$(dirname "$0")" && pwd)"
BOTS="${ORCA_BOTS_DIR:-$HOME/.orca/bots}"
manquants=""
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT

for nom in foreman sponsor design-marque verificateur dev controle-securite controle-finops; do
  [ -f "$ICI/$nom.md" ] || { echo "Fichier absent : $ICI/$nom.md" >&2; exit 1; }
  if [ ! -f "$BOTS/$nom/bot.json" ]; then
    manquants="$manquants $nom"
    continue
  fi
  { cat "$ICI/$nom.md"; echo; cat "$ICI/regles-communes.md"; } > "$TMP"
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
