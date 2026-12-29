# Sev Kit de survie Orca, version 2 : le pas à pas

Version du 26/12/2026, pour un Mac. Aucune connaissance technique demandée.

**But :** partir de zéro et finir avec Orca installé, tes 7 bots créés et un premier projet d'essai lancé.

Fais les étapes **dans l'ordre**, sans en sauter. Coche au fur et à mesure. Ce guide suffit : tu n'as pas à lire les autres documents pour installer.

> **Honnêteté :** les commandes des étapes 0, 4, 7.3, 8, 10.2 et 11.4 ont été essayées dans un dossier de test sous Linux, avec le même type de Terminal (zsh), pas sur ton Mac. Le reste n'a pas été essayé, y compris GitHub et les écrans d'Orca : il vient de la documentation et du code d'Orca, lus le 26/12/2026. Un bouton peut porter un nom un peu différent chez toi.

## Le trajet

| Partie | Étape | Où ça se passe |
|---|---|---|
| **Démarrer** | 0. Voir ce qui est déjà fait | Terminal |
| **A. Les outils** | 1. Homebrew, Git, Node et GitHub CLI | Terminal |
| | 2. Te connecter à GitHub | Terminal et navigateur |
| | 3. Claude Code | Terminal et navigateur |
| | 4. Les 9 commandes de la méthode | Terminal |
| | 5. Orca | Navigateur, puis Orca |
| | 6. Les réglages d'Orca | Orca |
| **B. Le modèle** | 7. Télécharger 3 fichiers et créer le dépôt modèle | Claude, puis Terminal |
| | 8. Fabriquer les fichiers des bots | Terminal |
| | 9. Envoyer le modèle sur GitHub | Terminal |
| **C. Les bots** | 10. Créer l'Avatar | Orca, puis Terminal |
| | 11. Faire créer les 6 autres | Orca |
| | 12. Régler et vérifier les 7 bots | Orca |
| **D. L'essai** | 13. Créer un projet d'essai | Terminal, puis Orca |
| | 14. Donner l'idée à l'Avatar | Orca |
| | 15. Donner ton go et valider | Orca et GitHub |

Les étapes 1 à 12 se font **une seule fois**. Ensuite, chaque nouveau projet reprend les étapes 13 à 15.

## Avant de commencer

### Ouvrir le Terminal et y coller une commande

Le Terminal est une application du Mac où l'on écrit des ordres au lieu de cliquer.

1. Appuie sur `Cmd` + `Espace`, écris `Terminal`, appuie sur `Entrée`.
2. Copie **tout** le bloc gris de l'étape.
3. Colle-le dans le Terminal avec `Cmd` + `V`, puis appuie sur `Entrée`.
4. Attends de retrouver une ligne qui se termine par `%`. C'est le signal que la commande est finie.

Bon à savoir :

- Si le Mac demande ton **mot de passe**, tape-le puis `Entrée`. Rien ne s'affiche pendant la frappe, c'est normal.
- Si le Mac demande si Terminal peut accéder au dossier **Documents** ou **Téléchargements**, clique sur **Autoriser**.
- Des mots comme `quote>` ou `for>` peuvent apparaître quand tu colles un long bloc. C'est normal, tant que `%` revient à la fin.
- Si rien ne se passe et que `%` ne revient pas, appuie sur `Ctrl` + `C` pour annuler, puis recolle.

### Comment lire chaque étape

- **Fais** : l'action.
- **Tu dois voir** : le signe que c'est bon.
- **Sinon** : quoi faire si ce n'est pas le cas.

Ne passe pas à l'étape suivante tant que « Tu dois voir » n'est pas vrai.

### Les dossiers, une fois pour toutes

| Dossier | Ce qu'il contient | Qui le remplit |
|---|---|---|
| `Téléchargements` | Les 3 fichiers téléchargés à l'étape 7 | Toi |
| `Documents/_Sev_FactoryAI` | Tous tes projets, un dossier chacun | Les commandes |
| `Documents/_Sev_FactoryAI/modele-equipe-bots` | Le modèle : les consignes des bots et les règles | Les commandes |
| `.orca/bots` (caché) | Les bots, tels qu'Orca les utilise | Orca et le script |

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

