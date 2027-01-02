# sev_modele-equipe-bots

**Une équipe de 7 bots pour passer d'une idée à un outil qui marche, sans savoir coder.** Tu décris ce que tu veux dans [Orca](https://orca.dev), les bots planifient, codent et vérifient avec Claude Code, et toi seul décides de ce qui est publié.

Kit V4.1. Prévu pour un Mac.

## Commencer

Dans le Terminal du Mac, colle cette ligne. L'assistant voit s'il s'agit d'une première installation ou d'une mise à jour, demande avant chaque action, et reprend où tu t'es arrêté :

```bash
zsh -c "$(curl -fsSL https://raw.githubusercontent.com/sevadata-service/sev_modele-equipe-bots/main/docs/methode/assistant-installation-orca.sh)"
```

Pour tout faire toi-même, bloc par bloc, et y mettre ta touche : suis [le guide](docs/methode/sev-kit2Survie-Orca-v2-pas-a-pas.md). La version à cocher, `docs/methode/sev-kit2Survie-Orca-v2-pas-a-pas.html`, arrive sur ton Mac avec le modèle.

Dans les deux cas, tu obtiens ton propre dépôt, privé, sur ton compte GitHub, au nom de ton dossier de travail. Ce dépôt public sert seulement à télécharger.

## Ce que contient le dépôt

| Dossier | Contenu |
|---|---|
| `docs/methode/` | Le guide (page et texte), la consigne d'installation, les fiches des rôles, la Bible de projet |
| `bots/` | La consigne de chaque bot et les scripts |
| `.claude/` | Les interdictions et les garde-fous copiés dans chaque projet |
| `docs/exemple-fournitures-a-commander.html` | Un exemple de résultat, avec des données inventées |

## À savoir

- Il faut un abonnement Claude payant. Commence petit : le mode Draft suffit pour voir une idée.
- La version 4.1 a été testée sous Linux, pas encore en entier sur un Mac.
- Les garde-fous limitent les erreurs, ce ne sont pas des verrous parfaits.
- N'écris jamais de mot de passe, de clé ou de donnée client dans un projet.

## Sources

Le kit s'inspire de travaux d'autres auteurs, dont [claude-mastery](https://github.com/naiersaidane/claude-mastery) et [agentic-squad](https://github.com/yoanbernabeu/agentic-squad) (licence MIT). La liste complète est dans l'onglet « Sources » du guide.

## Licence

[MIT](LICENSE) : tu peux utiliser, modifier et partager ce kit, à condition de garder la mention de licence. Il est fourni sans garantie.

Elle ne couvre que le contenu propre à ce dépôt. Les vidéos, posts, outils et dépôts cités dans « Sources » restent à leurs auteurs, avec leurs propres conditions.
