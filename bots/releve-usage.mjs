#!/usr/bin/env node
// Relevé de consommation d'un projet, lu dans les journaux de Claude Code. Lecture seule, rien n'est envoyé.
// Usage : node releve-usage.mjs --projet sev_mon-outil --depuis 2026-12-26T10:00 [--jusqu-a 2026-12-26T18:00]
import { createReadStream, existsSync, readdirSync, statSync } from 'node:fs';
import { createInterface } from 'node:readline';
import { homedir } from 'node:os';
import { basename, join } from 'node:path';

// Prix en $ par million de jetons : entrée, sortie, écriture cache 5 min, écriture cache 1 h, lecture cache.
// Source : https://platform.claude.com/docs/en/about-claude/pricing
const PRIX_LUS_LE = '26/12/2026';
const OPUS = [4, 20, 5, 8, 0.2];
const SONNET = [2, 10, 2.5, 4, 0.1];
const HAIKU = [0.1, 0.5, 0.125, 0.2, 0.01];
const HAIKU_LONG = [0.5, 2.5, 0.625, 1, 0.05]; // plus de 100 000 jetons en entrée
const PRIX = {
  'claude-opus-5-6': OPUS, 'claude-opus-5-5': OPUS,
  'claude-sonnet-5-6': SONNET, 'claude-sonnet-5-5': SONNET,
  'claude-haiku-5-5': HAIKU,
};

const arg = (nom) => {
  const i = process.argv.indexOf(`--${nom}`);
  return i > 0 ? process.argv[i + 1] : undefined;
};
const projet = arg('projet');
const debut = Date.parse(arg('depuis') ?? '');
const fin = arg('jusqu-a') ? Date.parse(arg('jusqu-a')) : Date.now();
if (!projet || Number.isNaN(debut) || Number.isNaN(fin)) {
  console.error('Usage : node releve-usage.mjs --projet <projet> --depuis AAAA-MM-JJTHH:MM [--jusqu-a AAAA-MM-JJTHH:MM]');
  process.exit(1);
}

// Dossier de Claude Code, plus celui de chaque compte ajouté dans Orca.
const profils = ['Orca', 'orca']
  .map((nom) => join(homedir(), 'Library', 'Application Support', nom, 'claude-profiles'))
  .filter(existsSync)
  .flatMap((d) => readdirSync(d).map((id) => join(d, id, 'home')));
const racines = [...new Set([process.env.CLAUDE_CONFIG_DIR, join(homedir(), '.claude'), ...profils].filter(Boolean))]
  .flatMap((r) => [join(r, 'projects'), join(r, 'transcripts')])
  .filter(existsSync);

function* journaux(dossier) {
  for (const e of readdirSync(dossier, { withFileTypes: true })) {
    const chemin = join(dossier, e.name);
    if (e.isDirectory()) yield* journaux(chemin);
    else if (e.name.endsWith('.jsonl') && statSync(chemin).mtimeMs >= debut) yield chemin;
  }
}

const texteDe = (contenu) =>
  typeof contenu === 'string' ? contenu
    : Array.isArray(contenu) ? contenu.map((b) => b?.text ?? '').join('\n') : '';

// Un dossier est au projet s'il porte son nom, ou celui d'un de ses worktrees.
const estDuProjet = (dossier) =>
  dossier.split(/[\\/]/).some((p) => p === projet || p.startsWith(`${projet}-phase-`)
    || ['brouillon', 'express', 'integration'].some((x) => p.startsWith(`${projet}-${x}`)));
const botDuDossier = (dossier) => dossier.match(/[\\/]\.orca[\\/]bots[\\/]([^\\/]+)/)?.[1];

const appels = new Map(); // un appel est écrit sur plusieurs lignes : on garde le maximum de chaque compteur
const signatures = new Map(); // session -> bot qui l'a ouverte
const lieux = new Map(); // session -> bot chez qui elle a commencé, et si elle touche au projet
let illisibles = 0;