## Étape 0. Voir ce qui est déjà fait

Le 21/12/2026, une bonne partie des outils était déjà installée sur ton Mac. Cette commande ne modifie rien : elle regarde et te dit où reprendre.

**Fais**, dans le Terminal :

```bash
cd ~
M=~/Documents/_Sev_FactoryAI/modele-equipe-bots
ok() { echo "OK        $1"; }
non() { echo "A FAIRE   $1  -> étape $2"; }
for c in brew git node gh; do command -v $c >/dev/null && ok "$c" || non "$c" 1; done
gh auth status -h github.com >/dev/null 2>&1 && ok "connexion GitHub" || non "connexion GitHub" 2
[ -n "$(git config --global user.email)" ] && ok "email Git" || non "email Git" 2
command -v claude >/dev/null && ok "Claude Code" || non "Claude Code" 3
n=0
for s in interroge cadre planifie design branche verifie livre investigue illustre; do [ -f ~/.claude/skills/$s/SKILL.md ] && n=$((n+1)); done
[ $n -eq 9 ] && ok "les 9 commandes" || non "les 9 commandes ($n sur 9)" 4
[ -d /Applications/Orca.app ] && ok "Orca" || non "Orca" 5
command -v orca >/dev/null && ok "commande orca" || non "commande orca" 5
[ -d $M ] && ok "dépôt modèle" || non "dépôt modèle" 7
[ -f $M/bots/installer-bots.sh ] && ok "fichiers des bots" || non "fichiers des bots" 8
b=0
for s in avatar sponsor design-marque verificateur dev controle-securite controle-finops; do [ -f ~/.orca/bots/$s/bot.json ] && b=$((b+1)); done
[ $b -eq 7 ] && ok "les 7 bots" || non "les 7 bots ($b sur 7)" 10
```

**Tu dois voir** une liste de lignes `OK` et `A FAIRE`.

**Ensuite :**

- Va à la **première** étape marquée `A FAIRE`.
- **Fais l'étape 6 dans tous les cas** : cette commande ne peut pas lire les réglages d'Orca.
- L'étape 9 n'est pas contrôlée non plus. Si « fichiers des bots » est `OK` mais que tu ne sais pas si le modèle est sur GitHub, refais-la : elle ne risque rien.
- Tu peux relancer cette commande quand tu veux, pour savoir où tu en es.

- [ ] Étape 0 faite

---

# Partie A. Les outils

## Étape 1. Homebrew, Git, Node et GitHub CLI

**À quoi ça sert :** Homebrew installe les autres outils. Git garde l'historique de ton code. Node fait tourner les apps web. GitHub CLI (`gh`) relie ton Mac à GitHub.

**1.1. Homebrew.** Si l'étape 0 dit `OK brew`, passe au 1.2.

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

**2.1. La connexion.** Si l'étape 0 dit `OK connexion GitHub`, passe au 2.2.

```bash
gh auth login --hostname github.com --git-protocol https --web
```

1. S'il demande « Authenticate Git with your GitHub credentials? », réponds `Y`.
2. Il affiche un code du type `ABCD-1234`. Copie-le et appuie sur `Entrée`.
3. Le navigateur s'ouvre : connecte-toi avec le compte `sevadata-service`, colle le code, clique sur **Authorize**.

**2.2. Le mode HTTPS.** À lancer dans tous les cas, sans danger. Le mode SSH échouait sur ton Mac.

```bash
gh config set git_protocol https -h github.com
gh auth setup-git
```

**2.3. Ton identité.** Si l'étape 0 dit `OK email Git`, passe à la vérification.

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

**À quoi ça sert :** c'est l'agent qui travaille. Orca ne fait que le piloter. Il faut un abonnement Claude payant : l'offre gratuite ne donne pas accès à Claude Code ([source](https://code.claude.com/docs/en/setup)).

**3.1. Installer**, si l'étape 0 ne dit pas `OK Claude Code` :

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

**À quoi ça sert :** les bots s'en servent pour cadrer, planifier, vérifier et livrer (`/cadre`, `/planifie`, `/verifie`…).

**Fais :**

```bash
npx skills add naiersaidane/claude-mastery --skill '*' -g -a claude-code
```

