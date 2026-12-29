# Sev Kit de survie Orca, version 2 : le pas à pas

Version du 26/12/2026, pour un Mac. Aucune connaissance technique demandée.

Commence par le contrôle de départ : il te dit quoi faire.

## Le trajet

| Parcours | Dans l'ordre |
|---|---|
| **Pas à pas** : rien n'est installé, ou pas tout | Contrôle de départ, puis étapes 1 à 16 |
| **Mise à jour** : une configuration existe déjà | Contrôle de départ, puis les MAJ qu'il cite, MAJ 5 et MAJ 7 |
| **Bonus 1 à 3** | Facultatifs |

Pour chaque nouveau projet : étapes 13 à 15.

## À savoir

### Les dossiers

| Dossier | Ce qu'il contient | Qui le remplit |
|---|---|---|
| `Téléchargements` | Les 3 fichiers téléchargés à l'étape 7 ou à MAJ 3, et tes anciens fichiers mis de côté | Toi |
| `Documents/sev_FactoryAI` | Tous tes projets, un dossier chacun | Les commandes |
| `Documents/sev_FactoryAI/sev_modele-equipe-bots` | Le modèle : les consignes des bots et les règles | Les commandes |
| `.orca/bots` (caché) | Les bots, tels qu'Orca les utilise | Orca et le script |

**Une règle de nom :** tous les dépôts commencent par `sev_`, par exemple `sev_mon-essai`. Le dossier sur ton Mac porte le même nom.

**Tu ne déplaces aucun fichier à la main.** Tu les télécharges, les commandes les rangent.

### Six mots à connaître

| Mot | En clair |
|---|---|
| **Dépôt** (repo) | Un dossier de projet suivi par Git, avec une copie sur GitHub |
| **main** | La version officielle du projet |
| **Branche** | Une copie de travail, à part de la version officielle |
| **PR** (pull request) | La demande « voici mon travail, on l'ajoute à la version officielle ? » |
| **Fusionner** (merge) | Répondre oui à cette demande |
| **Worktree** | Un dossier séparé où un bot travaille sur sa branche, sans gêner les autres |

---

## Contrôle de départ. Voir ce qui existe déjà

Commence toujours ici. Cette commande **ne modifie rien** : elle te dit quoi faire.

**Fais**, dans le Terminal, copie tout le bloc :

```bash
(
V=3.2
C=docs/methode/consigne-foreman-creation-bots-natifs-orca.md
T=$(mktemp -d); touch $T/i $T/m; W=$T/w; mkdir $W
ok() { echo "OK       $1"; }
manque() { echo "MANQUE   $1  -> étape $2"; echo $2 >>$T/i; }
ancien() { echo "ANCIEN   $1  -> MAJ ${2#M}"; echo $2 >>$T/m; }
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
R=~/Documents/sev_FactoryAI
for v in _Sev_FactoryAI sev_FactoyAI; do
  if [ -d ~/Documents/$v ]; then ancien "nom du dossier $v" M2; [ -d $R ] || R=~/Documents/$v; fi
done
M=$R/sev_modele-equipe-bots
for v in _sev_modele-equipe-bots modele-equipe-bots; do
  if [ -d $R/$v ]; then ancien "nom du dépôt $v" M2; [ -d $M ] || M=$R/$v; fi
done
J=
if [ ! -d $M ]; then manque "dépôt modèle" 7
else
  ok "dépôt modèle"; cd $M
  if [ -n "$G" ] && [ -d .git ]; then
    case "$(git remote get-url origin 2>/dev/null)" in */sev_modele-equipe-bots|*/sev_modele-equipe-bots.git) ;; *) ancien "adresse GitHub du modèle" M2 ;; esac
  fi
  if [ ! -f $C ]; then
    if [ -n "$(find docs/methode bots -name '*.md' 2>/dev/null)" ]; then ancien "consigne d'avant la 2.5" M3; else manque "les 3 fichiers de la méthode" 7; fi
  elif ! grep -q "^Version $V " $C; then
    ancien "équipe en $(grep -oE -m1 '^Version [0-9]+[.][0-9]+' $C | tr V v), la dernière est la $V" M3
  else
    J=1; if [ -f docs/methode/origine-${C##*/} ]; then ok "consigne en version $V, avec tes changements"; else ok "consigne en version $V"; fi
    for f in fiches-roles-equipe-bots-orca.md bible-projet-modele.md; do
      if [ ! -f docs/methode/$f ]; then manque "$f" 7; elif ! grep -q "Version $V " docs/methode/$f; then ancien "$f" M3; fi
    done
    (cd $W && awk '
/^<!-- fichier: .* -->$/ { f = $3; next }
f != "" && !o && /^````/ { o = 1; system("mkdir -p \"$(dirname \"" f "\")\""); printf "" > f; next }
o && /^````$/ { close(f); f = ""; o = 0; next }
o { print > f }
' $M/$C)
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
    { cat $M/bots/$s.md; echo; cat $M/bots/regles-communes.md; } >$T/soul
    cmp -s $T/soul $B/$s/SOUL.md || ancien "consigne installée de $s" M4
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
  if [ -n "$x" ]; then voir "$p, différent du modèle :$x  -> MAJ 6, facultatif"; else ok "$p"; fi
done <<FIN
$(find $R -mindepth 2 -maxdepth 2 -name bots -type d 2>/dev/null | sed 's#/bots$##' | grep -v 'modele-equipe-bots$' | sort)
FIN
[ $n -eq 0 ] && echo "Aucun projet créé avec le modèle."

echo "--- Facultatif, bonus 1"
grep -q '"tavily"' ~/.claude.json 2>/dev/null && ok "Tavily" || echo "ABSENT   Tavily"
command -v vibe >/dev/null && ok "Mistral Vibe" || echo "ABSENT   Mistral Vibe"
[ -d /Applications/ZCode.app ] && ok "Z Code" || echo "ABSENT   Z Code"

echo "--- Non lisible par une commande"
voir "réglages d'Orca (étape 6), réglages et modèle de chaque bot (étape 12)"

echo; echo "=== QUOI FAIRE"
A=$(sort -un $T/i | awk '$1 <= 5' | tr '\n' ' ')
grep -q M3 $T/m && echo M4 >>$T/m
Z=$(sort -u $T/m | tr '\n' ' ')
F=$(sort -un $T/i | awk -v m="$Z" '$1 > 5 && (m !~ /M3/ || $1 >= 10)' | tr '\n' ' ')
P="onglet « Pas à pas »"
[ -z "$A$Z$F" ] && [ ! -s $T/d ] && echo "Rien : tout est en version $V."
[ -s $T/d ] && echo "- $(wc -l <$T/d | tr -d ' ') fichier(s) en essai. Garde ou annule : onglet « Orchestration », chapitre 5"
[ -n "$A" ] && echo "- $P, étapes : $A"
[ -n "$Z" ] && echo "- onglet « Mise à jour » : $(echo $Z | sed 's/ *$//; s/M/MAJ /g; s/ MAJ/, MAJ/g')"
case "$F" in "") ;; *1[01]*) echo "- $P, à partir de l'étape ${F%% *}, dans l'ordre" ;; *) echo "- $P, étapes : $F" ;; esac
[ -n "$Z" ] && echo "- onglet « Mise à jour », pour finir : MAJ 5, puis MAJ 7"
rm -rf "$T"
)
```

**Tu dois voir** une liste de lignes, puis `=== QUOI FAIRE`. C'est cette fin qui compte.

| Mot | Ce que ça veut dire | Quoi faire |
|---|---|---|
| `OK` | En place et à jour | Rien |
| `MANQUE` | Pas encore installé | L'étape indiquée, onglet « Pas à pas » |
| `ANCIEN` | Une configuration d'avant est là, à mettre à jour | La MAJ indiquée, onglet « Mise à jour » |
| `ESSAI` | Un changement que tu testes, pas encore gardé | Garde-le ou annule-le, onglet « Orchestration », chapitre 5 |
| `A VOIR` | À regarder toi-même | Rien d'urgent |
| `ABSENT` | Un renfort facultatif | Rien, ou le bonus 1 |

