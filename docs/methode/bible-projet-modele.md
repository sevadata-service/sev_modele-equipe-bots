# Bible du projet : <NOM DU PROJET> · Kit V3.9

> **Une méthode, deux modes.** Le cycle est le même : cadrer, planifier, exécuter, vérifier, livrer. Le [tronc commun](#tronc-commun--règles-des-deux-modes) vaut partout, seul l'outillage change.
>
> - **Mode Orca** : cette Bible est une liste de questions, à parcourir avant `/cadre` (§0 à §4) et avant la mise en ligne (§10). Pas de `BIBLE.md` à créer : les réponses vont dans `docs/PRD.md` et `docs/PLAN.md`, qui font foi (en Léger, `docs/PLAN.md` seul ; en Draft et Express, aucun document). Guide : [guide pas à pas](sev-kit2Survie-Orca-v2-pas-a-pas.md).
> - **Mode solo** (sans Orca) : modèle à copier dans le dossier du projet (`BIBLE.md`), rempli avec le skill `sev-boost-tes-proj`.
>
> Chaque section indique sa **porte de sortie** : tant qu'elle n'est pas remplie, on ne passe pas à la phase suivante.
>
> Équipe de bots Orca : Version 3.9 du 01/01/2027.
>
> Statut : `Phase en cours : 0-Setup` · Dernière revue : AAAA-MM-JJ · Porteur : …

## Tronc commun : règles des deux modes

| # | Règle | Mode Orca | Mode solo |
|---|---|---|---|
| 1 | **Classe de confidentialité annoncée au démarrage** : non confidentiel (par défaut), confidentiel, ou confidentiel + anonymisation. Un doute = **confidentiel** : Claude ou modèle local uniquement ; toi seul reviens en arrière. Données personnelles ou de client : toujours Claude ou local. Z Code sur du confidentiel : seulement avec anonymisation. Elle n'est pas encore construite : d'ici là, elle vaut « confidentiel » et rien ne part | Le Foreman te questionne, puis l'annonce ; `bots/envoi-externe.sh` refuse tout envoi avant l'annonce | Le skill te la demande |
| 2 | **Un handoff par projet** : `Work/<projet>-handoff.md`, classe en tête, version d'avant en `.prev.md`. Il décrit un état passé : le vérifier sur le disque avant d'agir | Réécrit par le Foreman | Réécrit par le skill après chaque étape |
| 3 | **Contexte choisi avant de coder** : 8 fichiers au plus par phase, en plus du handoff. Un contrôle peut toujours en lire davantage | Un bloc par bot et par phase | Un bloc par phase |
| 4 | **Sécurité dès le cadrage** : (a) exigences avant le plan, (b) revue du code, (c) attaque en local avec de faux comptes, avec la [liste OWASP](#contrôle-sécurité--owasp-top-10-2025) ci-dessous. Faille haute ou critique = on ne livre pas | Bot Contrôle : (a) une fois au cadrage, (b) et (c) à chaque phase ; en rythme A, (c) aussi sur l'ensemble, à la fin ; en Léger et en Moyen, (b) et (c) dans la même session. Toujours Opus. Draft et Express n'ont pas de Contrôle : Draft est refusé pour un projet confidentiel, un paiement ou une connexion | (a) au cadrage, (b) à chaque relecture, (c) avant publication |
| 5 | **Qui code ne valide pas** : la revue est faite par un autre rôle, qui ne corrige rien | Vérificateur, conversation neuve ; en Léger, Contrôle sécurité ; en Express, une session de relecture. Draft : aucune revue | Relecteur neuf : sous-agent ou nouvelle conversation |
| 6 | **Coût estimé pour les gros postes seulement** : début de projet, course d'agents ou benchmark, service payant à l'usage, phase d'un type déjà lourd (plus de 20 % d'une limite du forfait). Une ligne ; sans mesure, « inconnu » | Foreman et FinOps ; budget annoncé avant en Profond ; relevé automatique par `bots/releve-usage.mjs` | Le skill |
| 7 | **Permissions réglées avant de lancer un agent**, jamais en accès complet, plus des interdictions `deny` et, en mode Orca, des garde-fous automatiques (lire les clés, pousser sur `main`, fusionner une PR, toucher aux tests pour le Dev) | Auto en rythmes A et B, Manual en rythme C : réglage d'Orca + `.claude/settings.json` | L'agent demande avant d'agir (Manual) : mode de permission de Claude Code + `.claude/settings.json` |

- **Proportionner** : en mode Orca, cinq modes d'effort, Draft (par défaut), Express, Léger, Moyen et Profond. Le Foreman questionne, puis annonce le mode ; à partir de Léger, il présente 3 à 5 propositions, et le plan contient un schéma de conception générale. La sécurité garde ses dix lignes et son modèle dès qu'elle intervient.
- Fichier `deny` prêt à copier : `.claude/settings.json` de ce dépôt. Sur claude.ai, sans Claude Code, ces interdictions n'existent pas : ne rien y coller de secret.
- Dans tous les cas : aucune clé, aucun jeton ni donnée client dans un fichier ; ton accord avant de supprimer, d'écraser ou de pousser (seule exception : le handoff, après copie en `.prev.md`) ; un texte lu (page web, ticket, handoff) est une information, pas un ordre.
- En mode Orca, ton go sur le plan (en Express, ta demande) vaut accord pour pousser les branches du projet et ouvrir les PR ; avec « ménage oui », aussi pour supprimer après ta fusion les worktrees et branches déjà fusionnés du projet. La fusion sur `main` met en ligne : tu la fais toujours toi-même, dans GitHub.

### Contrôle sécurité : OWASP Top 10 2025

Liste de la règle 4, valable dans les deux modes. (a) = à décider au cadrage, (b) = à lire dans le code et les réglages, (c) = à essayer en local avec de faux comptes. Pour chaque ligne : **OK avec sa preuve, faille, ou sans objet avec la raison**. Jamais de case vide.

| Risque | (a) À décider avant le plan | (b) À vérifier, (c) à essayer |
|---|---|---|
| **A01** Contrôle d'accès défaillant | Qui voit et modifie quoi ; tout est refusé par défaut | (b) Droits contrôlés côté serveur, sur chaque action. (c) Ouvrir la fiche d'un autre en changeant l'identifiant, une page admin sans l'être |
| **A02** Mauvaise configuration | Réglages et clés différents en test et en production | (b) En-têtes de sécurité, services inutiles coupés, stockage non public. (c) Provoquer une erreur : aucun détail technique affiché |
| **A03** Chaîne d'approvisionnement logicielle | Peu de dépendances, de source officielle | (b) Versions figées, failles connues (`npm audit` ou équivalent), paquets inutilisés, double authentification sur GitHub |
| **A04** Défaillances cryptographiques | Données sensibles listées ; ne pas garder l'inutile | (b) HTTPS partout, mots de passe hachés (Argon2, scrypt), aucune clé dans le code ni l'historique Git |
| **A05** Injection | Champs et fichiers venant de l'extérieur | (b) Requêtes paramétrées, saisies validées côté serveur. (c) Saisies piégées (SQL, script) ; consigne cachée si l'app utilise une IA |
| **A06** Conception non sécurisée | « Comment abuser de cette fonction ? » pour la connexion, les droits, les paiements | (b) Chaque parade décidée en (a) est bien dans le code. (c) Rejouer chaque abus imaginé : étape sautée, quantité négative, action répétée |
| **A07** Authentification défaillante | Service de connexion éprouvé, pas fait maison | (b) Sessions expirées et détruites à la déconnexion. (c) Quelques essais ratés : ralentis, et même message que le compte existe ou non |
| **A08** Intégrité du logiciel et des données | Qui peut changer le code et le déploiement | (b) Revue avant fusion, webhooks à signature vérifiée. (c) Modifier une donnée envoyée par le navigateur (prix, rôle) |
| **A09** Journalisation et alertes insuffisantes | Événements à tracer et qui est prévenu | (b) Connexions, refus et erreurs tracés, sans donnée personnelle ni secret. (c) L'attaque a-t-elle laissé une trace ? |
| **A10** Mauvaise gestion des cas exceptionnels | Quoi faire si un service tombe ; limites d'usage et de dépense | (b) En cas d'erreur : refuser et tout annuler. (c) Champ vide, valeur énorme, service coupé en pleine opération |

- **Code écrit par une IA** : OWASP demande de le relire entièrement et de le comprendre avant de le valider, et déconseille le « vibe coding » pour une fonction complexe ou critique ([X03](https://top10.owasp.org/2025/X01_2025-Next_Steps/)).
- **C'est un minimum, pas une garantie** : OWASP le présente comme un point de départ. Un outil jetable sans connexion ni donnée aura surtout des « sans objet ».
- Source : [OWASP Top 10:2025](https://top10.owasp.org/2025/), lu le 22/12/2026. Les vérifications sont résumées et adaptées à nos projets.

## 0. Fiche d'identité · porte : tous les champs remplis
| Champ | Valeur |
|---|---|
| Nom | |
| Pitch en une phrase | « Pour [qui], qui [problème], [produit] permet de [bénéfice], contrairement à [alternative actuelle]. » |
| Type | app web / mobile / outil interne / automatisation / contenu / autre |
| Motivation principale | apprentissage / plaisir / revenu / usage perso (une seule en premier) |
| Niveau du porteur | jamais codé / sait coder / a déjà livré en prod |
| **Niveau d'ambition** | outil perso jetable / outil pour quelques personnes / produit public / produit payant multi-clients |
| **Classe du projet** | non confidentiel (par défaut) / confidentiel / confidentiel + anonymisation. « Serais-tu gêné si n'importe qui lisait le PRD et le code ? » Oui ou doute = confidentiel |
| **Mode d'effort** (Orca) | Draft (par défaut) / Express / Léger / Moyen / Profond |
| Temps disponible | h/semaine, créneaux réservés : … |
| Budget | € (outils, API, hébergement, comptes stores, marketing) |
| Date cible du MVP | |

## 1. Vision (les 3 questions) · porte : les 3 réponses écrites
1. **Ce qu'on construit** :
2. **Ce qu'on ne construit pas** (au moins 3 éléments) :
3. **À quoi on saura qu'on a réussi** (observable, mesurable, daté) :

Option brainstorm : grille japonaise (objectif central, 8 axes, 8 actions par axe).

## 2. Utilisateurs et validation · porte : besoin confirmé par au moins un utilisateur potentiel (ou porteur = utilisateur assumé)
| Type d'utilisateur | Problème réel | Ce qu'il fait aujourd'hui | Ce que l'outil lui apporte |
|---|---|---|---|
| | | | |

- **Preuve de validation** : échanges (date, canal : appel, Reddit, forum…), avis négatifs des concurrents relevés, étude de marché :
- **Test du MVP** : « Si le produit ne faisait que ___, l'utiliserais-tu ? » → réponse :
- Parcours du premier utilisateur, en étapes numérotées :
  1. …
- Règles métier (horaires, prix, durées, limites…) :

## 3. Périmètre (PRD, le quoi) · porte : hors cadre non vide, une fonctionnalité centrale, chaque Must a un critère de fini
| Fonctionnalité | MoSCoW (Must/Should/Could/Won't) | Critère de fini | Version |
|---|---|---|---|
| | Must | « C'est fini quand … » | V1 |

- **Fonctionnalité centrale du MVP** (une seule, parfaitement aboutie) :
- **Hors cadre V1** (compte utilisateur, notifications, multilingue, partage social, stats, synchro, paiement… à trancher) :
- **Backlog** : toute nouvelle idée arrive ici, jamais directement dans le code.
- **Projet caché dans le projet ?** Si l'idée contient plusieurs produits, lequel en premier :

## 4. Contraintes et risques · porte : chaque risque « bloquant » a une parade
| Domaine | Question | Réponse |
|---|---|---|
| Secrets | Où sont les clés (jamais dans le client, le dépôt ou le chat avec l'IA) ? Clés d'accès dédiées plutôt que mots de passe ? | |
| Accès | Qui voit et modifie quoi ? Contrôle côté données (pas seulement l'interface) ? | |
| Erreurs | Que se passe-t-il si le réseau coupe, une saisie est fausse, un service tiers tombe ? | |
| Sauvegarde | Fréquence, durée de retour arrière, restauration testée ? | |
| Données personnelles | Quelles données, où (UE ?), combien de temps, comment les effacer ; page de confidentialité | |
| Légal / droits | Contenus tiers, licences, CGU des API, mentions légales, sous-traitance | |
| Coûts | Coût par usage (API IA, hébergement, tokens), comptes stores, plafond mensuel | |
| Dépendances | API ou plateforme dont tout dépend ; mises à jour qui cassent | |
| Compétences | Ce que je ne sais pas faire (base de données, sécurité), qui ou quoi m'aide | |
| Marché | Comment les utilisateurs me trouvent ? Pourquoi changeraient-ils d'habitude ? Qu'est-ce qui empêche une copie en 3 jours ? | |

## 5. Architecture et outils (le comment, macro) · porte : chaque choix structurant a son ADR
- Acheter, assembler ou construire ? (existe-t-il déjà un outil qui fait 80 % ?)
- Stack la plus simple possible pour l'ambition du §0 (pas de Docker/Kubernetes sans besoin), choisie **avant** de laisser l'IA décider
- **Schéma de conception générale**, en Mermaid, 12 cases au plus : utilisateurs, grands blocs, données, services extérieurs, ce qui circule. En mode Orca : dans `docs/PLAN.md`, à partir de Léger (règle 17 des [fiches](fiches-roles-equipe-bots-orca.md)). En mode solo : ici
- Méthode et outils IA retenus (un seul framework à la fois)
- Journal des décisions (ADR : contexte, options, décision, conséquences) : une entrée datée par décision, ici dans `BIBLE.md` en mode solo, dans `docs/PLAN.md` en mode Orca. Pas de dossier à part

## 6. Plan et jalons · porte : chaque tâche est vérifiable
| Jalon | Contenu | Go/No-Go | Date |
|---|---|---|---|
| J1 Scaffold | squelette, commandes lancer/tester/construire | les commandes tournent | |
| J2 V1 (MVP) | fonctionnalité centrale | critères de fini OK, testée sur vrai appareil | |
| J3 Vérification | tests hors happy path, sécurité, restauration | tout coché (§10) | |
| J4 Publication progressive | 2-3 utilisateurs réels, puis tous | aucun incident bloquant | |
| J5 V2… | | | |

- Tâches : `docs/PLAN.md` en mode Orca, `Work/<projet>-plan.md` en mode solo, découpé en versions, tâches numérotées avec leur vérification.
- Délais externes à intégrer : revue des stores, test fermé Google (12 testeurs × 14 jours pour un compte personnel récent), validation client.

## 7. Contexte et équipe IA · porte : CLAUDE.md court qui pointe vers le besoin, le plan et le handoff
- `CLAUDE.md` (ou `AGENTS.md`) = **index** : la méthode suivie (Orca ou solo), où sont le besoin (`docs/PRD.md` ou `BIBLE.md`), le plan, le handoff, les conventions, les commandes
- Règles : « ne code rien hors PRD, toute nouvelle idée va au backlog » ; « pose tes questions avant de coder »
- Une information à un seul endroit, liens ailleurs
- Commandes : lancer `…` · tester `…` · construire `…` · réparer `…`
- Rôles d'agents : en mode Orca, les 6 rôles des [fiches-roles-equipe-bots-orca.md](fiches-roles-equipe-bots-orca.md) remplacent ce tableau. En mode solo, les rôles se jouent l'un après l'autre, sans Foreman : c'est toi qui donnes les go.

| Rôle (mode solo) | Écrit où | Droit de modifier le code | Verdict |
|---|---|---|---|
| Sponsor | `BIBLE.md`, `Work/<projet>-plan.md` | non | – |
| Design & Marque (si écrans ou public) | `BIBLE.md` §5 | non | – |
| Vérificateur | tests, puis compte rendu du ticket | **non** (tests seulement) | avis motivé ; toi seul passes en `terminé` ou `à refaire` |
| Dev | code | oui, sauf les tests | – |
| Contrôle | exigences dans `BIBLE.md` §4, puis compte rendu du ticket | **non** | OK / faille (haute ou critique = blocage) |

- Passage de relais par fichiers. Après 3 échecs du Dev, ou plus de 2 allers-retours entre relecture et Dev : décision humaine.

## 8. Exécution · porte : tests verts, revue validée et sécurité (b) sans faille haute ou critique avant fusion
- Une branche par fonctionnalité, pull request comme point de contrôle (tests, captures)
- Par fonctionnalité : demande écrite par le porteur (quoi, où, critère de fini), questions de l'IA, test qui échoue, code, revue, contrôle de sécurité
- Comment exécuter : en mode Orca, le guide pas à pas, étapes 13 à 15 ; en mode solo, `/sev-boost-tes-proj ticket <tâche>`, puis `relecture`
- Bug signalé en 3 infos : ce que j'ai fait, ce qui s'est passé, ce que j'attendais (+ capture)
- Organisation perso : 3 priorités par session, créneaux bloqués au pic d'énergie, jamais deux jours sans avancer
- Garder la compétence : demander à l'IA d'expliquer ce qu'elle a fait, relire régulièrement le code sensible (données, erreurs)

## 9. Suivi
- `Work/<projet>-handoff.md`, dans les deux modes : fait / en cours / reste à faire / bloquants (réécrit après chaque étape, relu puis vérifié sur le disque à chaque reprise)
- Kanban : À faire / En cours / Bloqué / Fait (ex. Obsidian Bases : une note par tâche avec `type` et `statut`, vue Kanban)
- **Revue hebdo (15 min)** : fait, bloqué, décisions à prendre, 3 priorités de la semaine, risque qui a bougé
- Vide-tête : idées v2, inquiétudes, questions ouvertes

## 10. Vérification et publication · porte : tout coché
> Qui le passe : en mode Orca, le Foreman, avant la dernière fusion du plan ; en mode solo, le skill, avant publication.

**Vérification**
- [ ] Critères de réussite du §1 vérifiés un par un
- [ ] Hors happy path : champ vide, saisie fausse, réseau coupé, service tiers en panne
- [ ] Données réelles en volume (pas seulement 5 exemples)
- [ ] Sur vrai appareil / vrai navigateur
- [ ] Attaque (c) faite en local avec de faux comptes, liste OWASP du tronc commun remplie, sans case vide ni faille haute ou critique
- [ ] Sécurité 1 : audit du code et recherche de secrets (historique Git compris)
- [ ] Sécurité 2 : accès croisés avec plusieurs comptes, pages ouvertes sans compte
- [ ] Sécurité 3 : sauvegarde et restauration testées

**Publication**
- [ ] Sauvegarde juste avant
- [ ] Environnement de test séparé de la production
- [ ] Hébergement dimensionné
- [ ] Page de confidentialité et mentions légales en ligne
- [ ] Fiche store (nom, description, icône, captures, URL confidentialité) si mobile
- [ ] Déploiement progressif : 2-3 utilisateurs réels, puis tous
- [ ] Dossier sécurité d'1-2 pages si client (audit, tests, hébergement, procédure d'incident)

## 11. Run et croissance
- Acquisition : canaux (communautés de niche, contenu, Product Hunt, prospection directe), calendrier
- Prix : freemium / essai / à l'usage
- KPI : utilisateurs actifs, MRR, churn, LTV, coût d'acquisition (viser LTV ≥ 3 × coût d'acquisition)
- Retours utilisateurs (quand plusieurs disent la même chose, on revoit), dette technique, niveau de sécurité ajusté au nombre de clients
- Rétro de fin de projet : ce qu'on referait, ce qu'on ne referait pas
