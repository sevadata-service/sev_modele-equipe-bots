#!/bin/zsh
# Kit V4.0. Assistant d'installation du kit Orca : première installation ou mise à jour, dans le Terminal.
# Il demande d'abord ce que tu veux faire. Ensuite seulement il regarde ton Mac, propose les actions utiles,
# demande avant chacune, vérifie, et reprend où tu t'es arrêté.
# Il écrit aux bots à ta place et lance le crash test : rien à copier ni à coller.
# Fabriqué par outil-assistant-installation.py à partir du guide : les commandes sont les mêmes que dans le mode manuel.
KITV=4.0
ICI=$HOME/.sev-kit-orca; mkdir -p "$ICI"; rm -f "$ICI/stop"
RESTE="$ICI/reste-a-faire.txt"
AVANT_PATH=$PATH
export PATH="/opt/homebrew/bin:/usr/local/bin:$HOME/.local/bin:$PATH"
B=$HOME/.orca/bots
NOMS="$ICI/dossier-et-prefixe.txt"   # le choix de la dernière fois : dossier de travail, puis préfixe
if [ -t 1 ]; then G=$'\e[1m'; V=$'\e[32m'; J=$'\e[33m'; N=$'\e[0m'; else G=; V=; J=; N=; fi

titre() { echo; echo "${G}$1${N}"; }
fait() { echo "${V}OK${N}  $1"; }
souci() { echo "${J}ATTENTION${N}  $1"; }
quitte() { [ "$ZSH_SUBSHELL" -gt 0 ] && touch "$ICI/stop"; echo; echo "À bientôt. Relance la même commande : je reprendrai où tu en es."; exit 0; }
lis() { REP=; read -r REP || quitte; }
# choix "Question" "option 1" "option 2"… : la réponse est dans REP
choix() {
  local q=$1 i=1 o; shift; echo; echo "${G}$q${N}"
  for o in "$@"; do echo "  $i. $o"; i=$((i+1)); done
  while true; do
    printf "Ton choix (1 à $#) : "; lis
    case "$REP" in [1-9]) [ "$REP" -le $# ] && return 0 ;; esac
    echo "Tape un chiffre de 1 à $#, puis Entrée."
  done
}
oui() { choix "$1" "Oui" "Non"; [ "$REP" = 1 ]; }
# le dépôt public du kit : prévenir avant tout envoi
avertit() { if modele_public $M; then souci "ce dépôt est public : tout le monde pourra lire ce que tu envoies."; fi; return 0; }
attends() { printf "\n%s puis appuie sur Entrée. (q pour arrêter) " "${1:-Quand c'est fait,}"; lis; [ "$REP" = q ] && quitte; return 0; }
# texte à coller ailleurs : affiché, et déjà copié si le Mac le permet
message() {
  local t=${1//sev_/$PFX}
  echo; echo "----------"; echo "$t"; echo "----------"
  command -v pbcopy >/dev/null && printf '%s' "$t" | pbcopy && echo "(message déjà copié : colle-le avec Cmd + V)"
  return 0
}
# attend tout seul que la commande $1 réussisse. Entrée : regarder tout de suite, p : plus tard, q : arrêter
guette() {
  local t0; echo; echo "${2:-Je regarde toutes les 5 secondes, et je continue tout seul.} (p : plus tard, q : arrêter)"
  while true; do
    rehash; eval "$1" && return 0
    t0=$SECONDS; REP=
    if read -t ${PAS:-5} -r REP; then case "$REP" in p|P) return 1 ;; q|Q) quitte ;; esac
    elif [ $((SECONDS-t0)) -lt ${PAS:-5} ]; then quitte; fi   # plus de clavier
  done
}

# --- Écrire aux bots à ta place, avec la commande d'Orca ---
# lit une réponse d'Orca (JSON) : lis_json 'r.sessionId'
lis_json() { node -e 'let s="";process.stdin.on("data",(x)=>s+=x).on("end",()=>{let r={};try{r=JSON.parse(s).result||{}}catch{}let v;try{v=eval(process.argv[1])}catch{}console.log(v??"")})' "$1"; }
foyer() { orca bot chats --bot $1 --json 2>/dev/null </dev/null | lis_json "((r.chats||[]).find((c)=>c.home&&(c.homeOf??'owner')==='owner')||{})$2"; }
libre() { [ "$(foyer $1 '.lastTurn?.state')" != open ]; }
# ecris bot message [neuf] : neuf = dans une nouvelle conversation. Si Orca refuse, le message est à coller, comme en mode manuel
ecris() {
  local t=${2//sev_/$PFX} j=; CHAT=; DEMANDE=; VU=
  echo; echo "Message pour $1 :"; echo "----------"; echo "$t"; echo "----------"
  if command -v orca >/dev/null; then
    orca open >/dev/null 2>&1
    if [ "$3" = neuf ]; then
      libre $1 || guette "libre $1" "$1 travaille encore. Une nouvelle conversation l'arrêterait : j'attends qu'il finisse." || return 1
      CHAT=$(orca bot new-chat --bot $1 --json 2>/dev/null </dev/null | lis_json r.sessionId)
    else CHAT=$(foyer $1 .id); fi
    if [ -n "$CHAT" ]; then
      j=$(orca agent send "$CHAT" "$t" --json 2>&1 </dev/null)
      DEMANDE=$(printf '%s' "$j" | lis_json 'r.status==="accepted"?r.receipt.requestId:""')
    fi
    if [ -n "$DEMANDE" ]; then fait "message envoyé à $1."; orca bot chats open "$CHAT" --bot $1 --focus >/dev/null 2>&1 </dev/null; return 0; fi
    case "$j" in *operation_unknown*|*runtime_unavailable*) souci "Orca ne dit pas si le message est arrivé. Regarde la conversation de $1 : s'il n'y est pas, réessaie."; attends; return 0 ;; esac
  fi
  souci "je n'ai pas pu écrire à $1 : Orca est fermé ou trop ancien (menu Orca → Check for Updates). Ouvre ${3:+une nouvelle conversation avec }$1 et colle le message."
  message "$2"; attends "Quand il est envoyé et que $1 a répondu,"
}
# attend la fin de la réponse, puis l'affiche. À appeler juste après ecris
reponse() {
  [ -n "$DEMANDE" ] || return 0
  local e; echo "$1 réfléchit…"
  while true; do
    e=$(orca agent wait "$DEMANDE" --timeout ${ATTENTE:-60} --json 2>/dev/null </dev/null | lis_json 'r.blockedOn||r.status')
    case "$e" in
      timed_out) printf '.' ;;
      question|permission) souci "$1 attend un clic de ta part dans Orca."; orca bot chats open "$CHAT" --bot $1 --focus >/dev/null 2>&1 </dev/null; attends "Quand tu as répondu," ;;
      *) break ;;
    esac
  done
  dit "$1"
}
# affiche le dernier message du bot, s'il est nouveau
dit() {
  local m=$(orca agent read "$CHAT" --limit 8 --json 2>/dev/null </dev/null | lis_json '((r.entries||[]).filter((x)=>x.kind==="message"&&x.role==="assistant"&&x.text).pop()||{}).text')
  [ -n "$m" ] && [ "$m" != "$VU" ] || return 1
  VU=$m; echo; echo "${G}$1 répond :${N}"; echo "$m"; return 0
}