for (const racine of racines) {
  for (const fichier of journaux(racine)) {
    const lignes = createInterface({ input: createReadStream(fichier), crlfDelay: Infinity });
    for await (const ligne of lignes) {
      if (!ligne.trim()) continue;
      let l;
      try { l = JSON.parse(ligne); } catch { illisibles++; continue; }
      const session = l.sessionId ?? basename(fichier, '.jsonl');
      if (l.cwd) {
        const lieu = lieux.get(session) ?? { bot: botDuDossier(l.cwd), projet: false };
        lieu.projet ||= estDuProjet(l.cwd);
        lieux.set(session, lieu);
      }
      if (l.type === 'user' && !signatures.has(session)) {
        const m = texteDe(l.message?.content).match(/Bot\s*:\s*`?([a-z-]+)`?\s*·\s*Projet\s*:/);
        if (m) signatures.set(session, m[1]);
      }
      const u = l.message?.usage;
      const quand = Date.parse(l.timestamp ?? '');
      if (l.type !== 'assistant' || !u || !(quand >= debut && quand <= fin)) continue;
      const cle = l.message.id ? `${l.message.id}:${l.requestId ?? ''}` : l.uuid;
      const a = appels.get(cle) ?? { session, modele: l.message.model ?? 'inconnu', n: [0, 0, 0, 0, 0] };
      const ecrit1h = u.cache_creation?.ephemeral_1h_input_tokens ?? 0;
      const ecrit = Math.max(u.cache_creation_input_tokens ?? 0, ecrit1h);
      [u.input_tokens, u.output_tokens, ecrit - ecrit1h, ecrit1h, u.cache_read_input_tokens]
        .forEach((v, i) => { a.n[i] = Math.max(a.n[i], v ?? 0); });
      if (u.speed === 'fast') a.rapide = true;
      appels.set(cle, a);
    }
  }
}

const bilan = new Map();
let rapide = false;
for (const { session, modele, n, rapide: r } of appels.values()) {
  const { bot, projet: duProjet } = lieux.get(session) ?? {};
  if (!bot && !duProjet) continue;
  const jetons = n.reduce((s, v) => s + v, 0);
  if (!jetons) continue;
  rapide ||= Boolean(r);
  const base = modele.replace(/-\d{8}$/, '').replace(/\[.*\]$/, '');
  let prix = PRIX[base];
  if (prix === HAIKU && n[0] + n[2] + n[3] + n[4] > 100_000) prix = HAIKU_LONG;
  const qui = bot ?? signatures.get(session) ?? 'non attribué';
  const cle = `${qui}|${bot ? 'conversation' : 'sessions de travail'}|${base}`;
  const b = bilan.get(cle) ?? { qui, ou: cle.split('|')[1], modele: base, appels: 0, jetons: 0, cout: 0, inconnu: false };
  b.appels++;
  b.jetons += jetons;
  if (prix) b.cout += n.reduce((s, v, i) => s + (v * prix[i]) / 1e6, 0);
  else b.inconnu = true;
  bilan.set(cle, b);
}

const lignes = [...bilan.values()].sort((a, b) => b.cout - a.cout || b.jetons - a.jetons);
if (!lignes.length) {
  console.log(`Aucune consommation trouvée pour ${projet} sur la période : écrire « inconnu ».`);
  process.exit(0);
}
const nb = (v) => (v / 1e6).toFixed(2).replace('.', ',');
const usd = (v) => v.toFixed(2).replace('.', ',');
const date = (t) => new Date(t).toLocaleString('fr-FR', { dateStyle: 'short', timeStyle: 'short' });
const total = lignes.reduce((s, b) => s + b.cout, 0);
console.log(`Relevé ${projet}, du ${date(debut)} au ${date(fin)}\n`);
console.log('| Bot | Où | Modèle | Appels | Jetons (M) | Équivalent API ($) | Part |');
console.log('|---|---|---|---|---|---|---|');
for (const b of lignes) {
  const cout = b.inconnu ? 'tarif inconnu' : usd(b.cout);
  const part = b.inconnu || !total ? '' : `${Math.round((100 * b.cout) / total)} %`;
  console.log(`| ${b.qui} | ${b.ou} | ${b.modele} | ${b.appels} | ${nb(b.jetons)} | ${cout} | ${part} |`);
}
const somme = (c) => lignes.reduce((s, b) => s + b[c], 0);
console.log(`| **Total** | | | ${somme('appels')} | ${nb(somme('jetons'))} | ${usd(total)} | |`);
console.log(`\nPrix lus le ${PRIX_LUS_LE}. Équivalent API, pas une facture : l'abonnement se suit dans la barre d'Orca.`);
console.log('Les conversations des bots sont comptées en entier sur la période, même si un autre projet avançait en même temps.');
if (lignes.some((b) => b.inconnu)) console.log('Total incomplet : au moins un modèle sans tarif connu.');
if (rapide) console.log('Mode rapide utilisé : coût sous-estimé.');
if (illisibles) console.log(`${illisibles} ligne(s) de journal illisible(s), ignorée(s).`);
