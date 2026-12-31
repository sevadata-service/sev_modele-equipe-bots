#!/usr/bin/env node
// Tes changements dans l'équipe de bots : les essayer, les garder ou les annuler. À lancer dans le dossier du modèle.
//   node bots/mes-changements.mjs etat      liste ce qui diffère de la référence
//   node bots/mes-changements.mjs essayer   donne les changements aux bots, sans rien enregistrer
//   node bots/mes-changements.mjs garder    les écrit dans la référence (la consigne) : ils survivent aux mises à jour
//   node bots/mes-changements.mjs annuler   remet la référence, et range ton essai dans ../anciennes-versions
//   node mes-changements.mjs maj <dossier>  installe une nouvelle version, en y remettant tes changements gardés
// N'envoie rien sur GitHub.
import { spawnSync } from 'node:child_process';
import { closeSync, cpSync, existsSync, mkdirSync, mkdtempSync, openSync, readFileSync, readSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { isatty } from 'node:tty';

const DOCS = ['consigne-foreman-creation-bots-natifs-orca.md', 'fiches-roles-equipe-bots-orca.md', 'bible-projet-modele.md'];
const METHODE = 'docs/methode', CONSIGNE = `${METHODE}/${DOCS[0]}`, JOURNAL = `${METHODE}/mes-changements.md`;
const origine = (doc) => `${METHODE}/origine-${doc}`;
const PROTECTIONS = ['.claude/settings.json', '.claude/hooks/garde-fous.mjs', 'bots/envoi-externe.sh'];
const SENSIBLE = /jamais|interdi|refus|blocage|confidentiel|sécurité|garde-fou|`main`|\bdeny\b/i;

class Arret extends Error {}
const arret = (texte) => { throw new Arret(texte); };
const lire = (f) => readFileSync(f, 'utf8');
const lireSi = (f) => (existsSync(f) ? lire(f) : null);
const ecrire = (f, texte) => { mkdirSync(dirname(f), { recursive: true }); writeFileSync(f, texte); };
const lance = (cmd, ...args) => spawnSync(cmd, args, { encoding: 'utf8', maxBuffer: 5e7 });
const court = (l) => (l.length > 200 ? `${l.slice(0, 200)}…` : l);
const version = (texte) => texte?.match(/Version (\d+\.\d+) /)?.[1];

let entree;
function demande(question, choix) {
  entree ??= isatty(0) ? openSync('/dev/tty', 'r') : 0;
  for (let essais = 0; essais < 6; essais++) {
    process.stdout.write(`${question} `);
    const octets = [], b = Buffer.alloc(1);
    let lu = 0;
    while ((lu = readSync(entree, b, 0, 1, null)) && b[0] !== 10) octets.push(b[0]);
    const r = Buffer.from(octets).toString('utf8').trim();
    if (!choix && r) return r;
    if (choix?.includes(r.toLowerCase())) return r.toLowerCase();
    if (!lu) break;
  }
  return arret('pas de réponse : rien n’a été changé');
}

// Les fichiers de l'équipe contenus dans la consigne.
function blocs(md) {
  const sorties = new Map(), lignes = md.split('\n');
  for (let i = 0; i < lignes.length; i++) {
    const m = lignes[i].match(/^<!-- fichier: (.*) -->$/);
    if (!m) continue;
    while (i < lignes.length && !lignes[i].startsWith('````')) i++;
    const debut = ++i;
    while (i < lignes.length && lignes[i] !== '````') i++;
    sorties.set(m[1], { texte: lignes.slice(debut, i).map((l) => `${l}\n`).join(''), debut, fin: i });
  }
  return sorties;
}
function remplace(md, changes) {
  const lignes = md.split('\n');
  for (const [f, b] of [...blocs(md)].reverse()) {
    if (!changes.has(f)) continue;
    const neuf = changes.get(f).replace(/\n$/, '').split('\n');
    if (neuf.includes('````')) arret(`${f} contient une ligne de quatre accents graves, la consigne ne peut pas le ranger`);
    lignes.splice(b.debut, b.fin - b.debut, ...neuf);
  }
  return lignes.join('\n');
}
function differences() {
  const d = new Map();
  for (const [f, b] of blocs(lire(CONSIGNE))) {
    if (f === 'README.md') continue; // il présente le kit, il ne vient plus de la consigne
    const ici = lireSi(f);
    if (ici !== null && ici !== b.texte) d.set(f, { avant: b.texte, apres: ici.endsWith('\n') ? ici : `${ici}\n` });
  }
  return d;
}
// Version enregistrée dans Git, seulement si c'est la même version de l'équipe.
function enregistre(doc) {
  const r = lance('git', 'show', `HEAD:${METHODE}/${doc}`);
  return r.status === 0 && version(r.stdout) === version(lire(join(METHODE, doc))) ? r.stdout : null;
}
function docsChanges() {
  const d = new Map();
  for (const doc of DOCS) {
    const avant = enregistre(doc), apres = lire(join(METHODE, doc));
    if (avant !== null && avant !== apres) d.set(`${METHODE}/${doc}`, { avant, apres });
  }
  return d;
}

function lignesChangees(avant, apres) {
  const t = mkdtempSync(join(tmpdir(), 'chg-'));
  try {
    writeFileSync(join(t, 'a'), avant); writeFileSync(join(t, 'b'), apres);
    return lance('git', 'diff', '--no-index', '--no-color', '-U0', join(t, 'a'), join(t, 'b')).stdout.split('\n').slice(4).filter((l) => /^[-+]/.test(l));
  } finally { rmSync(t, { recursive: true, force: true }); }
}
function montre(d) {
  const alertes = [];
  for (const [f, { avant, apres }] of d) {
    const l = lignesChangees(avant, apres);
    console.log(`\n${f}`);
    for (const x of l.slice(0, 16)) console.log(`  ${x[0] === '-' ? 'avant :' : 'après :'} ${court(x.slice(1))}`);
    if (l.length > 16) console.log(`  … et ${l.length - 16} lignes de plus`);
    if (PROTECTIONS.includes(f)) alertes.push(`${f} est un garde-fou`);
    for (const x of l) if (x[0] === '-' && SENSIBLE.test(x)) alertes.push(`${f}, règle de sécurité modifiée ou retirée : ${court(x.slice(1).trim())}`);
  }
  if (alertes.length) console.log(`\nATTENTION, ce changement peut affaiblir une protection :\n${[...new Set(alertes)].slice(0, 8).map((a) => `  - ${a}`).join('\n')}`);
  return alertes.length > 0;
}

// Refuse des fichiers abîmés avant qu'ils arrivent aux bots.
function controle(md) {
  const t = mkdtempSync(join(tmpdir(), 'chg-'));
  try {
    for (const [f, b] of blocs(md)) {
      const p = join(t, f);
      ecrire(p, b.texte);
      if (/^(<<<<<<<|>>>>>>>)/m.test(b.texte)) arret(`${f} contient deux versions mélangées`);
      if (f.endsWith('.json')) { try { JSON.parse(b.texte); } catch (e) { arret(`${f} est abîmé : ${e.message}`); } }
      const r = f.endsWith('.mjs') ? lance(process.execPath, '--check', p) : f.endsWith('.sh') ? lance('bash', '-n', p) : null;
      if (r && r.status !== 0) arret(`${f} est abîmé : ${r.stderr.split('\n').find((l) => /rror/.test(l)) ?? r.stderr.slice(0, 200)}`);
    }
    const g = join(t, '.claude/hooks/garde-fous.mjs');
    if (existsSync(g)) {
      const r = lance(process.execPath, g, '--essai');
      if (r.status !== 0) arret(`les garde-fous ne marchent plus :\n${r.stdout.split('\n').filter((l) => l.startsWith('RATÉ')).join('\n') || r.stderr}`);
    }
  } finally { rmSync(t, { recursive: true, force: true }); }
}
function installe() {
  const r = lance('bash', 'bots/installer-bots.sh');
  process.stdout.write(r.stdout + r.stderr);
  if (r.status !== 0 && r.status !== 2) arret('les consignes n’ont pas pu être installées');
}

function coffre(nom) {
  const d = new Date(), z = (n) => String(n).padStart(2, '0');
  const base = join(resolve('..'), 'anciennes-versions', `${nom}-${d.getFullYear()}${z(d.getMonth() + 1)}${z(d.getDate())}-${z(d.getHours())}${z(d.getMinutes())}${z(d.getSeconds())}`);
  let c = base;
  for (let i = 2; existsSync(c); i++) c = `${base}-${i}`;
  mkdirSync(c, { recursive: true });
  return c;
}
function range(dossier, fichiers) {
  for (const f of fichiers) if (existsSync(f)) cpSync(f, join(dossier, f.replace(/^\./, 'point-')), { recursive: true });
}

function garder(d) {
  const alerte = montre(new Map([...d, ...docsChanges()]));
  if (demande('\nGarder ces changements ? (oui / non)', ['oui', 'non']) === 'non') arret('rien n’a été changé, ton essai continue');
  if (alerte && demande('Ils touchent à une protection. Tu es sûr ? (oui / non)', ['oui', 'non']) === 'non') arret('rien n’a été changé, ton essai continue');
  const raison = demande('En une phrase, qu’as-tu changé ?').replace(/\s+/g, ' ');
  const neuf = remplace(lire(CONSIGNE), new Map([...d].map(([f, x]) => [f, x.apres])));
  controle(neuf);
  for (const doc of DOCS) if (!existsSync(origine(doc))) ecrire(origine(doc), enregistre(doc) ?? lire(join(METHODE, doc)));
  ecrire(CONSIGNE, neuf);
  const liste = [...d.keys(), ...docsChanges().keys()].filter((f, i, t) => t.indexOf(f) === i && (f !== CONSIGNE || !d.size));
  const date = new Date().toLocaleDateString('fr-FR');
  ecrire(JOURNAL, `${lireSi(JOURNAL) ?? '# Mes changements\n\nCe que tu as choisi de garder. Une mise à jour les remet dans la nouvelle version.\n'}\n- **${date}** : ${raison} (${liste.join(', ')})\n`);
  console.log(`\nGARDÉ : la référence contient maintenant ton changement. Noté dans ${JOURNAL}.`);
  return raison;
}

function annuler(d) {
  const docs = docsChanges();
  const c = coffre('essai-annule');
  range(c, [...d.keys(), ...docs.keys()]);
  for (const [f, x] of docs) ecrire(f, x.avant);
  for (const [f, b] of blocs(lire(CONSIGNE))) if (d.has(f) || (existsSync(f) && lire(f) !== b.texte)) ecrire(f, b.texte);
  console.log(`ANNULÉ : les bots reviennent à la référence. Ton essai est rangé dans ${c}`);
}

// Fusionne tes changements avec la nouvelle version. Si les deux changent la même phrase, tu choisis.
function fusionne(doc, mienne, base, neuve) {
  const t = mkdtempSync(join(tmpdir(), 'chg-'));
  let r;
  try {
    [mienne, base, neuve].forEach((x, i) => writeFileSync(join(t, String(i)), x));
    r = lance('git', 'merge-file', '-p', '--marker-size=17', join(t, '0'), join(t, '1'), join(t, '2'));
  } finally { rmSync(t, { recursive: true, force: true }); }
  if (r.status === null || r.status > 127) arret(`la fusion de ${doc} a échoué : ${r.stderr}`);
  const sortie = [];
  let a = null, b = null;
  for (const l of r.stdout.split('\n')) {
    if (/^<{17}/.test(l)) a = [];
    else if (a && !b && /^={17}$/.test(l)) b = [];
    else if (b && /^>{17}/.test(l)) {
      console.log(`\n${doc} : la mise à jour et toi avez changé le même passage.`);
      console.log(`  1. Ta version :\n${a.map((x) => `     ${court(x)}`).join('\n') || '     (rien)'}`);
      console.log(`  2. La nouvelle :\n${b.map((x) => `     ${court(x)}`).join('\n') || '     (rien)'}`);
      if ([...a, ...b].some((x) => SENSIBLE.test(x))) console.log('  Ce passage parle de sécurité : en cas de doute, prends la 2.');
      sortie.push(...(demande('Laquelle ? (1 / 2)', ['1', '2']) === '1' ? a : b));
      a = b = null;
    } else (b ?? a ?? sortie).push(l);
  }
  return sortie.join('\n');
}

function maj(source) {
  const neufs = new Map(DOCS.map((doc) => [doc, lireSi(join(source, doc)) ?? arret(`${doc} est absent`)]));
  let ancienne = lireSi(CONSIGNE);
  if (ancienne !== null) {
    const d = differences();
    if (d.size) {
      console.log('Ton équipe a des changements pas encore gardés :');
      montre(d);
      const r = demande('\n1. Les garder  2. Les annuler  3. Arrêter là. Ton choix ? (1 / 2 / 3)', ['1', '2', '3']);
      if (r === '3') arret('rien n’a été changé');
      if (r === '1') garder(d); else annuler(d);
      ancienne = lire(CONSIGNE);
    }
  }
  const perso = ancienne !== null && DOCS.every((doc) => existsSync(origine(doc)));
  // Le README présente le kit : il n'est plus rangé dans la consigne, et le fichier en place reste tel quel.
  const sansReadme = (md) => md.replace(/<!-- fichier: README\.md -->\n+````[\s\S]*?\n````\n+/, '');
  const finals = new Map([...neufs].map(([doc, neuf]) => [doc, perso ? fusionne(doc, sansReadme(lire(join(METHODE, doc))), sansReadme(lire(origine(doc))), neuf) : neuf]));
  controle(finals.get(DOCS[0]));
  const c = coffre('ancien-modele-orca'), nouveaux = blocs(finals.get(DOCS[0]));
  range(c, [...new Set(['docs/methode', 'bots', '.claude', 'CLAUDE.md', 'README.md', '.gitignore', 'Work', ...nouveaux.keys()])].filter((f) => !/^(bots|\.claude|Work)\//.test(f)));
  // Fichiers d'une ancienne version qui ne servent plus : la copie est dans anciennes-versions.
  if (ancienne === null) { rmSync(METHODE, { recursive: true, force: true }); rmSync('bots', { recursive: true, force: true }); }
  else for (const f of blocs(ancienne).keys()) if (!nouveaux.has(f) && f !== 'README.md') rmSync(f, { force: true });
  for (const [doc, texte] of finals) {
    ecrire(join(METHODE, doc), texte);
    if (perso) ecrire(origine(doc), neufs.get(doc));
  }
  for (const [f, b] of nouveaux) ecrire(f, b.texte);
  console.log(`\nVersion ${version(finals.get(DOCS[0]))} en place : ${nouveaux.size} fichiers${perso ? ', avec tes changements' : ''}. L’ancienne est dans ${c}`);
  installe();
}

const [action, source] = process.argv.slice(2);
try {
  if (!existsSync(METHODE) && !existsSync('bots')) arret('lance cette commande dans le dossier sev_modele-equipe-bots');
  if (action === 'maj') maj(source ?? arret('indique le dossier de la nouvelle version'));
  else if (['etat', 'essayer', 'garder', 'annuler'].includes(action)) {
    const d = differences(), tout = new Map([...d, ...docsChanges()]);
    if (!tout.size) console.log('Aucun changement : les bots suivent la référence.');
    else if (action === 'etat') montre(tout);
    else if (action === 'essayer') {
      montre(tout);
      controle(remplace(lire(CONSIGNE), new Map([...d].map(([f, x]) => [f, x.apres]))));
      console.log(''); installe();
      console.log('\nESSAI en cours : les bots suivent tes changements. Rien n’est enregistré.');
    } else if (action === 'garder') { garder(d); installe(); }
    else { montre(tout); if (demande('\nAnnuler ces changements ? (oui / non)', ['oui', 'non']) === 'non') arret('rien n’a été changé'); annuler(d); installe(); }
  } else console.log(lire(process.argv[1]).split('\n').slice(1, 8).map((l) => l.slice(3)).join('\n'));
} catch (e) {
  if (!(e instanceof Arret)) throw e;
  console.log(`\nARRÊT : ${e.message}.`);
  process.exitCode = 1;
} finally { if (entree) closeSync(entree); }