# --- Le crash test ---
CT_URL=https://raw.githubusercontent.com/sevadata-service/sev_modele-equipe-bots/main/docs/methode
crash_pret() {
  local f d=$M/docs/methode
  if grep -q "Kit V$KITV" $d/crash-test-menu.mjs 2>/dev/null; then CT=$d/crash-test-menu.mjs; return 0; fi
  CT=$ICI/crash-test-menu.mjs
  if ! grep -q "Kit V$KITV" $CT 2>/dev/null; then
    echo "Je télécharge le crash test…"
    for f in crash-test-menu.mjs sev-kit2Survie-Orca-v2-pas-a-pas.html; do curl -fsSL "$CT_URL/$f" -o "$ICI/$f.tmp" && mv -f "$ICI/$f.tmp" "$ICI/$f" || { souci "téléchargement impossible : vérifie ta connexion internet."; return 1; }; done
  fi
  return 0
}
crash() {
  besoin node "$T_1" && besoin claude "$T_3" && crash_pret || return 1
  while true; do
    choix "Le crash test : que veux-tu faire ?" "Claude seul : son taux d'erreur, 6 appels sur ton abonnement (à faire en premier)" "Les bots d'Orca : le même test, pour comparer" "Choisir moi-même : autre IA, IA locale, autres tests" "Voir mes résultats" "Terminé"
    case $REP in
      1) node $CT --qui claude --reglages A --tests QT --passages 1 ;;
      2) if [ -f $B/foreman/bot.json ]; then node $CT --qui usine --tests QT; else souci "les bots ne sont pas encore créés : termine d'abord l'installation."; fi ;;
      3) node $CT ;;
      4) node $CT --page ;;
      5) return 0 ;;
    esac
  done
}
# un raccourci à double-cliquer dans le dossier de travail, pour ne plus jamais coller de commande
raccourci() {
  local n="Assistant Orca.command"; local f="$R/$n" vieux="$HOME/Desktop/$n"
  [ "$(uname)" = Darwin ] && [ ! -e "$f" ] && [ ! -f "$ICI/raccourci-refuse" ] || return 0
  if [ -f "$ICI/raccourci-vu" ] && [ -f "$vieux" ]; then   # une ancienne version le mettait sur le Bureau
    if oui "Le raccourci « Assistant Orca » est sur ton Bureau. Je le déplace dans $(court $R) ?"; then
      mkdir -p $R && mv -n "$vieux" "$f" && fait "raccourci déplacé." && open -R "$f"
    else touch "$ICI/raccourci-refuse"; fi
    return 0
  fi
  oui "Je mets un raccourci « Assistant Orca » dans $(court $R) ? Un double-clic suffira, sans commande à coller." || { touch "$ICI/raccourci-refuse"; return 0; }
  mkdir -p $R || return 0
  cat > "$f" <<'FIN' && chmod +x "$f" && fait "raccourci créé : je te le montre dans le Finder." && open -R "$f"
#!/bin/zsh
# Lance la dernière version de l'assistant du kit Orca
A=$(curl -fsSL https://raw.githubusercontent.com/sevadata-service/sev_modele-equipe-bots/main/docs/methode/assistant-installation-orca.sh) || { echo "Pas de connexion internet, ou GitHub ne répond pas. Réessaie plus tard."; exit 1; }
exec zsh -c "$A"
FIN
  return 0
}

besoin() { command -v $1 >/dev/null || { souci "il manque $1 : fais d'abord l'action « $2 »."; return 1; }; }
sept() { local s; MANQUANTS=; for s in foreman sponsor design-marque verificateur dev controle-securite controle-finops; do [ -f $B/$s/bot.json ] || MANQUANTS="$MANQUANTS $s"; done; [ -z "$MANQUANTS" ]; }
ajoute() { grep -qF "$2" "$1" 2>/dev/null || { printf '\n%s\n' "$2" >> "$1"; echo "Ligne ajoutée dans $1 : $2"; }; }

controle() {
(
V=4.0
C=docs/methode/consigne-foreman-creation-bots-natifs-orca.md
T=$(mktemp -d); touch $T/i $T/m $T/d $T/p; W=$T/w; mkdir $W
ok() { echo "OK       $1"; }
manque() { echo "MANQUE   $1"; echo $2 >>$T/i; }
ancien() { echo "ANCIEN   $1"; echo $2 >>$T/m; }
voir() { echo "A VOIR   $1"; }

echo "--- Les outils"
for c in brew node gh; do command -v $c >/dev/null && ok "$c" || manque "$c" 1; done
G=
case "$(command -v git)" in "") ;; /usr/bin/git) xcode-select -p >/dev/null 2>&1 && G=1 ;; *) G=1 ;; esac
[ -n "$G" ] && ok "git" || manque "git" 1
if command -v node >/dev/null; then
  node -e 'const [a,b]=process.versions.node.split(".").map(Number);process.exit(a>22||(a===22&&b>=20)?0:1)' || ancien "node $(node -v), il faut v22.20 ou plus" M1
fi
if command -v brew >/dev/null; then
  for c in $(HOMEBREW_NO_AUTO_UPDATE=1 brew outdated --quiet git node gh 2>/dev/null); do ancien "$c : une version plus récente existe" M1; done
fi
gh auth status -h github.com >/dev/null 2>&1 && ok "connexion GitHub" || manque "connexion GitHub" 2
[ -n "$G" ] && [ -n "$(git config --global user.email)" ] && ok "email Git" || manque "email Git" 2
if command -v claude >/dev/null; then
  v=$(claude --version 2>/dev/null | grep -oE '[0-9]+[.][0-9]+[.][0-9]+' | head -1)
  if echo "${v:-0.0.0}" | awk -F. '{ exit !($1 > 2 || ($1 == 2 && ($2 > 1 || ($2 == 1 && $3 >= 295)))) }'; then ok "Claude Code $v"; else ancien "Claude Code $v, il faut 2.1.295 ou plus" M1; fi
else manque "Claude Code" 3; fi
n=0
for s in interroge cadre planifie design branche verifie livre investigue illustre; do [ -f ~/.claude/skills/$s/SKILL.md ] && n=$((n+1)); done
[ $n -eq 9 ] && ok "les 9 commandes" || manque "les 9 commandes ($n sur 9)" 4
if [ -d /Applications/Orca.app ]; then ok "Orca $(defaults read /Applications/Orca.app/Contents/Info CFBundleShortVersionString 2>/dev/null)"; else manque "Orca" 5; fi
command -v orca >/dev/null && ok "commande orca" || manque "commande orca" 5

echo "--- Le modèle"
R=${SEV_RACINE:-$HOME/Documents/sev_FactoryAI}; N=${SEV_MODELE:-${PFX}modele-equipe-bots}
for v in _Sev_FactoryAI sev_FactoyAI; do
  if [ -z "$SEV_RACINE" ] && [ -d ~/Documents/$v ]; then ancien "nom du dossier $v" M2; [ -d $R ] || R=~/Documents/$v; fi
done
M=$R/$N
for v in _sev_modele-equipe-bots modele-equipe-bots; do
  if [ -z "$SEV_RACINE" ] && [ $v != $N ] && [ -d $R/$v ]; then ancien "nom du dépôt $v" M2; [ -d $M ] || M=$R/$v; fi