**Bon à savoir :**

- **Fais l'étape 6 dans tous les cas** à la première installation : la commande ne lit pas les réglages d'Orca.
- Un changement que tu as gardé fait partie de ta référence : le contrôle dit `OK`, et une mise à jour ne l'efface pas.

**Sinon :** `command not found` au milieu de la liste, ou pas de `=== QUOI FAIRE` : le bloc n'a pas été copié en entier. Recommence.

- [ ] Contrôle de départ fait

---

# Les outils : étapes 1 à 6

## Étape 1. Homebrew, Git, Node et GitHub CLI

**1.1. Homebrew.** Si le contrôle de départ dit `OK brew`, passe au 1.2.

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

Tape ton mot de passe, puis `Entrée` quand il le demande. À la fin, un paragraphe **Next steps** affiche des lignes à copier : **copie-les et lance-les**. Puis ferme le Terminal et rouvre-le.

**1.2. Les trois outils :**

```bash
brew install git node gh
```

**Vérifie :**

```bash
git --version; node --version; gh --version
```

**Tu dois voir** trois numéros de version. Celui de Node doit être au moins `v22.20`.

**Sinon :**

- `command not found: brew` : les lignes de **Next steps** n'ont pas été lancées, ou le Terminal n'a pas été rouvert.
- Node trop ancien : `brew upgrade node`.

- [ ] Étape 1 faite

## Étape 2. Te connecter à GitHub

**2.1. La connexion.** Si le contrôle de départ dit `OK connexion GitHub`, passe au 2.2.

```bash
gh auth login --hostname github.com --git-protocol https --web
```

1. S'il demande « Authenticate Git with your GitHub credentials? », réponds `Y`.
2. Il affiche un code du type `ABCD-1234`. Copie-le et appuie sur `Entrée`.
3. Le navigateur s'ouvre : connecte-toi avec le compte `sevadata-service`, colle le code, clique sur **Authorize**.

**2.2. Le mode HTTPS.** À lancer dans tous les cas, sans danger.

```bash
gh config set git_protocol https -h github.com
gh auth setup-git
```

**2.3. Ton identité.** Si le contrôle de départ dit `OK email Git`, passe à la vérification.