Si une question s'affiche, réponds `y` ou appuie sur `Entrée`.

Le `-g` est important : il installe les commandes pour **tous** tes projets. Sans lui, elles ne vont que dans le dossier où tu te trouves ([source](https://github.com/vercel-labs/skills)).

**Vérifie :**

```bash
ls ~/.claude/skills
```

**Tu dois voir**, parmi d'autres noms éventuels : `branche cadre design illustre interroge investigue livre planifie verifie`.

- [ ] Étape 4 faite

## Étape 5. Orca

**5.1. Installer**, si l'étape 0 ne dit pas `OK Orca` :

1. Menu Pomme (en haut à gauche de l'écran) → **À propos de ce Mac**. Regarde la ligne **Puce** ou **Processeur**.
2. Télécharge la bonne version : [puce Apple M1, M2, M3…](https://github.com/stablyai/orca/releases/latest/download/orca-macos-arm64.dmg) ou [processeur Intel](https://github.com/stablyai/orca/releases/latest/download/orca-macos-x64.dmg).
3. Ouvre le fichier téléchargé et glisse **Orca** dans **Applications**.
4. Ouvre Orca. Si le Mac demande confirmation, clique sur **Ouvrir**.
5. Orca demande l'accès à ton dossier personnel : accepte. S'il propose d'importer `~/.claude`, accepte aussi.

**5.2. Mettre à jour**, si Orca était déjà installé : menu **Orca** (ou **Help**) → **Check for Updates**. Les bots demandent une version récente.

**5.3. Activer la commande `orca`**, si l'étape 0 ne dit pas `OK commande orca` : dans Orca, `Cmd` + `,` ouvre les réglages. Va dans **Settings → General → Orca CLI** (en français : **Paramètres → Général → Orca CLI**) et clique sur **Register** / **Enregistrer**.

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

**Pourquoi « Approuver pour moi » ?** Les bots avancent seuls sur les actions courantes, et beaucoup d'actions risquées sont bloquées. Ce mode laisse quand même passer un envoi direct sur `main` ([source](https://code.claude.com/docs/en/permission-modes)) : le modèle de l'étape 8 ajoute des interdictions pour ça.

**Tu dois voir** une section **Bots** dans la barre de gauche d'Orca.

- [ ] Étape 6 faite

---

# Partie B. Le modèle

Le « dépôt modèle » est un projet spécial. Il contient les consignes des bots et les règles de sécurité. Chaque nouveau projet en sera une copie.

## Étape 7. Télécharger 3 fichiers et créer le dépôt modèle

**7.1. Télécharger.** Dans Claude, ouvre le message qui accompagne ce guide. Télécharge ces 3 fichiers, **sans les renommer** :

1. `consigne-avatar-creation-bots-natifs-orca.md`
2. `fiches-roles-equipe-bots-orca.md`
3. `bible-projet-modele.md`

Laisse-les dans **Téléchargements**. La commande du 7.3 les rangera.

**7.2. Créer le dépôt modèle :**

```bash
mkdir -p ~/Documents/_Sev_FactoryAI
cd ~/Documents/_Sev_FactoryAI
gh repo create modele-equipe-bots --private --add-readme --clone
```

**Tu dois voir** un lien `https://github.com/sevadata-service/modele-equipe-bots`, puis `Cloning into 'modele-equipe-bots'`.

**Sinon :** `Name already exists` : le dépôt existe déjà sur GitHub. S'il n'est pas sur ton Mac, récupère-le :

```bash
cd ~/Documents/_Sev_FactoryAI
gh repo clone modele-equipe-bots
```

**7.3. Ranger les 3 fichiers :**

```bash
cd ~/Documents/_Sev_FactoryAI/modele-equipe-bots && mkdir -p docs/methode
for f in consigne-avatar-creation-bots-natifs-orca.md fiches-roles-equipe-bots-orca.md bible-projet-modele.md; do
  if [ -f "docs/methode/$f" ]; then echo "DEJA LA   $f"
  elif [ -f ~/Downloads/"$f" ]; then cp ~/Downloads/"$f" docs/methode/ && echo "RANGE     $f"
  else echo "ABSENT    $f"; fi
done
```

**Tu dois voir** trois lignes `RANGE` ou `DEJA LA`.

**Sinon :** une ligne `ABSENT` : le fichier n'est pas dans Téléchargements, ou il a un autre nom, par exemple avec ` (1)` à la fin. Dans le Finder, redonne-lui le nom exact, puis relance la commande.

- [ ] Étape 7 faite

## Étape 8. Fabriquer les fichiers des bots

Les consignes des 7 bots sont écrites à l'intérieur de `consigne-avatar-creation-bots-natifs-orca.md`. Cette commande les en sort et crée un fichier pour chacune. Elle n'écrase jamais un fichier existant. Inutile de la comprendre : copie tout le bloc.

**Fais :**

```bash
cd ~/Documents/_Sev_FactoryAI/modele-equipe-bots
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
' docs/methode/consigne-avatar-creation-bots-natifs-orca.md
```

**Tu dois voir** 13 lignes, qui commencent par `cree :` (ou `existe deja` si tu relances) :

```text
bots/installer-bots.sh      bots/regles-communes.md     bots/avatar.md
bots/sponsor.md             bots/design-marque.md       bots/verificateur.md
bots/dev.md                 bots/controle-securite.md   bots/controle-finops.md
.claude/settings.json       CLAUDE.md                   .gitignore
Work/handoff-modele.md
```

**Sinon :** `can't open file` : le premier fichier n'est pas rangé, refais le 7.3.

Le Finder ne montre pas `.claude` et `.gitignore` : un nom qui commence par un point est caché. `Cmd` + `Maj` + `.` les affiche.

- [ ] Étape 8 faite

## Étape 9. Envoyer le modèle sur GitHub

**Fais :**

```bash
cd ~/Documents/_Sev_FactoryAI/modele-equipe-bots
git add -A
git commit -m "Équipe de bots natifs Orca"
git push origin main
gh repo edit --template
```

La dernière ligne dit à GitHub que ce dépôt sert de modèle.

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
git remote set-url origin https://github.com/sevadata-service/modele-equipe-bots.git
```

- [ ] Étape 9 faite

---

# Partie C. Les bots

Tu crées **un seul** bot, l'Avatar. Il propose les 6 autres. Les bots servent ensuite à tous tes projets.

## Étape 10. Créer l'Avatar

**10.1. Dans Orca :**

1. Barre de gauche, section **Bots** : clique sur **+**, puis **New bot** / **Nouveau bot**. Si un choix s'affiche, prends **Start from scratch** ou **Blank bot** (**Bot vierge**).
2. **Name** / **Nom** : écris `avatar`, exactement, en minuscules.
3. **Who it is and what it does** / **Qui il est et ce qu'il fait** : laisse vide. Le script du 10.2 s'en charge.
4. Vérifie la ligne qui dit où il tourne : ordinateur **ce Mac**, agent **Claude Code**, modèle **Opus**. Sinon, clique sur **Change** / **Modifier**.
5. Clique sur **Create** / **Créer**.

L'Avatar s'ouvre et te salue. **Ne lui réponds pas encore.**

**10.2. Installer sa consigne**, dans le Terminal :

```bash
bash ~/Documents/_Sev_FactoryAI/modele-equipe-bots/bots/installer-bots.sh
```

**Tu dois voir :**

```text
avatar : consigne installée
À créer dans Orca : sponsor design-marque verificateur dev controle-securite controle-finops
```

La deuxième ligne n'est pas une erreur : les 6 autres viennent à l'étape 11.

**Sinon :** si `avatar` est dans la liste « À créer », son nom n'est pas exactement `avatar`. Regarde les noms avec `ls ~/.orca/bots`. Supprime le mauvais bot dans Orca (clic droit → **Delete bot** / **Supprimer le bot**), recrée-le, puis relance la commande.

- [ ] Étape 10 faite

## Étape 11. Faire créer les 6 autres

**11.1.** Dans Orca, ouvre `avatar` et colle ce message :

```text
Relis ton SOUL.md, puis construis l'équipe, comme il le dit.
```

**11.2.** Il affiche 6 cartes. Sur chacune, compare le nom et le modèle avec ce tableau, puis clique sur **Create bot** / **Créer le bot** :

| Nom exact | Son rôle | Modèle |
|---|---|---|
| `sponsor` | Écrit le besoin et le plan, puis livre | Opus |
| `design-marque` | Nom, ton, écrans, lancement | Sonnet |
| `verificateur` | Écrit les tests et vérifie | Opus |
| `dev` | Écrit le code | Sonnet |
| `controle-securite` | Cherche les failles, peut bloquer | Opus |
| `controle-finops` | Surveille les coûts | Haiku |

Si le modèle est faux, clique sur **Edit** / **Modifier** avant de créer.

**11.3.** Écris à l'Avatar :

```text
Les 6 cartes sont acceptées. Installe les consignes et donne-moi le tableau.
```

**11.4. Vérifie toi-même**, dans le Terminal. Tu peux relancer cette commande sans risque :

```bash
bash ~/Documents/_Sev_FactoryAI/modele-equipe-bots/bots/installer-bots.sh
```

**Tu dois voir**, en dernière ligne : `Les 7 bots ont leur consigne.`

**Sinon :**

- `À créer dans Orca : …` : ces bots manquent ou ont un autre nom. Crée-les à la main comme à l'étape 10.1, avec le nom et le modèle du tableau, puis relance.
- L'Avatar n'affiche aucune carte : crée les 6 bots à la main de la même façon. Le résultat est identique.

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

- [ ] `avatar`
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

# Partie D. Le premier essai

Commence par un projet sans importance. Le circuit complet des 7 bots n'a jamais été essayé : mieux vaut trouver les soucis ici.

## Étape 13. Créer un projet d'essai

**13.1.** Dans le Terminal :

```bash
cd ~/Documents/_Sev_FactoryAI
gh repo create mon-essai --private --template modele-equipe-bots --clone
```

**Tu dois voir** un nouveau dossier. Vérifie que les règles y sont :

```bash
ls ~/Documents/_Sev_FactoryAI/mon-essai/CLAUDE.md ~/Documents/_Sev_FactoryAI/mon-essai/.claude/settings.json
```

Les deux chemins s'affichent, sans `No such file or directory`.

**Sinon :** si le dossier est vide, GitHub n'avait pas fini la copie. Attends un peu, puis lance `cd ~/Documents/_Sev_FactoryAI/mon-essai && git pull origin main`.

**13.2.** Dans Orca, barre de gauche : **Add project** / **Ajouter un projet** → **Browse folder…** / **Parcourir un dossier…** → choisis `Documents` → `_Sev_FactoryAI` → `mon-essai`. Dans une version plus ancienne, le bouton s'appelle **Add Repo**.

**Tu dois voir** `mon-essai` dans la barre de gauche.

- [ ] Étape 13 faite

## Étape 14. Donner l'idée à l'Avatar

Ouvre une nouvelle conversation avec `avatar` et colle ce message. Tu peux changer l'idée, mais garde-la toute petite :

```text
Ouvre le projet mon-essai. Voici ce que je veux :

Quoi : une page web qui affiche une citation au hasard, avec un bouton pour en voir une autre.
Pourquoi : tester l'équipe de bots sur un projet sans risque.
Bon résultat : j'ouvre la page sur mon Mac, je clique, la citation change.
Outils existants : aucun. Pas de base de données, pas de connexion, pas de mise en ligne.
```

**Ce qui va se passer :**

1. Il demande si tu serais gêné que d'autres lisent ce projet. Pour l'essai, réponds « non, projet non sensible ».
2. Il fait travailler les autres : besoin, sécurité, plan, design, relecture.
3. Il te pose peut-être des questions. Elles apparaissent sous **Needs you** (en français : « À traiter » ou « A besoin de vous »).
4. Il te présente le plan.

Laisse Orca ouvert et le capot du Mac levé : tout s'arrête quand le Mac dort.

**Si rien ne bouge :** clique sur le bot actif, puis sur la session en dessous. Une question ou une autorisation attend souvent là.

- [ ] Étape 14 faite, le plan est affiché

## Étape 15. Donner ton go et valider

**15.1. Lis le plan.** Est-ce bien ce que tu veux ? Sinon, dis ce qui ne va pas, avec tes mots.

**15.2. Donne ton go.** Pour un premier projet, réponds :

```text
go B, 1 en parallèle
```

- **B** : les bots font une partie du travail, puis attendent ta validation.
- **1 en parallèle** : une seule partie à la fois. Plus simple à suivre.

Les autres choix : **A**, tu valides une seule fois à la fin ; **C**, tu transmets toi-même chaque consigne.

**15.3. Fusionne la première PR**, celle du plan (« cadrage »). L'Avatar te donne le lien :

1. Ouvre le lien. Tu arrives sur GitHub.
2. L'onglet **Files changed** montre ce qui change.
3. Dans l'onglet **Conversation**, clique sur **Merge pull request**, puis **Confirm merge**.
4. **Tu dois voir** la mention violette **Merged**.
5. Écris à l'Avatar : « PR du cadrage fusionnée ».

**15.4. Recommence à chaque phase.** Les bots codent, testent et contrôlent. L'Avatar t'envoie ensuite un lien, avec les preuves. Tu fusionnes de la même façon et tu le lui dis.

**Personne d'autre que toi ne fusionne.** C'est ton dernier contrôle.

**15.5. Regarde le résultat.** À la fin, demande :

```text
Donne-moi les commandes pour ouvrir l'app sur mon Mac, une par une, avec ce que je dois voir.
```

**Pour tout arrêter :** écris « stop » à l'Avatar. « Reprends » relance.

- [ ] Étape 15 faite. Tu sais utiliser ton équipe de bots.

---

# Après l'essai

**Un vrai projet** : refais les étapes 13 à 15 avec un autre nom à la place de `mon-essai`, en minuscules, sans espace ni accent. Pour la question de l'étape 14, « oui » ou un doute veut dire projet sensible.

**À installer plus tard, seulement quand un projet en a besoin :**

| Outil | Quand | Commande |
|---|---|---|
| Vercel | Mettre l'app en ligne | `npm install -g vercel`, puis `vercel login` |
| Neon | L'app doit garder des données | `npm install -g neonctl`, puis `neonctl auth` |

Vercel et Neon étaient déjà installés sur ton Mac le 21/12. Une fois Vercel relié à un projet, chaque fusion sur `main` met l'app en ligne.

**Pour aller plus loin**, le premier kit (`sev-kit2Survie-Orca.md`) reste la référence : boucle d'une phase (§4), phases en parallèle (§5), usage au quotidien (§7), dépannage pendant un projet (§8).

# Les limites à connaître

- **Les interdictions ne sont pas un verrou parfait.** Elles arrêtent la forme courante d'une commande, pas toutes les variantes ([source](https://code.claude.com/docs/en/permissions)).
- **Protéger `main` dans GitHub** serait plus solide. Pour un dépôt privé, il faut GitHub Pro ou une offre d'équipe ; avec l'offre gratuite, seuls les dépôts publics y ont droit ([source](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches)).
- **Aucune clé ni mot de passe** dans une conversation, un fichier du projet ou une PR.
- **Tous les bots puisent dans le même abonnement.** Le compteur est dans la barre du bas d'Orca.

# Si tu bloques

Écris dans la conversation Claude de ce guide, avec ces trois choses :

```text
Je suis à l'étape : 
J'ai fait : 
Je vois : (colle le message, ou une capture d'écran)
```

Avant de coller, retire tout ce qui ressemble à un mot de passe ou à une clé.

# Sources

- Orca, documentation lue dans le [code d'Orca](https://github.com/stablyai/orca/tree/main/docs/site/content/docs) le 26/12/2026 : [installation](https://orca.dev/docs/install), [bots](https://orca.dev/docs/bots), [sécurité des bots](https://orca.dev/docs/bots/security), [réglages](https://orca.dev/docs/settings). Les noms français viennent de la traduction incluse dans ce code.
- Claude Code : [installation](https://code.claude.com/docs/en/setup), [modes de permission](https://code.claude.com/docs/en/permission-modes)
- Les 9 commandes : [claude-mastery](https://github.com/naiersaidane/claude-mastery), installées avec [skills](https://github.com/vercel-labs/skills)
- [Homebrew](https://brew.sh)
- Les 7 bots : `consigne-avatar-creation-bots-natifs-orca.md`, version 2.1