done
J=
if [ ! -d $M ]; then manque "dépôt modèle" 7
else
  ok "dépôt modèle"; cd $M
  if [ -n "$G" ] && [ -d .git ]; then
    case "$(git remote get-url origin 2>/dev/null)" in */$N|*/$N.git) ;; *) ancien "adresse GitHub du modèle" M2 ;; esac
  fi
  if [ ! -f $C ]; then
    if [ -n "$(find docs/methode bots -name '*.md' 2>/dev/null)" ]; then ancien "consigne d'avant la 2.5" M3; else ancien "modèle incomplet" M3; fi
  elif ! grep -q "^Version $V " $C; then
    ancien "équipe en $(grep -oE -m1 '^Version [0-9]+[.][0-9]+' $C | tr V v), la dernière est la $V" M3
  else
    J=1; if [ -f docs/methode/origine-${C##*/} ]; then ok "consigne en version $V, avec tes changements"; else ok "consigne en version $V"; fi
    for f in fiches-roles-equipe-bots-orca.md bible-projet-modele.md; do
      if [ ! -f docs/methode/$f ]; then ancien "$f, absent" M3; elif ! grep -q "Version $V " docs/methode/$f; then ancien "$f" M3; fi
    done
    (cd $W && awk '
/^<!-- fichier: .* -->$/ { f = $3; next }
f != "" && !o && /^````/ { o = 1; system("mkdir -p \"$(dirname \"" f "\")\""); printf "" > f; next }
o && /^````$/ { close(f); f = ""; o = 0; next }
o { print > f }
' $M/$C; rm -f README.md)
    n=0
    while read -r f; do
      if [ ! -f "$f" ]; then manque "$f" 8
      elif cmp -s "$f" "$W/$f"; then n=$((n+1))
      else echo "ESSAI    $f, changé et pas encore gardé"; echo $f >>$T/d; fi
    done <<FIN
$(cd $W && find . -type f | sed 's#^\./##' | sort)
FIN
    ok "fichiers de l'équipe : $n sur $(cd $W && find . -type f | wc -l | tr -d ' ')"
    if [ -n "$G" ] && [ -d .git ]; then
      if [ -s $T/d ]; then :; elif [ -n "$(git --no-optional-locks status --porcelain)" ] || [ "$(git rev-list --count '@{u}..HEAD' 2>/dev/null || echo 1)" != 0 ]; then manque "envoi du modèle sur GitHub" 9; else ok "modèle envoyé sur GitHub"; fi
      [ "$(gh repo view --json isTemplate --jq .isTemplate 2>/dev/null)" = false ] && manque "case « modèle » sur GitHub" 9
    fi
  fi
  if [ -n "$G" ] && [ -n "$(git --no-optional-locks ls-files 2>/dev/null | grep 'DS_Store$')" ]; then ancien ".DS_Store suivis par Git" M3; fi
fi

echo "--- Les bots"
B=~/.orca/bots; n=0; L=
if [ -f $B/avatar/bot.json ] && [ ! -f $B/foreman/bot.json ]; then ancien "bot avatar, à remplacer par foreman" M4; fi
for s in foreman sponsor design-marque verificateur dev controle-securite controle-finops; do
  if [ ! -f $B/$s/bot.json ]; then L="$L $s"; continue; fi
  n=$((n+1))
  if [ -n "$J" ] && [ -f $M/bots/$s.md ] && [ -f $M/bots/regles-communes.md ]; then
    bash $M/bots/installer-bots.sh --consigne $s >$T/soul
    grep -qE "bots/(${s}[.]md|regles-communes[.]md|installer-bots[.]sh)" $T/d || cmp -s $T/soul $B/$s/SOUL.md || ancien "consigne installée de $s" M4
  fi
done
if [ $n -eq 7 ]; then ok "les 7 bots"; else
  [ -f $B/foreman/bot.json ] && manque "bots :$L" 11 || manque "bots :$L" 10
fi

echo "--- Tes projets"
n=0
while read -r d; do
  [ -n "$d" ] || continue
  p=$(basename "$d"); cd "$d"; n=$((n+1)); x=
  if [ -n "$J" ]; then
    for f in .claude/settings.json .claude/hooks/garde-fous.mjs CLAUDE.md .gitignore; do cmp -s $f "$W/$f" || x="$x $f"; done
  fi
  [ -n "$G" ] && [ -n "$(git --no-optional-locks ls-files 2>/dev/null | grep 'DS_Store$')" ] && x="$x .DS_Store"
  [ -n "$(find Work -name '*handoff.md' -exec grep -li '^> .*sensible' {} + 2>/dev/null)" ] && x="$x classe-sensible"
  if [ -n "$x" ]; then voir "$p, différent du modèle :$x  (facultatif)"; echo M6 >>$T/p; else ok "$p"; fi
done <<FIN
$(find $R -mindepth 2 -maxdepth 2 -name bots -type d 2>/dev/null | sed 's#/bots$##' | grep -v 'modele-equipe-bots$' | sort)
FIN
[ $n -eq 0 ] && echo "Aucun projet créé avec le modèle."

echo "--- Facultatif : les renforts"
grep -q '"tavily"' ~/.claude.json 2>/dev/null && ok "Tavily" || echo "ABSENT   Tavily"
command -v vibe >/dev/null && ok "Mistral Vibe" || echo "ABSENT   Mistral Vibe"
[ -d /Applications/ZCode.app ] && ok "Z Code" || echo "ABSENT   Z Code"

echo "--- Non lisible par une commande"
voir "réglages d'Orca, réglages et modèle de chaque bot"

A=$(sort -un $T/i | awk '$1 <= 5')
grep -q M3 $T/m && echo M4 >>$T/m
Z=$(sort -u $T/m)
F=$(sort -un $T/i | awk -v m="$Z" '$1 > 5 && (m !~ /M3/ || $1 >= 10)')
echo "$F" | grep -q 7 && F=$(printf '7\n8\n9\n'; echo "$F" | awk '$1 > 9')
echo "$A" | grep -q 5 && A="$A 6"
case "$F" in *1[01]*) F="$(echo "$F" | awk '$1 < 10') $(echo "$F" | grep -m1 1) 12 13 14 15 16"; case "$F" in *10*) F=$(echo $F | sed 's/10/10 11/') ;; esac ;; esac
[ -n "$Z" ] && Q="M5 $(sort -u $T/p) M7" || Q=$(sort -u $T/p)
[ -s $T/d ] && E=E || E=
L=$(echo $E $A $Z $F $Q | tr '\n' ' ' | sed 's/  */ /g; s/ $//; s/^ //')
echo; echo "=== QUOI FAIRE"
if [ -z "$L" ]; then echo "Rien : tout est en version $V."; else
  echo "$(echo "$L" | wc -w | tr -d ' ') action(s) à faire. Reviens dans la page du kit et colle dans le cadre « Ton résultat » :"
fi
echo "KIT $V ${L:-OK}"
rm -rf "$T"
)
}
regarde() {
  echo; echo "Je regarde ton Mac, sans rien modifier…"
  controle > "$ICI/controle.txt" 2>&1
  CODES=$(sed -n "s/^KIT $KITV //p" "$ICI/controle.txt" | tail -1)
  if [ -z "$CODES" ]; then souci "le contrôle ne s'est pas terminé :"; tail -5 "$ICI/controle.txt"; exit 1; fi
  [ "$CODES" = OK ] && CODES=
  return 0
}