1. Ouvre [github.com/settings/emails](https://github.com/settings/emails).
2. Copie l'adresse qui se termine par `@users.noreply.github.com`. Elle évite de publier ta vraie adresse.
3. Colle la commande, **remplace `ADRESSE`** par cette adresse en gardant les guillemets, puis `Entrée` :

```bash
git config --global user.email "ADRESSE"
```

```bash
git config --global user.name "sevadata"
```

**Vérifie :**

```bash
gh auth status; git config --global user.email
```

**Tu dois voir** `Logged in to github.com`, `Git operations protocol: https`, puis ton adresse noreply.

- [ ] Étape 2 faite

## Étape 3. Claude Code

Il faut un abonnement Claude payant : l'offre gratuite ne donne pas accès à Claude Code ([source](https://code.claude.com/docs/en/setup)).

**3.1. Installer**, si le contrôle de départ ne dit pas `OK Claude Code` :

```bash
curl -fsSL https://claude.ai/install.sh | bash
```

Rien ne s'affiche pendant le téléchargement, c'est normal. Ensuite, ferme le Terminal et rouvre-le.

**3.2. Se connecter :**

```bash
claude
```

1. Si le navigateur s'ouvre, connecte-toi avec ton compte Claude et autorise l'accès.
2. S'il demande si tu fais confiance au dossier, accepte.
3. **Tu dois voir** une zone où écrire un message. C'est bon.
4. Écris `/exit` puis `Entrée` pour sortir.

**Sinon :** `command not found: claude` après réouverture du Terminal : suis la [page de dépannage](https://code.claude.com/docs/en/troubleshoot-install).

- [ ] Étape 3 faite

## Étape 4. Les 9 commandes de la méthode

**Fais :**

```bash
npx skills add naiersaidane/claude-mastery --skill '*' -g -a claude-code
```

Si une question s'affiche, réponds `y` ou appuie sur `Entrée`.

**Vérifie :**

```bash
ls ~/.claude/skills
```

**Tu dois voir**, parmi d'autres noms éventuels : `branche cadre design illustre interroge investigue livre planifie verifie`.

- [ ] Étape 4 faite

## Étape 5. Orca

**5.1. Installer**, si le contrôle de départ ne dit pas `OK Orca` :

1. Menu Pomme (en haut à gauche de l'écran) → **À propos de ce Mac**. Regarde la ligne **Puce** ou **Processeur**.
2. Télécharge la bonne version : [puce Apple M1, M2, M3…](https://github.com/stablyai/orca/releases/latest/download/orca-macos-arm64.dmg) ou [processeur Intel](https://github.com/stablyai/orca/releases/latest/download/orca-macos-x64.dmg).
3. Ouvre le fichier téléchargé et glisse **Orca** dans **Applications**.
4. Ouvre Orca. Si le Mac demande confirmation, clique sur **Ouvrir**.
5. Orca demande l'accès à ton dossier personnel : accepte. S'il propose d'importer `~/.claude`, accepte aussi.

**5.2. Mettre à jour**, si Orca était déjà installé : menu **Orca** (ou **Help**) → **Check for Updates**. Les bots demandent une version récente.

**5.3. Activer la commande `orca`**, si le contrôle de départ ne dit pas `OK commande orca` : dans Orca, `Cmd` + `,` ouvre les réglages. Va dans **Settings → General → Orca CLI** (en français : **Paramètres → Général → Orca CLI**) et clique sur **Register** / **Enregistrer**.

**Vérifie**, Orca étant ouvert :

```bash
orca status
```

**Tu dois voir** une réponse qui dit qu'Orca tourne, et pas `command not found`.

- [ ] Étape 5 faite

## Étape 6. Les réglages d'Orca

**À faire avant de créer le premier bot.** Sans ces réglages, un bot démarre en « accès complet » : il agit sans rien demander ([source](https://orca.dev/docs/bots/security)).

**Fais :** dans Orca, `Cmd` + `,`. La fenêtre a une **barre de recherche** : tape le mot de la colonne « Cherche », c'est plus sûr que de suivre les menus, qui changent selon les versions.

| Cherche | Mets | En français |
|---|---|---|
| `Language` | Français, si tu préfères | Langue |
| `permission` | **Auto**, appelé aussi **Approve for me** | Autorisations → **Approuver pour moi** |
| `awake` | **Agent** | Empêcher la mise en veille de l'ordinateur → Agent |
| `bots` | **Enable bots** activé | Activer les bots |
| `usage data` | **Désactivé** | Partager les données d'utilisation anonymes |
| `orchestration` | Active-la **si un interrupteur existe**. Sinon, rien à faire | Orchestration |

**Tu dois voir** une section **Bots** dans la barre de gauche d'Orca.

- [ ] Étape 6 faite

---

# Le modèle : étapes 7 à 9

Le modèle contient les consignes des bots. Chaque nouveau projet en est une copie.

## Étape 7. Télécharger 3 fichiers et créer le dépôt modèle

**7.1. Télécharger.** Dans Claude, ouvre le message qui accompagne ce guide. Télécharge ces 3 fichiers, **sans les renommer** :

1. `consigne-foreman-creation-bots-natifs-orca.md`
2. `fiches-roles-equipe-bots-orca.md`
3. `bible-projet-modele.md`

Laisse-les dans **Téléchargements**. La commande du 7.3 les rangera.

**7.2. Créer le dépôt modèle.** Si tu l'as déjà créé sous un ancien nom (`modele-equipe-bots`, `_sev_modele-equipe-bots`), ou si ton dossier parent s'appelle encore `_Sev_FactoryAI`, ne lance pas cette commande : c'est une mise à jour, fais MAJ 2.

```bash
mkdir -p ~/Documents/sev_FactoryAI
cd ~/Documents/sev_FactoryAI
gh repo create sev_modele-equipe-bots --private --add-readme --clone
```

**Tu dois voir** un lien `https://github.com/sevadata-service/sev_modele-equipe-bots`, puis `Cloning into 'sev_modele-equipe-bots'`.

**Sinon :** `Name already exists` : le dépôt existe déjà sur GitHub. S'il n'est pas sur ton Mac, récupère-le :

```bash
cd ~/Documents/sev_FactoryAI
gh repo clone sev_modele-equipe-bots
```

**7.3. Ranger les 3 fichiers :**

```bash
cd ~/Documents/sev_FactoryAI/sev_modele-equipe-bots && mkdir -p docs/methode
for f in consigne-foreman-creation-bots-natifs-orca.md fiches-roles-equipe-bots-orca.md bible-projet-modele.md; do
  if [ -f "docs/methode/$f" ]; then echo "DEJA LA   $f"
  else
    S=$(find ~/Downloads -maxdepth 1 -name "${f%.md}*.md" -exec grep -l 'Version 3.2' {} + | head -1)
    if [ -n "$S" ]; then cp "$S" "docs/methode/$f" && echo "RANGE     $f"; else echo "ABSENT    $f"; fi
  fi
done
```

**Tu dois voir** trois lignes `RANGE` ou `DEJA LA`.

**Sinon :** une ligne `ABSENT` : le fichier n'est pas dans Téléchargements, ou il a un autre nom. C'est peut-être aussi une ancienne version : il faut les derniers fichiers de ce dépôt. Télécharge-le à nouveau, puis relance la commande. Un ` (1)` ajouté à la fin du nom ne gêne pas.

- [ ] Étape 7 faite

## Étape 8. Fabriquer les fichiers des bots

Cette commande crée les fichiers des bots. Elle n'écrase rien : l'ancien `README.md` va dans Téléchargements.

**Fais :**

```bash
cd ~/Documents/sev_FactoryAI/sev_modele-equipe-bots
if head -1 README.md 2>/dev/null | grep -q 'modele-equipe-bots'; then mv README.md ~/Downloads/ancien-README-modele.md; fi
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
```

**Tu dois voir** 18 lignes, qui commencent par `cree :` (ou `existe deja` si tu relances) :

```text
bots/installer-bots.sh      bots/releve-usage.mjs       bots/regles-communes.md
bots/foreman.md             bots/sponsor.md             bots/design-marque.md
bots/verificateur.md        bots/dev.md                 bots/controle-securite.md
bots/controle-finops.md     .claude/settings.json       CLAUDE.md
.gitignore                  README.md                   Work/handoff-modele.md
bots/envoi-externe.sh      .claude/hooks/garde-fous.mjs
bots/mes-changements.mjs
```

**Sinon :** `can't open file` : le premier fichier n'est pas rangé, refais le 7.3.

Le Finder ne montre pas `.claude` et `.gitignore` : un nom qui commence par un point est caché. `Cmd` + `Maj` + `.` les affiche.

**Essaie les garde-fous.** Ce sont des contrôles automatiques : ils refusent une action interdite avant qu'un bot la fasse. Cette commande travaille dans un dossier temporaire, puis l'efface :

```bash
node ~/Documents/sev_FactoryAI/sev_modele-equipe-bots/.claude/hooks/garde-fous.mjs --essai
```

**Tu dois voir** 12 lignes `OK`, puis `Les garde-fous marchent : 12 essais sur 12.`

**Sinon :** une ligne `RATÉ` : copie-moi le résultat et ne lance pas encore de bot.

- [ ] Étape 8 faite

## Étape 9. Envoyer le modèle sur GitHub

**Fais :**

```bash
cd ~/Documents/sev_FactoryAI/sev_modele-equipe-bots
git rm -q --cached --ignore-unmatch -- '*.DS_Store'
git add -A
git commit -m "Équipe de bots natifs Orca"
git push origin main
gh repo edit --template
```

**Vérifie :**

```bash
gh repo view --json isTemplate,url
```

**Tu dois voir** `"isTemplate":true` et l'adresse du dépôt. Si tu ouvres cette adresse, tu vois les dossiers `bots`, `docs` et `Work`.

**Sinon :**

- `nothing to commit` : tout était déjà enregistré, ce n'est pas une erreur.
- `Please tell me who you are` : refais le 2.3, puis relance cette étape.
- `Host key verification failed` : refais le 2.2. Si l'erreur reste, lance la commande ci-dessous, puis relance cette étape.

```bash
git remote set-url origin https://github.com/sevadata-service/sev_modele-equipe-bots.git
```

- [ ] Étape 9 faite

---

# Les bots : étapes 10 à 12

Tu crées **un seul** bot, le Foreman. Il propose les 6 autres.

## Étape 10. Créer le Foreman

**10.1. Dans Orca.** Crée le Foreman. (Un bot `avatar` existe déjà ? C'est une mise à jour : fais d'abord MAJ 4.)

1. Barre de gauche, section **Bots** : clique sur **+**, puis **New bot** / **Nouveau bot**. Si un choix s'affiche, prends **Start from scratch** ou **Blank bot** (**Bot vierge**).
2. **Name** / **Nom** : écris `foreman`, exactement, en minuscules.
3. **Who it is and what it does** / **Qui il est et ce qu'il fait** : laisse vide. Le script du 10.2 s'en charge.
4. Vérifie la ligne qui dit où il tourne : ordinateur **ce Mac**, agent **Claude Code**, modèle **Opus**. Sinon, clique sur **Change** / **Modifier**.
5. Clique sur **Create** / **Créer**.

Le Foreman s'ouvre et te salue. **Ne lui réponds pas encore.**

**10.2. Installer sa consigne**, dans le Terminal :

```bash
bash ~/Documents/sev_FactoryAI/sev_modele-equipe-bots/bots/installer-bots.sh
```

**Tu dois voir :**

```text
foreman : consigne installée
À créer dans Orca : sponsor design-marque verificateur dev controle-securite controle-finops
```

La deuxième ligne n'est pas une erreur : les 6 autres viennent à l'étape 11.

**Sinon :** si `foreman` est dans la liste « À créer », son nom n'est pas exactement `foreman`. Regarde les noms avec `ls ~/.orca/bots`. Supprime le mauvais bot dans Orca (clic droit → **Delete bot** / **Supprimer le bot**), recrée-le, puis relance la commande.

- [ ] Étape 10 faite

## Étape 11. Faire créer les 6 autres

**11.1.** Dans Orca, ouvre `foreman` et colle ce message :

```text
Relis ton SOUL.md, puis construis l'équipe, comme il le dit.
```

**11.2.** Il affiche 6 cartes. Sur chacune, compare le nom et le modèle avec ce tableau, puis clique sur **Create bot** / **Créer le bot** :

| Nom exact | Son rôle | Modèle |
|---|---|---|
| `sponsor` | Écrit le besoin et le plan, puis livre | Sonnet |
| `design-marque` | Nom, ton, écrans, lancement | Sonnet |
| `verificateur` | Écrit les tests et vérifie | Sonnet |
| `dev` | Écrit le code | Sonnet |
| `controle-securite` | Cherche les failles, peut bloquer | Opus |
| `controle-finops` | Surveille les coûts | Haiku |

Sponsor et Vérificateur passent eux-mêmes en Opus pour le travail de fond. Si le modèle est faux, clique sur **Edit** / **Modifier** avant de créer.

**11.3.** Écris au Foreman :

```text
Les 6 cartes sont acceptées. Installe les consignes et donne-moi le tableau.
```

**11.4. Vérifie toi-même**, dans le Terminal. Tu peux relancer cette commande sans risque :

```bash
bash ~/Documents/sev_FactoryAI/sev_modele-equipe-bots/bots/installer-bots.sh
```

**Tu dois voir**, en dernière ligne : `Les 7 bots ont leur consigne.`

**Sinon :**

- `À créer dans Orca : …` : ces bots manquent ou ont un autre nom. Crée-les à la main comme à l'étape 10.1, avec le nom et le modèle du tableau, puis relance.
- Le Foreman n'affiche aucune carte : crée les 6 bots à la main de la même façon. Le résultat est identique.

- [ ] Étape 11 faite

## Étape 12. Régler et vérifier les 7 bots

**12.1. Régler.** Pour **chacun** des 7 bots : clic droit sur son nom → **Bot settings…** / **Paramètres du bot…**

| Réglage | En français | Mets |
|---|---|---|
| **Permissions** | Autorisations | **Approve for me** / Approuver pour moi |
| **Look around** | Tour d'horizon | **Désactivé** : il consomme ton forfait plusieurs fois par jour |
| **Memory upkeep** | Entretien de la mémoire | **Désactivé** : il tourne la nuit |
| **Connectors** | Connecteurs | Rien |
| **Who can ask** | Qui peut solliciter | Toi seul |

- [ ] `foreman`
- [ ] `sponsor`
- [ ] `design-marque`
- [ ] `verificateur`
- [ ] `dev`
- [ ] `controle-securite`
- [ ] `controle-finops`

**12.2. Vérifier.** Ouvre une **nouvelle conversation** avec chaque bot : une conversation déjà ouverte garde ses anciennes autorisations. Demande :

```text
Qui es-tu, et que ne fais-tu jamais ?
```

**Tu dois voir** une réponse en français qui correspond à son rôle. Par exemple, `dev` dit qu'il ne touche jamais aux tests, et `verificateur` qu'il ne corrige jamais le code.

**Sinon :** relance la commande du 11.4, puis repose la question dans une nouvelle conversation.

- [ ] Étape 12 faite. **L'installation est terminée.**

---

# Le premier essai : étapes 13 à 16

Commence par un projet sans importance.

| Mode | En clair | Qui travaille |
|---|---|---|
| **Draft** (par défaut) | Un brouillon pour voir | 1 session, aucun bot |
| **Express** | Une page ou un petit outil à garder | 1 session, puis 1 relecture |
| **Léger** | Un petit outil avec contrôle de sécurité | 3 bots, 3 propositions, 1 schéma |
| **Moyen** | Une vraie app, en une phase | 5 ou 6 bots, 4 propositions, 1 schéma |
| **Profond** | Plusieurs phases, budget annoncé avant | 7 bots, 5 propositions, 1 schéma |

## Étape 13. Créer un projet d'essai

**13.1.** Dans le Terminal :

```bash
cd ~/Documents/sev_FactoryAI
gh repo create sev_mon-essai --private --template sev_modele-equipe-bots --clone
```

**Tu dois voir** un nouveau dossier. Vérifie que les règles y sont :

```bash
ls ~/Documents/sev_FactoryAI/sev_mon-essai/CLAUDE.md ~/Documents/sev_FactoryAI/sev_mon-essai/.claude/settings.json
```

Les deux chemins s'affichent, sans `No such file or directory`.

**Sinon :** si le dossier est vide, GitHub n'avait pas fini la copie. Attends un peu, puis lance `cd ~/Documents/sev_FactoryAI/sev_mon-essai && git pull origin main`.

**13.2.** Dans Orca, barre de gauche : **Add project** / **Ajouter un projet** → **Browse folder…** / **Parcourir un dossier…** → choisis `Documents` → `sev_FactoryAI` → `sev_mon-essai`. Dans une version plus ancienne, le bouton s'appelle **Add Repo**.

**Tu dois voir** `sev_mon-essai` dans la barre de gauche.

- [ ] Étape 13 faite

## Étape 14. Donner l'idée au Foreman

Ouvre une nouvelle conversation avec `foreman` et colle ce message. Tu peux changer l'idée, mais garde-la toute petite :

```text
Ouvre le projet sev_mon-essai. Voici ce que je veux :

Quoi : une page web qui affiche une citation au hasard, avec un bouton pour en voir une autre.
Pourquoi : tester l'équipe de bots sur un projet sans risque.
Bon résultat : j'ouvre la page sur mon Mac, je clique, la citation change.
Outils existants : aucun. Pas de base de données, pas de connexion, pas de mise en ligne.
```

**Ce qui va se passer :**

1. **Il te questionne**, en un seul message : ce qui doit marcher, brouillon ou outil à garder, connexion, paiement ou données à protéger, effort voulu. Pour l'essai, réponds :

```text
Un petit outil à garder. Pas de connexion, pas de paiement, aucune donnée personnelle. Mode Express.
```

2. **Il annonce** le mode, la classe de confidentialité et ce qui peut sortir de ton Mac. Sans réponse de ta part, ce serait **Draft** et **non confidentiel**.
3. **Il lance le travail.** En Express : une session code, une autre relit.
4. À partir de **Léger**, il te présente d'abord 3 à 5 propositions, puis le plan, avec un **schéma de conception générale** : qui utilise l'app, ses grands blocs, où vont les données.

Une question apparaît sous **Needs you** (en français : « À traiter » ou « A besoin de vous »).

Laisse Orca ouvert et le capot du Mac levé : tout s'arrête quand le Mac dort.

**Si rien ne bouge :** clique sur le bot actif, puis sur la session en dessous. Une question ou une autorisation attend souvent là.

- [ ] Étape 14 faite, le mode et la classe sont annoncés

## Étape 15. Donner ton go et valider

**15.1. Lis ce qu'il te présente.** En Draft et en Express, il n'y a pas de plan : passe au 15.3. À partir de Léger, compare les propositions. Aucune ne va ? Dis pourquoi, avec tes mots.

**Regarde aussi le schéma.** En Léger, il est sous les propositions ; en Moyen et en Profond, il arrive avec le plan. Trois questions suffisent : est-ce que je reconnais mon idée ? est-ce que je sais où vont mes données ? y a-t-il un service que je n'ai pas demandé ?

**15.2. Donne ton go.** En Léger, tu choisis une proposition, et ça vaut go. Remplace 2 par ton choix :

```text
go 2, ménage oui
```

**Ménage oui** : après ta fusion, le Foreman supprime les copies de travail et les branches déjà fusionnées de ce projet. Sans ces mots, il garde tout et ne te le redemande pas.

En Moyen, tu choisis (« proposition 2 »), puis, quand le plan est prêt :

```text
go, ménage oui
```

En Profond, tu choisis avec le budget (« proposition 3, budget oui »), puis, pour un premier projet :

```text
go B, 1 en parallèle, ménage oui
```

- **B** est le rythme : les bots font une partie du travail, puis attendent ta validation.
- **1 en parallèle** : une seule partie à la fois. Plus simple à suivre.

Les autres rythmes : **A**, tu valides une seule fois à la fin ; **C**, tu transmets toi-même chaque consigne.

**15.3. Fusionne la PR.** En Draft, il n'y en a pas : le brouillon reste à part. En Express, Léger et Moyen, il n'y en a qu'une, à la fin. En Profond avec B, la première est celle du plan (« cadrage »). Le Foreman te donne le lien :

1. Ouvre le lien. Tu arrives sur GitHub.
2. L'onglet **Files changed** montre ce qui change.
3. Dans l'onglet **Conversation**, clique sur **Merge pull request**, puis **Confirm merge**.
4. **Tu dois voir** la mention violette **Merged**.
5. Écris au Foreman : « PR fusionnée ».

**15.4. En Profond avec B, recommence à chaque phase.** Les bots codent, testent et contrôlent. Le Foreman t'envoie ensuite un lien, avec les preuves. Tu fusionnes de la même façon et tu le lui dis.

**Personne d'autre que toi ne fusionne.** C'est ton dernier contrôle.

**15.5. Regarde le résultat.** À la fin, demande :

```text
Donne-moi les commandes pour ouvrir l'app sur mon Mac, une par une, avec ce que je dois voir.
```

**Pour tout arrêter :** écris « stop » au Foreman. « Reprends » relance.

- [ ] Étape 15 faite

## Étape 16. Tout contrôler

**Fais :** relance la commande du contrôle de départ.

**Tu dois voir**, à la fin : `Rien : tout est en version 3.2.`

**Sinon :** elle cite les numéros à reprendre. Une ligne `A VOIR` ou `ABSENT` ne bloque rien.

Plus tard, quand une nouvelle version sort, passe par l'onglet « Mise à jour » : il part de ce que tu as déjà.

**N'oublie pas le crash test.** Le contrôle dit que tout est installé, pas que tout marche bien. Lance au moins le test 1 en Draft (onglet Crash test).

- [ ] Étape 16 faite. Tu sais utiliser ton équipe de bots.

---

# La mise à jour : MAJ 1 à 7

**Fais seulement les MAJ citées par le contrôle de départ**, puis MAJ 5 et MAJ 7. Coche les autres sans les faire.

**Avant de commencer :** attends qu'aucun bot ne travaille. Rien n'est supprimé : les anciens fichiers sont mis de côté.

**À savoir :** un projet est **non confidentiel par défaut**. Pour un projet privé, client ou d'infra, écris « confidentiel » dans ton premier message.

## MAJ 1. Mettre à jour les outils

**Si le contrôle cite MAJ 1.** Sinon, coche.

**MAJ 1.1. Git, Node et GitHub CLI :**

```bash
brew upgrade git node gh
```

**Tu dois voir** `%` revenir sans ligne `Error`. `already installed` est normal.

**Sinon :** `not installed` : cet outil n'a pas été installé avec Homebrew. Lance `brew install git node gh`, ferme le Terminal, puis rouvre-le.

**MAJ 1.2. Claude Code et Orca.** Utile de temps en temps, même si le contrôle ne le demande pas :

```bash
claude update
```

Puis, dans Orca : menu **Orca** (ou **Help**) → **Check for Updates**.

- [ ] MAJ 1 faite

## MAJ 2. Corriger les anciens noms

**Si le contrôle cite MAJ 2** : ton dossier s'appelle encore `_Sev_FactoryAI`, ou ton dépôt `modele-equipe-bots` ou `_sev_modele-equipe-bots`. Sinon, coche.

**MAJ 2.1. Renommer.** Lance cette commande, même si tu as déjà renommé le dossier toi-même :

```bash
N=sev_modele-equipe-bots
cd ~/Documents
for v in _Sev_FactoryAI sev_FactoyAI; do
  if [ -d $v ] && [ ! -e sev_FactoryAI ]; then mv $v sev_FactoryAI; fi
done
cd ~/Documents/sev_FactoryAI
for v in _sev_modele-equipe-bots modele-equipe-bots; do
  if [ -d $v ] && [ ! -e $N ]; then mv $v $N; fi
done
cd ~/Documents/sev_FactoryAI/$N && {
  [ "$(gh repo view --json name --jq .name)" = "$N" ] || gh repo rename $N --yes
  git remote set-url origin https://github.com/sevadata-service/$N.git
  git remote -v
}
```

Elle renomme le dossier parent, le dossier du modèle et le dépôt GitHub. Rien n'est supprimé.

**Tu dois voir** deux lignes qui se terminent par `sevadata-service/sev_modele-equipe-bots.git (fetch)` et `(push)`.

**Sinon :** `no such file or directory` : le modèle n'est pas sur ton Mac. Fais l'étape 7.

**MAJ 2.2. Mettre la liste d'Orca à jour.** Orca garde l'ancien chemin en mémoire : il faut retirer chaque projet, puis l'ajouter avec le nouveau.

Ouvre Orca, ferme les terminaux ouverts dans ces projets, puis lance :

```bash
orca project setups | grep -E '/(_Sev_FactoryAI|sev_FactoyAI)|/(_sev_)?modele-equipe-bots$' | while read -r L; do
  ID="${L%%  *}"
  P=$(echo "${L##*  }" | sed -E 's#/(_Sev_FactoryAI|sev_FactoyAI)#/sev_FactoryAI#; s#/(_sev_)?modele-equipe-bots$#/sev_modele-equipe-bots#')
  if [ ! -d "$P" ]; then echo "INTROUVABLE $P"; continue; fi
  K=folder; [ -e "$P/.git" ] && K=git
  orca project setup-delete --setup "$ID" </dev/null && orca repo add --path "$P" --kind $K </dev/null
done
echo "--- Projets dans Orca :"; orca repo list
```

Elle retire et ajoute les projets dans la liste d'Orca. Elle ne touche pas aux dossiers sur ton Mac.

**Tu dois voir**, sous `Projets dans Orca`, des chemins qui contiennent `sev_FactoryAI`, et plus aucun `_Sev_FactoryAI`. `No repos found.` est normal si tu n'as encore rien ajouté.

**Sinon :** fais-le avec les boutons.

1. Dans la barre de gauche, ouvre le menu du projet, puis **Remove Project** / **Retirer le projet**. Orca précise qu'il reste sur ton disque.
2. **Add project** / **Ajouter un projet** → **Browse folder…** / **Parcourir un dossier…** → `Documents` → `sev_FactoryAI` → ton projet.

- [ ] MAJ 2 faite

## MAJ 3. Remplacer les fichiers du modèle

**Si le contrôle cite MAJ 3.** Sinon, coche.

**MAJ 3.1. Télécharger** les 3 fichiers du dossier `docs/methode` de ce dépôt, sans les renommer. Laisse-les dans **Téléchargements** :

1. `consigne-foreman-creation-bots-natifs-orca.md`
2. `fiches-roles-equipe-bots-orca.md`
3. `bible-projet-modele.md`

**MAJ 3.2. Remplacer les fichiers du modèle.** Copie tout le bloc :

```bash
cd ~/Documents/sev_FactoryAI/sev_modele-equipe-bots && (
  T=$(mktemp -d)
  for f in consigne-foreman-creation-bots-natifs-orca fiches-roles-equipe-bots-orca bible-projet-modele; do
    S=$(find ~/Downloads -maxdepth 1 -name "$f*.md" -exec grep -l 'Version 3.2 ' {} + | head -1)
    if [ -z "$S" ]; then echo "ABSENT    $f.md : rien n'a été changé"; exit 1; fi
    cp "$S" "$T/$f.md"
  done
  awk '
/^<!-- fichier: bots\/mes-changements.mjs -->$/ { f = 1; next }
f == 2 && /^````$/ { exit }
f == 1 && /^````/ { f = 2; next }
f == 2
' "$T/consigne-foreman-creation-bots-natifs-orca.md" > "$T/maj.mjs"
  node "$T/maj.mjs" maj "$T" && node .claude/hooks/garde-fous.mjs --essai
)
```

Tes changements gardés sont remis dans la nouvelle version. **Elle te pose une question dans deux cas seulement :**

- Tu as un essai en cours : garde-le, annule-le, ou arrête là.
- La nouvelle version change le même passage que toi : elle montre les deux, tu choisis.

Elle copie d'abord ton ancienne version dans un dossier `ancien-modele-orca-…` de Téléchargements.

**Tu dois voir** `Version 3.2 en place : 18 fichiers`, puis 7 lignes sur les consignes, `Les 7 bots ont leur consigne.`, et à la fin `Les garde-fous marchent : 12 essais sur 12.`

**Sinon :**

- `ARRÊT` : la raison est écrite à côté. Copie-la-moi si elle n'est pas claire.
- `RATÉ` : copie-moi le résultat et ne lance pas encore de bot.
- `ABSENT` : ce fichier n'est pas dans Téléchargements, ou c'est une ancienne version. Télécharge-le, puis relance. Rien n'a bougé.
- `À créer dans Orca : …` : ces bots n'existent pas encore. Reprends à l'étape 10.

**MAJ 3.3. Envoyer sur GitHub.** Les projets suivants partiront de cette version :

```bash
cd ~/Documents/sev_FactoryAI/sev_modele-equipe-bots
git rm -q --cached --ignore-unmatch -- '*.DS_Store'
git add -A
git commit -m "Équipe de bots, version 3.2"
git push origin main
```

**Tu dois voir** une ligne qui se termine par `main -> main`.

- [ ] MAJ 3 faite

## MAJ 4. Mettre les bots à jour

**Si le contrôle cite MAJ 4.** Sinon, coche. MAJ 3 a déjà installé les consignes : après elle, il reste surtout MAJ 4.3.

**MAJ 4.1. Remplacer `avatar`.** Seulement si le contrôle parle du bot `avatar`. Supprime-le dans Orca : clic droit sur son nom → **Delete bot** / **Supprimer le bot**. Ses conversations avec toi ne servent plus. Puis crée `foreman` comme au 10.1. Le renommer ne suffit pas : son dossier garderait l'ancien nom.

**MAJ 4.2. Installer les consignes.** Tu peux relancer cette commande sans risque :

```bash
bash ~/Documents/sev_FactoryAI/sev_modele-equipe-bots/bots/installer-bots.sh
```

**Tu dois voir**, en dernière ligne : `Les 7 bots ont leur consigne.` L'ancienne consigne de chaque bot est gardée à côté, dans `SOUL.prev.md`.

**Sinon :** `À créer dans Orca : …` : ces bots n'existent pas encore. Fais l'étape 11, puis l'étape 12 pour eux. Si `foreman` est dans la liste, commence à l'étape 10.

**MAJ 4.3. Passer Sponsor et Vérificateur en Sonnet.** Tu peux la relancer sans risque. Orca doit être ouvert :

```bash
orca bot set --bot sponsor --model sonnet
orca bot set --bot verificateur --model sonnet
```

**Tu dois voir** deux lignes `Updated … with sonnet`.

**Sinon :** clic droit sur le bot → **Bot settings…** / **Paramètres du bot…** → choisis Sonnet comme modèle.

`controle-securite` et `foreman` restent en Opus. Sponsor et Vérificateur ouvrent eux-mêmes leurs sessions de travail en Opus.

- [ ] MAJ 4 faite

## MAJ 5. Repartir de conversations neuves

**Après MAJ 3 ou MAJ 4, toujours.** Une conversation déjà ouverte garde l'ancienne consigne en tête. Ouvre une **nouvelle conversation** avec le Foreman et colle :

```text
Relis ton SOUL.md. Quels sont tes cinq modes d'effort, lequel prends-tu si je ne dis rien, et quand le refuses-tu ? Et quand Z Code a-t-il le droit de travailler sur un projet confidentiel ?
```

**Tu dois voir** Draft, Express, Léger, Moyen et Profond ; Draft par défaut ; un refus de Draft pour un projet confidentiel, un paiement ou une connexion. Pour Z Code : seulement avec anonymisation, donc pas aujourd'hui, car la passerelle n'est ni construite ni testée.

**Sinon :** relance la commande de MAJ 4.2, puis repose la question dans une autre conversation neuve.

- [ ] MAJ 5 faite

## MAJ 6. Aligner tes projets déjà ouverts

**Facultatif.** Un projet garde les fichiers qu'il a reçus à sa création : une mise à jour du modèle ne le change pas. **Projet terminé : laisse-le.** Projet encore en cours, cité par une ligne `A VOIR` : écris au Foreman, avec le bon nom de projet :

```text
Projet sev_mon-essai : sur une branche à part, compare .claude/settings.json, .claude/hooks/garde-fous.mjs, CLAUDE.md et .gitignore avec ceux de sev_modele-equipe-bots. Ajoute les garde-fous s'ils manquent, le script avant le réglage, puis lance node .claude/hooks/garde-fous.mjs --essai. Montre-moi les différences avant de changer quoi que ce soit, et garde ce qui est propre au projet. Retire aussi de Git les .DS_Store déjà suivis (git rm --cached). Si le handoff porte l'ancienne classe « sensible », remplace-la par « confidentiel ». Ouvre une seule PR.
```

**Tu dois voir** la liste des différences, puis, après ton accord, une PR à fusionner.

**Sinon :** s'il n'a pas le droit de modifier `.claude/settings.json`, demande-lui le contenu exact à copier.

- [ ] MAJ 6 faite

## MAJ 7. Refaire le contrôle

**Fais :** relance la commande du contrôle de départ.

**Tu dois voir**, à la fin : `Rien : tout est en version 3.2.`

**Sinon :** elle cite ce qui reste. Une ligne `A VOIR` ou `ABSENT` ne bloque rien.

**N'oublie pas le crash test.** Après une mise à jour, refais au moins un test déjà réussi : le résultat doit rester aussi bon (onglet Crash test).

- [ ] MAJ 7 faite. **Ta configuration est à jour.**

---

# Les renforts : bonus 1

## Bonus 1. Ajouter Tavily, Mistral et Z Code

**Facultatif.** Sans eux, Claude fait tout. Z Code et Mistral servent à partir du mode Léger, Tavily à partir de Moyen. **Aujourd'hui, seulement pour un projet non confidentiel.** Z Code sera permis sur un projet confidentiel **uniquement avec anonymisation**, quand la passerelle sera construite et testée. Tu peux n'en installer qu'un.

| Outil | À quoi il sert | Prix |
|---|---|---|
| **Tavily** | Vérifier les recherches de Claude | Gratuit : 1 000 crédits par mois, sans carte ([source](https://docs.tavily.com/documentation/api-credits)) |
| **Mistral** | Une proposition, et un second avis sur le code | Gratuit, usage limité ([source](https://mistral.ai/pricing)) |
| **Z Code** | Une proposition, et l'écriture du code | Payant : à partir de 18 $ par mois ([source](https://docs.z.ai/devpack/overview)) |

**Ne colle jamais de clé dans un fichier ou une conversation.** Les trois se connectent par le navigateur.

**Bonus 1.1. Tavily.** Crée un compte sur [app.tavily.com](https://app.tavily.com). Dans [ses réglages](https://app.tavily.com/settings), coupe **Allow Use of Query Data**. Puis, dans le Terminal :

```bash
claude mcp add --scope user --transport http tavily https://mcp.tavily.com/mcp/
```

Lance `claude`, écris `/mcp`, choisis `tavily`, puis connecte-toi dans le navigateur. Quitte avec `/exit`, et vérifie :

```bash
claude mcp list
```

**Tu dois voir** une ligne `tavily` suivie de `Connected`.

**Sinon :** relance `/mcp` et refais la connexion.

**Bonus 1.2. Mistral.** Installe son outil, Vibe :

```bash
curl -LsSf https://mistral.ai/vibe/install.sh | bash
```

Ouvre un **nouveau** Terminal, écris `vibe`, choisis la connexion par le navigateur, crée ton compte gratuit, puis quitte avec `Ctrl` + `C`.

**Coupe l'entraînement, à deux endroits**, dans [admin.mistral.ai](https://admin.mistral.ai) ([source](https://help.mistral.ai/en/articles/455207-can-i-opt-out-of-my-input-or-output-data-being-used-for-training)) :

1. **Vibe** → **Privacy** → coupe **Allow your interactions to be used to train our models**.
2. Menu **Privacy** → **Anonymous improvement data** → coupe-le.

**Tu dois voir** un numéro de version avec cette commande :

```bash
vibe --version
```

**Sinon :** `command not found` : lance `uv tool update-shell`, puis ouvre un nouveau Terminal.

**Bonus 1.3. Z Code.** À lire avant de payer : en septembre 2026, l'app envoyait des archives entières de projets. Z.ai dit l'avoir corrigé, sans vérification par un tiers ([The Next Web](https://thenextweb.com/news/zai-zcode-encrypted-upload-only-zai-can-verify)). **N'ouvre jamais un projet confidentiel dans cette app.**

1. Prends l'offre la moins chère du GLM Coding Plan sur [z.ai/subscribe](https://z.ai/subscribe).
2. Télécharge l'app sur [zcode.z.ai](https://zcode.z.ai/en/docs/install) et glisse-la dans **Applications**.
3. Ouvre-la et choisis **Login with Browser**.

Ne crée pas de commande `zcode` : le script des bots trouve l'app tout seul.

**Bonus 1.4. Essayer les deux, sans risque.** Cette commande crée un faux projet vide et leur pose une question d'un mot. Elle essaie ensuite un faux projet confidentiel, qui doit être refusé :

```bash
T=$(mktemp -d); mkdir -p $T/sev_test/Work; H=$T/sev_test/Work/sev_test-handoff.md
S=~/Documents/sev_FactoryAI/sev_modele-equipe-bots/bots/envoi-externe.sh
echo 'Réponds seulement par ce mot : prêt' > $T/question.md
printf '> Classe du projet : non confidentiel\n> Classe annoncée le : 26/12/2026\n' > $H
for q in mistral zcode; do
  echo "--- $q"; SEV_RACINE=$T bash $S avis $q sev_test $T/question.md $T/$q.md && cat $T/$q.md
done
printf '> Classe du projet : confidentiel\n> Classe annoncée le : 26/12/2026\n' > $H
echo "--- confidentiel"; SEV_RACINE=$T bash $S avis mistral sev_test $T/question.md $T/non.md
```

**Tu dois voir** `prêt` sous `mistral` et sous `zcode`, puis `REFUSÉ` sous `confidentiel`.

**Sinon :**

- `n'est pas installé` : reprends le bonus 1.2 ou 1.3. Si tu n'en veux pas, c'est normal, Claude prendra sa place.
- `n'a pas répondu` : l'outil n'est pas connecté, ou ta limite est atteinte. Pour Z Code, essaie `node /Applications/ZCode.app/Contents/Resources/glm/zcode.cjs login`.

- [ ] Bonus 1 fait

---

# Deux autres essais : bonus 2 et 3

Deux petites pages, avec **le résultat attendu écrit d'avance**.

| Essai | Mode | Ce qu'il vérifie | Page de comparaison |
|---|---|---|---|
| **Étapes 13 à 15** : la page de citations | Express | Le Foreman, la relecture, la PR | aucun |
| **Bonus 2** : la grille urgent et important | Draft, puis Express | Le mode par défaut, et ce qu'Express ajoute | Le tableau du bonus 2.5 |
| **Bonus 3** : les fournitures à commander | Léger | Les 3 propositions, le schéma, Z Code, Mistral, la sécurité, des calculs | `exemple-fournitures-a-commander.html` |

**Pour noter :** chaque ligne d'un tableau d'essai est soit **bonne**, coche-la, soit **à revoir**. À la fin, envoie au Foreman les numéros à revoir.

## Bonus 2. La grille urgent et important

**Bonus 2.1. Créer le projet.** Puis ajoute-le dans Orca, comme au 13.2 :

```bash
cd ~/Documents/sev_FactoryAI
gh repo create sev_essai-grille --private --template sev_modele-equipe-bots --clone
```

**Bonus 2.2. Donner l'idée**, dans une nouvelle conversation avec `foreman` :

```text
Ouvre le projet sev_essai-grille. Voici ce que je veux :

Quoi : une seule page web, sans installation, qui range des tâches dans 4 cases selon deux réponses : urgent ou non, important ou non.
Les 4 cases : « À faire » en rouge (urgent et important), « À planifier » en jaune (important, pas urgent), « À déléguer » en bleu (urgent, pas important), « Plus tard » en vert (ni l'un ni l'autre). Chaque case affiche son nombre de tâches non faites.
Tâches de départ :
- Payer la facture de ce soir : urgent, important
- Réparer la fuite : urgent, important
- Préparer l'entretien du mois prochain : important, pas urgent
- Lire le livre de formation : important, pas urgent
- Répondre au sondage avant midi : urgent, pas important
- Trier les vieilles photos : ni urgent ni important
On peut ajouter une tâche avec un nom et deux cases à cocher, et cocher une tâche faite : elle est barrée et ne compte plus.
Pas besoin de garder les ajouts après rechargement.
Bon résultat : j'ouvre la page sur mon Mac et tout ce qui précède marche.
Aucune donnée réelle, pas de connexion, pas de paiement.
```

À la question sur l'effort, **ne choisis rien** : réponds seulement « Les questions sont dans mon message ». **Tu dois voir** qu'il annonce **Draft** et **non confidentiel**.

**Bonus 2.3. Vérifier le brouillon.** Demande comment l'ouvrir, puis passe les lignes une par une :

| N° | Fais | Résultat attendu |
|---|---|---|
| 1 | Ouvre la page | À faire 2, À planifier 2, À déléguer 1, Plus tard 1 |
| 2 | Regarde les couleurs | Rouge, jaune, bleu, vert, dans cet ordre |
| 3 | Ajoute « Arroser » : urgent, pas important | Elle va dans À déléguer, qui passe à 2 |
| 4 | Coche « Réparer la fuite » | Elle est barrée, À faire passe à 1 |
| 5 | Ajoute une tâche sans nom | Refusée, avec un message clair |
| 6 | Ajoute une tâche nommée `<b>test</b>` | Le texte s'affiche tel quel, sans mise en gras |
| 7 | Réduis la fenêtre à la largeur d'un téléphone | Les 4 cases restent lisibles, rien ne dépasse |

**Bonus 2.4. Passer en Express**, pour voir ce qu'une relecture change :

```text
Passe en Express. Lignes à revoir de mon tableau : (tes numéros, ou « aucune »). Prends comme critères toutes les phrases de ma demande.
```

Fusionne la PR, puis refais les 7 lignes. **Tu dois voir** toutes les lignes bonnes.

**Bonus 2.5. Comparer avec le résultat attendu.** Contrôle seulement ceci.

| N° | Question | Bon signe |
|---|---|---|
| 1 | Une tâche urgente et importante va-t-elle au même endroit dans les deux ? | Oui |
| 2 | Les quatre couleurs se distinguent-elles aussi bien ? | Oui, sans lire le texte |
| 3 | Laquelle comprends-tu en premier, sans explication ? | La nouvelle, puisqu'elle est plus simple |

- [ ] Bonus 2 fait

## Bonus 3. Les fournitures à commander

**Bonus 3.1. Créer le projet.** Puis ajoute-le dans Orca, comme au 13.2 :

```bash
cd ~/Documents/sev_FactoryAI
gh repo create sev_essai-fournitures --private --template sev_modele-equipe-bots --clone
```

**Bonus 3.2. Donner l'idée**, dans une nouvelle conversation avec `foreman` :

```text
Ouvre le projet sev_essai-fournitures, en mode Léger. Voici ce que je veux :

Quoi : une seule page web, sans installation, qui dit quoi racheter à partir d'un stock.
Chaque article a : nom, stock, minimum, cible, prix unitaire en euros.
Règles :
- « Épuisé » si le stock est 0.
- « Bas » si le stock est inférieur ou égal au minimum, ou s'il n'en reste qu'un.
- « OK » sinon.
- Quantité à commander : cible moins stock, au moins 1, pour Épuisé et Bas ; 0 pour OK.
Articles de départ (nom, stock, minimum, cible, prix) :
- Papier toilette, 0, 4, 12, 0,50
- Savon, 2, 2, 6, 1,50
- Café, 5, 3, 8, 4,00
- Éponges, 1, 0, 5, 0,80
- Sacs poubelle, 3, 5, 10, 0,20
- Ampoules, 4, 2, 4, 2,00
Affichage : Épuisé d'abord, puis Bas, puis OK. En bas : le nombre d'articles à commander et le total en euros.
Je peux modifier un stock, et tout se recalcule.
Pas besoin de garder les changements après rechargement.
Données inventées, pas de connexion, pas de paiement, rien de confidentiel.
```

**Tu dois voir** l'annonce **Léger** et **non confidentiel**, puis **3 propositions** dans un tableau, avec une colonne qui dit qui les a écrites : Claude, Z Code, Mistral, ou Claude à la place d'un absent. Sous le tableau, **un schéma** de la proposition recommandée : toi, la page, et rien qui sort de ton Mac.

**Bonus 3.3. Choisir**, avec ton numéro :

```text
go 2, ménage oui
```

**Bonus 3.4. Vérifier.** Fusionne la PR, ouvre la page, puis passe les lignes :

| N° | Fais | Résultat attendu |
|---|---|---|
| 1 | Papier toilette | Épuisé, 12 à commander, 6,00 € |
| 2 | Savon (stock égal au minimum) | Bas, 4 à commander, 6,00 € |
| 3 | Café | OK, 0 à commander |
| 4 | Éponges (il en reste une) | Bas, 4 à commander, 3,20 € |
| 5 | Sacs poubelle | Bas, 7 à commander, 1,40 € |
| 6 | Ampoules | OK, 0 à commander |
| 7 | Regarde le bas de la page | 4 articles, total 16,60 € |
| 8 | Regarde l'ordre | Papier toilette en premier, les deux OK en dernier |
| 9 | Mets le stock de Café à 3 | Bas, 5 à commander, 20,00 € ; 5 articles, total 36,60 € |
| 10 | Mets un stock à -2, puis vide la case | Refusé, avec un message clair, et le total ne devient pas faux |

**Bonus 3.5. Comparer avec l'exemple.** Télécharge `exemple-fournitures-a-commander.html`, dans le dossier `docs` de ce dépôt, puis double-clique dessus. Ses données sont inventées, et il donne les 10 résultats du tableau.

| N° | Question | Bon signe |
|---|---|---|
| 1 | Refais les lignes 9 et 10 dans les deux pages : même résultat ? | Oui |
| 2 | L'état se voit-il aussi vite dans la nouvelle page ? | Oui, sans lire toute la ligne |
| 3 | À la largeur d'un téléphone, la nouvelle page reste-t-elle lisible ? | Oui, rien ne dépasse |

L'exemple fait un peu plus que ta demande (filtre, recherche, ajout d'un article) : ne le compte pas comme un manque.

**Bonus 3.6. Comparer le coût des essais.** Demande au Foreman :

```text
Donne le relevé d'usage de sev_essai-grille et de sev_essai-fournitures, et compare-les au premier essai (62 M de jetons). Un tableau : projet, mode, durée, jetons, nombre de lignes à revoir.
```

**Tu dois voir** un coût bien plus bas que 62 M de jetons, le repère d'une équipe complète. **Non vérifié** : c'est justement ce que ces essais mesurent.

**Bonus 3.7. Ranger l'exemple dans le modèle.** Fais-le **après** l'essai : sinon, les bots auraient la réponse sous les yeux. Laisse le fichier dans **Téléchargements** et copie tout le bloc :

```bash
cd ~/Documents/sev_FactoryAI/sev_modele-equipe-bots && (
  S=$(find ~/Downloads -maxdepth 1 -name 'exemple-fournitures-a-commander*.html' | head -1)
  if [ -z "$S" ]; then echo "ABSENT : télécharge l'exemple, puis relance"; exit 1; fi
  mkdir -p docs && cp "$S" docs/exemple-fournitures-a-commander.html
  git add docs/exemple-fournitures-a-commander.html
  git commit -m "Exemple : fournitures à commander"
  git push origin main
)
```

**Tu dois voir** une ligne qui se termine par `main -> main`. Chaque nouveau projet aura l'exemple dans son dossier `docs`. Une mise à jour du modèle (MAJ 3) ne l'enlève pas.

**Sinon :** `nothing to commit` : il y est déjà.

Pour qu'un projet s'en serve, ajoute à ta demande :

```text
Prends docs/exemple-fournitures-a-commander.html comme exemple de présentation et de qualité. Ne reprends ni ses données ni ses règles.
```

- [ ] Bonus 3 fait

---

# Après l'essai

**Avant un vrai projet, passe le crash test** (onglet Crash test) : il montre quel modèle te suffit, et à partir de quelle taille l'usine vaut son coût.

**Un vrai projet** : refais les étapes 13 à 15 avec un autre nom à la place de `sev_mon-essai` : garde `sev_` au début, puis des minuscules, sans espace ni accent. Choisis bien la classe :

| Classe | Quand | Ce qui sort |
|---|---|---|
| **Non confidentiel** (par défaut) | Tu accepterais de rendre le projet public | Z Code, Mistral et Tavily possibles |
| **Confidentiel** | Projet privé, client, infra, données personnelles, ou un doute | Rien : Claude ou un modèle local. Pas de Z Code |
| **Confidentiel + anonymisation** | Projet confidentiel où tu veux Z Code ou Mistral, sur une copie masquée | **Rien aujourd'hui** : la passerelle n'est ni construite ni testée |

**À installer plus tard, seulement quand un projet en a besoin :**

| Outil | Quand | Commande |
|---|---|---|
| Vercel | Mettre l'app en ligne | `npm install -g vercel`, puis `vercel login` |
| Neon | L'app doit garder des données | `npm install -g neonctl`, puis `neonctl auth` |

Une fois Vercel relié à un projet, chaque fusion sur `main` met l'app en ligne.

# Les limites à connaître

- **Les interdictions et les garde-fous ne sont pas un verrou parfait.** Ils arrêtent les formes courantes d'une commande, pas un script qui la cache ([source](https://code.claude.com/docs/en/permissions)).
- **Protéger `main` dans GitHub** serait plus solide. Pour un dépôt privé, il faut GitHub Pro ou une offre d'équipe ; avec l'offre gratuite, seuls les dépôts publics y ont droit ([source](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches)).
- **Le contrôle avant envoi est un filtre, pas une garantie.** Il reconnaît des clés, des adresses IP et des e-mails, pas un nom de serveur ni un nom de personne.
- **Aucune clé ni mot de passe** dans une conversation, un fichier du projet ou une PR.
- **Tous les bots puisent dans le même abonnement.** Le compteur est dans la barre du bas d'Orca. Le Foreman relève aussi le coût par bot, tout seul (Claude seulement, pas Z Code ni Mistral) ; pour le voir toi-même : `node ~/Documents/sev_FactoryAI/sev_modele-equipe-bots/bots/releve-usage.mjs --projet sev_mon-essai --depuis 2026-12-26T09:00`.

# Si tu bloques

Écris dans la conversation Claude de ce guide, avec ces trois choses :

```text
Je suis à (étape, MAJ ou bonus, avec son numéro) : 
J'ai fait : 
Je vois : (colle le message, ou une capture d'écran)
```

Avant de coller, retire tout ce qui ressemble à un mot de passe ou à une clé.

# Pages officielles lues

- Orca, documentation lue dans le [code d'Orca](https://github.com/stablyai/orca/tree/main/docs/site/content/docs) le 26/12/2026 : [installation](https://orca.dev/docs/install), [bots](https://orca.dev/docs/bots), [sécurité des bots](https://orca.dev/docs/bots/security), [réglages](https://orca.dev/docs/settings). Les noms français viennent de la traduction incluse dans ce code.
- Claude Code : [installation](https://code.claude.com/docs/en/setup), [modes de permission](https://code.claude.com/docs/en/permission-modes)
- Les 9 commandes : [claude-mastery](https://github.com/naiersaidane/claude-mastery), installées avec [skills](https://github.com/vercel-labs/skills)
- [Homebrew](https://brew.sh)
- Z Code : [offre](https://docs.z.ai/devpack/overview), [installation](https://zcode.z.ai/en/docs/install). Mistral : [Vibe](https://docs.mistral.ai/vibe/code/cli/install-setup), [offres](https://mistral.ai/pricing). Tavily : [MCP](https://docs.tavily.com/documentation/mcp), [crédits](https://docs.tavily.com/documentation/api-credits). Pages lues le 26/12/2026
- Les 7 bots : `consigne-foreman-creation-bots-natifs-orca.md`, version 3.2