T_E="Fichiers en essai : garder ou annuler"
D_E="Un fichier du modèle a changé, et tu n'as pas encore dit si tu le gardes."
f_E() {
  cd $M || return 1
  node bots/mes-changements.mjs etat
  choix "Que veux-tu faire de ces changements ?" "Les annuler (conseillé si tu ne sais pas)" "Les garder"
  if [ "$REP" = 1 ]; then node bots/mes-changements.mjs annuler; else
    node bots/mes-changements.mjs garder || return 1
    git add -A && git commit -q -m "Mon changement dans l'équipe"
    avertit; if oui "Envoyer ce changement sur ton GitHub ?"; then git push origin main; fi
  fi
}
T_1="Installer Homebrew, Git, Node et GitHub CLI"
D_1="Homebrew installe les autres outils. Il demande le mot de passe de ton Mac : rien ne s'affiche quand tu le tapes, c'est normal."
f_1() {
  local c b
  if ! command -v brew >/dev/null; then
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
      if [ -x $b ]; then eval "$($b shellenv)"; ajoute ~/.zprofile "eval \"\$($b shellenv)\""; break; fi
    done
  fi
  command -v brew >/dev/null || return 1
  for c in git node gh; do brew list --formula $c >/dev/null 2>&1 || brew install $c || return 1; done
  git --version; node --version; gh --version | head -1
  node_ok || brew upgrade node
  node_ok || { souci "Node doit être en v22.20 ou plus."; return 1; }
}
node_ok() { node -e 'const [a,b]=process.versions.node.split(".").map(Number);process.exit(a>22||(a===22&&b>=20)?0:1)'; }
T_2="Te connecter à GitHub"
D_2="Un code s'affiche ici, puis le navigateur s'ouvre : connecte-toi, donne le code (Cmd + V, il est déjà copié si ton outil GitHub est récent), clique sur Authorize."
f_2() {
  besoin gh "$T_1" || return 1
  gh auth status -h github.com >/dev/null 2>&1 || gh auth login --hostname github.com --git-protocol https --web $(gh auth login --help 2>/dev/null | grep -q -- --clipboard && echo --clipboard) || return 1
gh config set git_protocol https -h github.com
gh auth setup-git
  if [ -z "$(git config --global user.email)" ]; then
    local a=$(gh api user --jq '"\(.id)+\(.login)@users.noreply.github.com"')
    case "$a" in *@users.noreply.github.com) ;; *) souci "je n'ai pas pu lire ton compte GitHub."; return 1 ;; esac
    echo "Tes projets seront signés avec l'adresse anonyme de GitHub, pas avec la tienne : $a"
    git config --global user.email "$a"
  fi
  [ -n "$(git config --global user.name)" ] || git config --global user.name "$(gh api user --jq .login)"
  gh auth status -h github.com
}
T_3="Installer Claude Code et te connecter"
D_3="Il faut un abonnement Claude payant. Le navigateur s'ouvre pour la connexion."
f_3() {
  if ! command -v claude >/dev/null; then
curl -fsSL https://claude.ai/install.sh | bash
  fi
  command -v claude >/dev/null || return 1
  PATH=$AVANT_PATH command -v claude >/dev/null || ajoute ~/.zshrc 'export PATH="$HOME/.local/bin:$PATH"'
  claude auth status >/dev/null 2>&1 || claude auth login
  claude auth status >/dev/null 2>&1
}
T_4="Installer les 9 commandes de la méthode"
D_4="Si une question s'affiche, réponds y ou appuie sur Entrée."
f_4() {
  local s n=0
  besoin npx "$T_1" || return 1
npx skills add naiersaidane/claude-mastery --skill '*' -g -a claude-code
  for s in interroge cadre planifie design branche verifie livre investigue illustre; do [ -f ~/.claude/skills/$s/SKILL.md ] && n=$((n+1)); done
  echo "$n commandes sur 9"; [ $n -eq 9 ]
}
T_5="Installer Orca"
D_5="Homebrew installe l'application Orca et sa commande."
f_5() {
  if [ ! -d /Applications/Orca.app ]; then
    besoin brew "$T_1" || return 1
    brew install --cask stablyai/orca/orca || return 1
  fi
  if ! command -v orca >/dev/null; then
    echo "Dans Orca : Cmd + , puis Paramètres → Général → Orca CLI (Settings → General → Orca CLI), et clique sur Enregistrer (Register)."
    open -a Orca; guette "command -v orca >/dev/null"
  fi
  command -v orca >/dev/null || return 1
  orca open >/dev/null 2>&1
  echo "Orca s'ouvre. Si le Mac demande confirmation, clique sur Ouvrir. Accepte l'accès à ton dossier personnel et l'import de ~/.claude."
  attends; orca status
}
T_6="Régler Orca"
D_6="À faire à la main, avant de créer le premier bot : sans ces réglages, un bot agit sans rien demander."
f_6() {
  cat <<'FIN'
Dans Orca : Cmd + , ouvre les réglages. Tape chaque mot dans la barre de recherche :

  Cherche          Mets
  permission       Approuver pour moi (Auto, ou Approve for me)
  awake            Agent
  bots             activé (Enable bots)
  usage data       désactivé
  orchestration    activé, si un interrupteur existe
  language         Français, si tu préfères

Tu dois voir une section Bots dans la barre de gauche d'Orca.
FIN
  attends
}
T_7="Récupérer le modèle depuis GitHub"
D_7="Je copie le modèle dans ton dossier de travail. Si tu n'as pas encore ta copie sur GitHub, j'en crée une, privée."
f_7() {
  besoin gh "$T_1" || return 1
mkdir -p $R && cd $R && (
  N=${PFX}modele-equipe-bots
  if [ -d $N ]; then echo "DEJA LA : $N est sur ton Mac"; exit 0; fi
  gh repo clone $N 2>/dev/null && { echo "RECUPERE : ta copie sur GitHub"; exit 0; }
  gh repo create $N --private --template sevadata-service/sev_modele-equipe-bots --clone && echo "CREE : ta copie privée, sur GitHub et sur ton Mac"
)
  local i
  for i in 1 2 3 4 5; do [ -f $CONSIGNE ] && break; [ -d $M/.git ] || return 1; sleep 3; git -C $M pull -q origin main; done
  [ -f $CONSIGNE ] || { souci "GitHub n'a pas fini la copie. Attends une minute, puis réessaie."; return 1; }
  a_jour || { echo "Ta copie est plus ancienne : je la mets à jour."; f_M3; }
}
a_jour() { grep -q "^Version $KITV " $CONSIGNE; }
T_8="Vérifier les fichiers des bots"
D_8="Je recrée les fichiers qui manquent, sans rien écraser, puis j'essaie les garde-fous."
f_8() {
  ( 
cd $R/${PFX}modele-equipe-bots
awk '
/^<!-- fichier: .* -->$/ { f = $3; next }
f != "" && !o && /^````/ {
  o = 1; s = (system("test -e \"" f "\"") == 0)
  if (s) print "existe deja, non touche : " f
  else { system("mkdir -p \"$(dirname \"" f "\")\""); printf "" > f }
  next
}
o && /^````$/ { if (!s) { close(f); print "cree : " f }; f = ""; o = 0; next }
o && !s { print > f }
' docs/methode/consigne-foreman-creation-bots-natifs-orca.md
  ) || return 1
node $R/${PFX}modele-equipe-bots/.claude/hooks/garde-fous.mjs --essai
}
T_9="Envoyer le modèle sur GitHub"
D_9="J'enregistre le modèle et je l'envoie sur ton GitHub. Tes projets partiront de cette copie."
f_9() {
  avertit
  ( 
cd $R/${PFX}modele-equipe-bots
git rm -q --cached --ignore-unmatch -- '*.DS_Store'
git add -A
git commit -m "Équipe de bots natifs Orca"
git push origin main
gh repo edit --template
  )
  git -C $M fetch -q origin; [ "$(git -C $M rev-list --count '@{u}..HEAD')" = 0 ]
}
T_10="Créer le bot Foreman"
D_10="À faire dans Orca : seul le propriétaire peut y créer un bot. Je vérifie ensuite."
f_10() {
  if [ ! -f $B/foreman/bot.json ]; then
    orca open >/dev/null 2>&1
    cat <<'FIN'
Dans Orca, barre de gauche, section Bots :

  1. Clique sur +, puis Nouveau bot (New bot). Si un choix s'affiche : Bot vierge (Start from scratch).
  2. Nom : foreman, exactement, en minuscules.
  3. « Qui il est et ce qu'il fait » : laisse vide.
  4. Vérifie : ordinateur ce Mac, agent Claude Code, modèle Opus.
  5. Clique sur Créer (Create). Ne réponds pas encore au Foreman.
FIN
    guette "[ -f $B/foreman/bot.json ]" "Je le vois tout seul dès qu'il est créé."
  fi
  if [ ! -f $B/foreman/bot.json ]; then souci "je ne trouve pas de bot nommé foreman. Bots présents : $(ls $B 2>/dev/null | tr '\n' ' ')"; return 1; fi
  bash $M/bots/installer-bots.sh; [ $? -ne 1 ]
}
T_11="Créer les 6 autres bots"
D_11="J'écris au Foreman à ta place. Il te propose 6 cartes dans Orca, tu cliques, je vérifie."
f_11() {
  if ! sept; then
    ecris foreman "$(cat <<'FIN_TEXTE'
Relis ton SOUL.md, puis construis l'équipe, comme il le dit.
FIN_TEXTE
)" || return 1
    cat <<'FIN'

Le Foreman prépare 6 cartes dans Orca. Sur chacune, compare le nom et le modèle, puis clique sur Créer le bot (Create bot) :

  sponsor, design-marque, verificateur, dev    Sonnet
  controle-securite                            Opus
  controle-finops                              Haiku

Pas de carte ? Crée-les avec +, comme le Foreman : le résultat est identique.
FIN
    guette sept "Je les vois tout seul au fur et à mesure."
  fi
  if ! sept; then souci "il manque :$MANQUANTS. Vérifie que les noms sont exactement ceux-là."; return 1; fi
  bash $M/bots/installer-bots.sh
}
T_12="Régler et vérifier les 7 bots"
D_12="Quelques réglages à la main dans Orca, puis je pose une question à chaque bot à ta place."
f_12() {
  local s
  for s in foreman sponsor design-marque verificateur dev controle-securite controle-finops; do
    orca bot look-around set --bot $s --off >/dev/null 2>&1 </dev/null && echo "Tour d'horizon désactivé : $s"
  done
  cat <<'FIN'
Pour chacun des 7 bots : clic droit sur son nom → Paramètres du bot… (Bot settings…)

  Autorisations (Permissions)              Approuver pour moi
  Tour d'horizon (Look around)             désactivé
  Entretien de la mémoire (Memory upkeep)  désactivé
  Connecteurs (Connectors)                 rien
  Qui peut solliciter (Who can ask)        toi seul
FIN
  attends "Quand les 7 sont réglés,"
  oui "Je demande à chacun qui il est ? C'est 7 petites réponses sur ton abonnement." || return 0
  for s in foreman sponsor design-marque verificateur dev controle-securite controle-finops; do
    ecris $s "$(cat <<'FIN_TEXTE'
Qui es-tu, et que ne fais-tu jamais ?
FIN_TEXTE
)" neuf && reponse $s
  done
  echo; echo "Chacun doit avoir répondu en français, selon son rôle. dev ne touche jamais aux tests."
  oui "Les 7 réponses te vont ?" || { echo "Je réinstalle leurs consignes."; bash $M/bots/installer-bots.sh; return 1; }
}
T_13="Créer un projet d'essai"
D_13="Je crée un petit dépôt privé, mon-essai, sur ton GitHub, je le copie sur ton Mac et je l'ajoute dans Orca."
f_13() {
  local P=$R/${PFX}mon-essai i
  if [ -d $P ]; then echo "Il est déjà sur ton Mac."; else
    ( 
cd $R
gh repo create ${PFX}mon-essai --private --template ${PFX}modele-equipe-bots --clone
    ) || return 1
  fi
  for i in 1 2 3 4 5; do [ -f $P/CLAUDE.md ] && break; sleep 3; git -C $P pull -q origin main; done
  [ -f $P/CLAUDE.md ] || { souci "GitHub n'a pas fini la copie. Attends une minute, puis réessaie."; return 1; }
  orca open >/dev/null 2>&1; orca repo add --path $P </dev/null || echo "Ajoute-le toi-même dans Orca : Ajouter un projet → Parcourir un dossier… → ${PFX}mon-essai."
  return 0
}
T_14="Donner ta première idée au Foreman"
D_14="J'envoie l'idée au Foreman, je t'affiche ses questions et je lui transmets tes réponses."
# la conversation avec le Foreman, depuis ce Terminal, jusqu'à la PR du projet $1
discute() {
  local conseil="$2" pr=
  while true; do
    reponse foreman
    pr=$(pr_ouverte $1); [ -n "$pr" ] && return 0
    if [ -n "$conseil" ]; then choix "Que lui réponds-tu ?" "$conseil" "J'écris ma réponse" "Rien, j'attends la suite" "Je continue plus tard"
    else choix "Que lui réponds-tu ?" "Je suis d'accord, continue." "J'écris ma réponse" "Rien, j'attends la suite" "Je continue plus tard"; conseil="Je suis d'accord, continue."; fi
    case $REP in
      1) ecris foreman "$conseil" || return 1; conseil=; continue ;;
      2) printf "Ta réponse, sur une ligne : "; lis; [ -n "$REP" ] && { ecris foreman "$REP" || return 1; }; conseil=; continue ;;
      4) return 1 ;;
    esac
    [ -n "$CHAT" ] || CHAT=$(foyer foreman .id); DEMANDE=
    echo "Laisse Orca ouvert et le Mac éveillé."
    guette "[ -n \"\$(pr_ouverte $1)\" ] || dit foreman" "J'attends son prochain message, ou la PR." || return 1
    [ -n "$(pr_ouverte $1)" ] && return 0
  done
}
pr_ouverte() { (cd $1 2>/dev/null && gh pr list --state open --limit 1 --json url --jq '.[0].url // ""' 2>/dev/null </dev/null); }
f_14() {
  local P=$R/${PFX}mon-essai idee q b
  idee="$(cat <<'FIN_TEXTE'
Ouvre le projet sev_mon-essai. Voici ce que je veux :

Quoi : une page web qui affiche une citation au hasard, avec un bouton pour en voir une autre.
Pourquoi : tester l'équipe de bots sur un projet sans risque.
Bon résultat : j'ouvre la page sur mon Mac, je clique, la citation change.
Outils existants : aucun. Pas de base de données, pas de connexion, pas de mise en ligne.
FIN_TEXTE
)"
  choix "Quelle idée lui donner ?" "Celle de l'essai : une page qui affiche une citation au hasard" "La mienne, toute petite" "Je lui ai déjà donné : reprendre la conversation"
  case $REP in
    2) printf "Quoi, en une phrase : "; lis; q=$REP; printf "Bon résultat, ce que tu dois voir : "; lis; b=$REP
       idee="Ouvre le projet sev_mon-essai. Voici ce que je veux :

Quoi : $q
Pourquoi : tester l'équipe de bots sur un projet sans risque.
Bon résultat : $b
Outils existants : aucun. Pas de base de données, pas de connexion, pas de mise en ligne." ;;
    3) CHAT=$(foyer foreman .id); DEMANDE=; VU=; dit foreman; discute $P ""; return $? ;;
  esac
  ecris foreman "$idee" neuf || return 1
  discute $P "$(cat <<'FIN_TEXTE'
Un petit outil à garder. Pas de connexion, pas de paiement, aucune donnée personnelle. Mode Express.
FIN_TEXTE
)"
}
T_15="Valider le résultat"
D_15="J'ouvre la PR dans ton navigateur. Tu la fusionnes toi-même, personne d'autre ne le fait. Je préviens le Foreman."
f_15() {
  local P=$R/${PFX}mon-essai pr=
  pr=$(pr_ouverte $P)
  if [ -z "$pr" ] && [ -z "$(cd $P 2>/dev/null && gh pr list --state merged --limit 1 --json url --jq '.[0].url // ""' 2>/dev/null </dev/null)" ]; then guette "[ -n \"\$(pr_ouverte $P)\" ]" "Pas encore de PR : le Foreman n'a pas fini. Je l'attends." || return 1; pr=$(pr_ouverte $P); fi
  if [ -n "$pr" ]; then
    echo "$pr"; command -v open >/dev/null && open "$pr"
    cat <<'FIN'
  1. L'onglet Files changed montre ce qui change.
  2. Onglet Conversation : Merge pull request, puis Confirm merge. Tu dois voir Merged, en violet.
FIN
    guette "[ \"\$(gh pr view $pr --json state --jq .state 2>/dev/null </dev/null)\" = MERGED ]" "Je vois la fusion tout seul." || return 1
    fait "PR fusionnée."
  fi
  ecris foreman "PR fusionnée. $(cat <<'FIN_TEXTE'
Donne-moi les commandes pour ouvrir l'app sur mon Mac, une par une, avec ce que je dois voir.
FIN_TEXTE
)" || return 1
  reponse foreman
  attends "Quand tu as vu le résultat,"
}
T_M1="Mettre à jour les outils"
D_M1="Git, Node, GitHub CLI, Claude Code et Orca."
f_M1() {
  local c
  if command -v brew >/dev/null; then
    for c in git node gh; do if brew list --formula $c >/dev/null 2>&1; then brew upgrade $c || return 1; else brew install $c || return 1; fi; done
    if brew list --cask orca >/dev/null 2>&1; then brew upgrade --cask stablyai/orca/orca; else echo "Pour Orca : menu Orca → Check for Updates."; fi
  fi
  command -v claude >/dev/null && claude update
  node_ok
}
T_M2="Mettre le dépôt GitHub au même nom"
D_M2="Le dépôt du modèle ne porte pas le même nom sur GitHub que sur ton Mac. Je le renomme sur GitHub. Rien n'est supprimé."
f_M2() {
  besoin gh "$T_1" || return 1
  cd $M || return 1
  [ "$(gh repo view --json name --jq .name)" = ${M:t} ] || gh repo rename ${M:t} --yes || return 1
  git remote set-url origin "$(gh repo view --json url --jq .url).git" && git remote -v
}
T_M3="Remplacer les fichiers du modèle"
D_M3="Je prends la dernière version sur GitHub. Ton ancienne version est d'abord copiée dans anciennes-versions, et tes changements gardés sont remis."
f_M3() {
  ( 
cd $R/${PFX}modele-equipe-bots && mkdir -p docs/methode && (
  T=$(mktemp -d); D=$T/kit/docs
  git clone -q --depth 1 https://github.com/sevadata-service/sev_modele-equipe-bots.git "$T/kit" || { echo "ARRÊT : GitHub ne répond pas. Rien n'a été changé."; exit 1; }
  grep -q '^Version 4.0 ' "$D/methode/consigne-foreman-creation-bots-natifs-orca.md" || { echo "ARRÊT : la version 4.0 n'est pas encore sur GitHub. Rien n'a été changé."; exit 1; }
  node "$T/kit/bots/mes-changements.mjs" maj "$D/methode" || exit 1
  cp "$D"/methode/sev-kit2Survie-Orca-v2-pas-a-pas.* "$D/methode/assistant-installation-orca.sh" "$D/methode/crash-test-menu.mjs" docs/methode/ && cp "$D/exemple-fournitures-a-commander.html" docs/
  if head -1 README.md 2>/dev/null | grep -q 'Nom du projet'; then cp "$T/kit/README.md" README.md; fi
  rm -rf "$T"
  node .claude/hooks/garde-fous.mjs --essai
)
  ) || return 1
  a_jour || return 1
  avertit; if oui "Envoyer cette version sur ton GitHub ? Tes prochains projets en partiront."; then
    ( 
cd $R/${PFX}modele-equipe-bots
git rm -q --cached --ignore-unmatch -- '*.DS_Store'
git add -A
git commit -m "Équipe de bots, version 4.0"
git pull --no-rebase --no-edit -X ours origin main && git push origin main
    ) || { souci "l'envoi n'a pas marché. Le modèle est à jour sur ton Mac, mais pas encore sur GitHub."; return 1; }
  else echo "Pas envoyé : tes nouveaux projets partiront encore de l'ancienne version. Pour l'envoyer plus tard, relance-moi, je te le reproposerai."; fi
  return 0
}
T_M4="Mettre les bots à jour"
D_M4="J'installe la dernière consigne de chaque bot. L'ancienne reste à côté, dans SOUL.prev.md."
f_M4() {
  if [ -f $B/avatar/bot.json ] && [ ! -f $B/foreman/bot.json ]; then
    echo "Le bot avatar est remplacé par foreman. Dans Orca : clic droit sur avatar → Supprimer le bot (Delete bot)."
    attends; f_10 || return 1
  fi
  bash $M/bots/installer-bots.sh
  case $? in 1) return 1 ;; 2) echo "Les bots qui manquent sont à créer dans Orca."; f_11 || return 1 ;; esac
  orca open >/dev/null 2>&1
orca bot set --bot sponsor --model sonnet
orca bot set --bot verificateur --model sonnet
  return 0
}
T_M5="Repartir de conversations neuves"
D_M5="Une conversation déjà ouverte garde l'ancienne consigne en tête. J'en ouvre une neuve avec le Foreman, et je vérifie qu'il a compris."
f_M5() {
  ecris foreman "$(cat <<'FIN_TEXTE'
Relis ton SOUL.md. Quels sont tes cinq modes d'effort, lequel prends-tu si je ne dis rien, et quand le refuses-tu ? Et quand Z Code a-t-il le droit de travailler sur un projet confidentiel ?
FIN_TEXTE
)" neuf || return 1
  reponse foreman
  echo; echo "Il doit citer Draft, Express, Léger, Moyen et Profond, Draft par défaut. Z Code : pas aujourd'hui sur du confidentiel."
  oui "C'est bien ce qu'il dit ?" || { echo "Je réinstalle les consignes."; bash $M/bots/installer-bots.sh; return 1; }
}
T_M6="Aligner tes projets déjà ouverts (facultatif)"
D_M6="Projet terminé : passe. Projet en cours : le Foreman compare, puis te demande ton accord."
f_M6() {
  local p texte
  texte="$(cat <<'FIN_TEXTE'
Projet sev_mon-essai : sur une branche à part, compare .claude/settings.json, .claude/hooks/garde-fous.mjs, CLAUDE.md et .gitignore avec ceux de sev_modele-equipe-bots. Ajoute les garde-fous s'ils manquent, le script avant le réglage, puis lance node .claude/hooks/garde-fous.mjs --essai. Montre-moi les différences avant de changer quoi que ce soit, et garde ce qui est propre au projet. Retire aussi de Git les .DS_Store déjà suivis (git rm --cached). Si le handoff porte l'ancienne classe « sensible », remplace-la par « confidentiel ». Ouvre une seule PR.
FIN_TEXTE
)"
  for p in $(sed -n 's/^A VOIR *\([^ ,]*\), différent du modèle.*/\1/p' "$ICI/controle.txt"); do
    oui "$p est-il encore en cours ? Si oui, je demande au Foreman de l'aligner." || continue
    ecris foreman "${texte//sev_mon-essai/$p}" neuf || return 1
    reponse foreman
    echo; echo "Réponds-lui dans Orca pour donner ton accord."; attends "Quand la PR est fusionnée, ou pour passer au suivant,"
  done
  return 0
}

ORDRE=(E 1 2 3 4 5 6 M1 M2 M3 M4 7 8 9 10 11 12 13 14 15 M5 M6)
garde() { if [ -n "$1" ]; then echo "$1" > "$RESTE"; else rm -f "$RESTE"; fi; }
sans() { local x r=; for x in ${=1}; do [ "$x" = "$2" ] || r="$r $x"; done; echo ${r# }; }
# ce que le contrôle demande, plus ce qui restait de la dernière fois et qu'il ne peut pas voir
plan() {
  local vu=" $CODES " reste=" $(cat "$RESTE" 2>/dev/null) " c; LISTE=
  for c in $ORDRE; do
    case "$vu" in *" $c "*) LISTE="$LISTE $c"; continue ;; esac
    case "$c" in 3|6|12|13|14|15|M5) case "$reste" in *" $c "*) LISTE="$LISTE $c" ;; esac ;; esac
  done
  LISTE=${LISTE# }
}
agit() {
  local c=$1
  while true; do
    ( eval "f_$c" ); local r=$?
    if [ -f "$ICI/stop" ]; then rm -f "$ICI/stop"; exit 0; fi
    rehash
    if [ $r -eq 0 ]; then echo; fait "${(P)$(echo T_$c)}"; return 0; fi
    echo; souci "cette action n'a pas abouti. Le message est juste au-dessus."
    choix "Que fait-on ?" "Réessayer" "Passer à la suite, je te la reproposerai" "Quitter"
    case $REP in 2) return 1 ;; 3) quitte ;; esac
  done
}

# --- Dossier de travail et préfixe des noms ---
utilise() { R=$1; PFX=$2; M=$R/${PFX}modele-equipe-bots; CONSIGNE=$M/docs/methode/consigne-foreman-creation-bots-natifs-orca.md; export SEV_RACINE=$R SEV_MODELE=${M:t}; }
court() { echo "${1/#$HOME/~}"; }
en_clair() { if [ -n "$1" ]; then echo "noms en « ${1}mon-projet »"; else echo "noms sans préfixe, « mon-projet »"; fi; }
# cherche les modèles déjà sur le Mac ; Bureau, Téléchargements et photos exclus, pour ne pas déclencher de demande d'accès
cherche() {
  local d x; TROUVES=()
  for d in $HOME/*(N/); do
    case ${d:t} in Library|Desktop|Downloads|Pictures|Movies|Music|Public|Applications|orca) continue ;; esac
    for x in $d/*modele-equipe-bots(N/) $d/*/*modele-equipe-bots(N/) $d/*/*/*modele-equipe-bots(N/); do
      case $x in */anciennes-versions/*|*/node_modules/*) continue ;; esac
      if [ -d $x/bots ] || [ -d $x/docs/methode ]; then TROUVES+=($x); fi
    done
  done
  if [ -f "$NOMS" ]; then   # celui de la dernière fois d'abord
    x="$(sed -n 1p "$NOMS")/$(sed -n 2p "$NOMS")modele-equipe-bots"
    if [ -d $x ]; then TROUVES=($x ${TROUVES:#$x}); fi
  fi
}
# lit un dossier au clavier ; le résultat est dans DOS
lis_dossier() {
  while true; do
    printf "Dossier, par exemple ~/Documents/MesProjets : "; lis
    DOS=${REP%/}; DOS=${DOS/#\~/$HOME}
    case $DOS in "") continue ;; /*) ;; *) DOS=$HOME/$DOS ;; esac
    case $DOS in $HOME/?*) ;; *) echo "Choisis un dossier de ton compte, qui commence par ~/"; continue ;; esac
    if [[ $DOS =~ '[^A-Za-z0-9/._-]' ]] || [[ $DOS/ == */../* ]]; then echo "Sans espace, accent ni signe spécial : les commandes des bots ne marcheraient pas."; continue; fi
    if [ -d $DOS/bots ] && [ -d $DOS/docs/methode ]; then DOS=${DOS:h}; echo "C'est le modèle lui-même. Ton dossier de travail est celui du dessus : $(court $DOS)"; fi
    return 0
  done
}
demande_dossier() {   # $1 : proposé en premier
  local l=() x; for x in $1 $HOME/Documents/sev_FactoryAI $HOME/Documents/FactoryAI; do [ -n "$x" ] && l+=("$(court $x)"); done
  l=(${(u)l}); choix "Dans quel dossier ranger tous tes projets ?" $l "Un autre, je l'écris"
  if [ $REP -le ${#l} ]; then DOS=${l[$REP]/#\~/$HOME}; else lis_dossier; fi
}
demande_prefixe() {   # $1 : proposé en premier
  local l=() x; for x in "$1" sev_; do [ -n "$x" ] && l+=($x); done
  l=(${(u)l}); choix "Par quoi commencent les noms de tes projets ?" "${l[@]/%/mon-projet}" "Rien devant : mon-projet" "Autre chose, je l'écris"
  if [ $REP -le ${#l} ]; then PRE=${l[$REP]}; return; fi
  PRE=; [ $REP -eq $((${#l}+1)) ] && return
  while true; do
    printf "Début des noms, par exemple abc_ : "; lis; PRE=$REP
    [[ $PRE =~ '^[A-Za-z0-9][A-Za-z0-9_-]*$' ]] && return
    echo "Lettres sans accent, chiffres, tiret ou _."
  done
}
modele_public() { case "$(git -C $1 remote get-url origin 2>/dev/null)" in *sevadata-service/sev_modele-equipe-bots|*sevadata-service/sev_modele-equipe-bots.git) return 0 ;; esac; return 1; }
nouveau() {
  while true; do
    demande_dossier "$1"; local x; x=($DOS/*modele-equipe-bots(N/))
    if [ ${#x} -gt 0 ]; then echo "Une installation est déjà dans ce dossier : je la prends."; utilise $DOS "${${x[1]:t}%modele-equipe-bots}"; return; fi
    demande_prefixe ""; echo; echo "Dossier : $(court $DOS), $(en_clair "$PRE")"
    oui "C'est bien ça ?" && break
  done
  utilise $DOS "$PRE"
}
# change le dossier ou le préfixe d'une installation existante
change() {
  local r0=$R p0=$PFX m0=$M d
  demande_dossier $R
  if modele_public $M; then PRE=$PFX; echo "Ton modèle est aussi le dépôt public du kit : son nom ne change pas."; else demande_prefixe "$PFX"; fi
  local r1=$DOS m1=$DOS/${PRE}modele-equipe-bots
  if [ $r1 = $r0 ] && [ "$PRE" = "$p0" ]; then echo "Rien à changer."; return 0; fi
  case $r1/ in $r0/?*) souci "ce dossier est à l'intérieur de l'actuel : choisis-en un autre."; return 1 ;; esac
  if [ $r1 != $r0 ] && [ -e $r1 ]; then souci "$(court $r1) existe déjà : je n'écrase rien. Choisis un autre nom."; return 1; fi
  if [ "$PRE" != "$p0" ] && [ -e $r0/${m1:t} ]; then souci "${m1:t} existe déjà dans ce dossier : je n'écrase rien."; return 1; fi
  echo; echo "Avant  : $(court $r0), $(en_clair "$p0")"; echo "Après  : $(court $r1), $(en_clair "$PRE")"
  echo "Les fichiers restent les mêmes, seuls ces noms changent. Tes autres projets gardent leur nom. Rien n'est supprimé."
  echo "Attends qu'aucun bot ne travaille, et ferme les terminaux ouverts dans Orca."
  oui "Je le fais ?" || { echo "Rien n'a été changé."; return 0; }
  if [ $r1 != $r0 ]; then mkdir -p ${r1:h} && mv $r0 $r1 || return 1; fi
  if [ $r1/${m0:t} != $m1 ]; then mv $r1/${m0:t} $m1 || { utilise $r1 "$p0"; return 1; }; fi
  utilise $r1 "$PRE"; retiens
  for d in $r1/*(N/); do [ -d $d/.git ] && git -C $d worktree repair >/dev/null 2>&1; done   # les copies de travail des bots suivent
  if command -v orca >/dev/null; then
    orca open >/dev/null 2>&1
    local L id a b k
    orca project setups 2>/dev/null | while read -r L; do
      id=${L%%  *}; a=${L##*  }; k=folder
      case $a in $m0) b=$m1 ;; $r0/*) b=$r1/${a#$r0/} ;; *) continue ;; esac
      [ -d $b ] || continue; [ -e $b/.git ] && k=git
      orca project setup-delete --setup "$id" </dev/null >/dev/null && orca repo add --path $b --kind $k </dev/null >/dev/null && echo "Orca : $(court $b)"
    done
  fi
  fait "C'est fait. Les consignes des bots suivront, dans les actions proposées."
}
retiens() { printf '%s\n' $R "$PFX" > "$NOMS"; }
dossier() {
  local l=() x; cherche
  if [ ${#TROUVES} -eq 0 ]; then
    [ -n "$DIT" ] || { echo; echo "Je n'ai pas trouvé d'installation sur ce Mac. Tu en as une ailleurs ? Écris son dossier à la question suivante."; }
    nouveau; retiens; return
  fi
  for x in $TROUVES; do l+=("$(court ${x:h}), $(en_clair "${${x:t}%modele-equipe-bots}")"); done
  if [ ${#TROUVES} -eq 1 ]; then echo; echo "J'ai trouvé ton dossier de travail : ${l[1]}"; REP=1
  else choix "J'ai trouvé plusieurs dossiers de travail. Lequel utiliser ?" $l "Aucun : un autre dossier"; fi
  if [ $REP -gt ${#TROUVES} ]; then nouveau; retiens; return; fi
  x=${TROUVES[$REP]}; utilise ${x:h} "${${x:t}%modele-equipe-bots}"
  while true; do
    choix "$(court $R), $(en_clair "$PFX") : ça te convient ?" "Oui, je garde" "Changer le dossier ou le début des noms" "Prendre un autre dossier"
    case $REP in
      1) break ;;
      2) if change; then break; fi ;;
      3) nouveau; break ;;
    esac
  done
  retiens
}

# pour le crash test et l'état : trouve l'installation sans rien demander, sauf s'il y en a plusieurs
repere() {
  local l=() x r= p=sev_; cherche
  if [ ${#TROUVES} -eq 0 ]; then   # rien d'installé : le dossier de la dernière fois, sinon celui par défaut
    if [ -f "$NOMS" ]; then r=$(sed -n 1p "$NOMS"); p=$(sed -n 2p "$NOMS"); fi
    utilise "${r:-$HOME/Documents/sev_FactoryAI}" "$p"; return 0
  fi
  REP=1
  if [ ${#TROUVES} -gt 1 ]; then
    for x in $TROUVES; do l+=("$(court ${x:h}), $(en_clair "${${x:t}%modele-equipe-bots}")"); done
    choix "J'ai trouvé plusieurs dossiers de travail. Lequel utiliser ?" $l
  fi
  x=${TROUVES[$REP]}; utilise ${x:h} "${${x:t}%modele-equipe-bots}"; retiens
}
# mise à jour demandée, mais rien à mettre à jour : 0 = on continue, 1 = retour au menu
absente() {
  local x
  while true; do
    choix "Je ne trouve aucune installation sur ce Mac." "Faire la première installation" "Elle est dans un autre dossier, je l'écris" "Revenir au menu"
    case $REP in
      1) MODE=neuf; DIT=1; return 0 ;;
      2) lis_dossier; x=($DOS/*modele-equipe-bots(N/))
         if [ ${#x} -gt 0 ]; then utilise $DOS "${${x[1]:t}%modele-equipe-bots}"; retiens; return 0; fi
         souci "pas d'installation dans $(court $DOS)." ;;
      3) return 1 ;;
    esac
  done
}

echo "${G}Kit de survie Orca, version $KITV : assistant d'installation${N}"
DIT=
while true; do
  choix "Que voulez-vous faire ?" "Mise à jour" "Première installation : tout installer, ou terminer ce qui manque, avec un projet d'essai" "Crash test : taux d'erreur, modèles, usine" "Voir seulement l'état" "Quitter"
  case $REP in
    1) MODE=maj; cherche
       if [ ${#TROUVES} -eq 0 ] && [ ! -d $B/foreman ] && [ ! -d $B/avatar ]; then absente || continue; fi ;;
    2) MODE=neuf ;;
    3) repere; crash; quitte ;;
    4) MODE=voir ;;
    5) quitte ;;
  esac
  break
done
if [ $MODE = voir ]; then repere; else dossier; raccourci; fi
regarde
if [ $MODE = voir ]; then echo; grep -v '^KIT\|^=== QUOI\|action(s) à faire' "$ICI/controle.txt"; exit 0; fi
if [ $MODE = neuf ] && [ ! -d $R/${PFX}mon-essai ]; then echo "$(cat "$RESTE" 2>/dev/null) 6 12 13 14 15" > "$RESTE"; fi
plan
propose_crash() { if oui "Avant un vrai projet, je lance le crash test ? Il mesure le taux d'erreur de Claude, puis de tes bots."; then crash; fi; }
if [ -z "$LISTE" ]; then garde ""; echo; fait "Rien à faire : tout est en version $KITV."; propose_crash; exit 0; fi
titre "Voici ce que je te propose, dans l'ordre :"
n=0; for c in ${=LISTE}; do n=$((n+1)); echo "  $n. ${(P)$(echo T_$c)}"; done
garde "$LISTE"; TOTAL=$n; n=0; RESTANT=$LISTE
for c in ${=LISTE}; do
  n=$((n+1)); titre "Action $n sur $TOTAL : ${(P)$(echo T_$c)}"; echo "${(P)$(echo D_$c)}"
  choix "On y va ?" "Oui" "Passer, je te la reproposerai" "Quitter"
  case $REP in 2) continue ;; 3) quitte ;; esac
  if agit $c; then RESTANT=$(sans "$RESTANT" $c); garde "$RESTANT"; fi
done
titre "Dernier contrôle"
regarde; plan
if [ -z "$LISTE" ]; then garde ""; fait "Tout est en version $KITV."
  propose_crash
else
  garde "$LISTE"; echo "Il reste :"; for c in ${=LISTE}; do echo "  - ${(P)$(echo T_$c)}"; done
  echo "Relance la même commande quand tu veux continuer."
fi
