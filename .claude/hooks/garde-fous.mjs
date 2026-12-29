#!/usr/bin/env node
// Garde-fous de l'équipe. Claude Code lance ce fichier avant chaque action de ses outils (hook PreToolUse).
// Il ne modifie rien et n'envoie rien : il laisse passer, ou il refuse et dit pourquoi.
//   1. Le Dev ne touche ni aux tests, ni au PRD, au PLAN et aux rapports. Contrôlé aussi au commit, donc valable pour Z Code.
//   2. Rien ne part sur main, aucune PR n'est fusionnée.
//   3. Aucun fichier de clés affiché, aucune clé écrite ou commitée.
//   4. Aucun fichier supprimé hors du projet.
//   5. Un bot ne modifie pas ses propres garde-fous. Seul le Foreman le peut, sur ta demande.
// Vérifier qu'il marche : node .claude/hooks/garde-fous.mjs --essai
import { execFileSync, spawnSync } from 'node:child_process';
import { closeSync, existsSync, mkdirSync, mkdtempSync, openSync, readFileSync, readSync, realpathSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { homedir, tmpdir } from 'node:os';
import { basename, dirname, isAbsolute, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const TESTS = /(^|\/)(tests?|e2e|__tests__)\/|\.(test|spec)\.[^/]+$/;
const PLAN = /^docs\/(PRD|PLAN|DESIGN|VERIFICATION)\.md$|^Work\/[^/]*rapport-securite\.md$/;
const VERROUS = /^\.claude\/(settings\.json|settings\.local\.json|hooks\/)/;
const ECRIVENT_LES_TESTS = ['verificateur', 'controle-securite', 'foreman'];
const CLES = /(^|\/)\.env(\.[^/]+)?$/;
const CLES_MODELE = /\.(example|sample|template)$/;
// Avant un commit sur la même ligne, seules ces commandes sont admises : elles ne changent aucun fichier.
const SANS_EFFET = ['cd', 'echo', 'printf', 'cat', 'true', 'pwd', 'set', 'date', 'EOF', 'if', 'fi', '['];
const SANS_EFFET_GIT = ['add', 'commit', 'status', 'diff', 'log', 'show', 'push', 'rev-parse', 'branch', 'fetch', 'config'];
const SECRETS = /-----BEGIN [A-Z ]*PRIVATE KEY|AKIA[0-9A-Z]{16}|gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}|(^|[^A-Za-z])sk-[A-Za-z0-9_-]{20,}|tvly-[A-Za-z0-9_-]{16,}|xox[abprs]-[A-Za-z0-9-]{10,}|AIza[A-Za-z0-9_-]{30,}|eyJ[A-Za-z0-9_-]{15,}\.eyJ/m;
const CHERCHEURS = ['grep', 'egrep', 'rg', 'sed', 'awk'];
const LECTEURS = [...CHERCHEURS, 'cat', 'head', 'tail', 'less', 'more', 'bat', 'cut', 'strings', 'xxd', 'od', 'base64', 'nl', 'sort', 'open'];

class Refus extends Error {}
class Demande extends Error {}
const refuse = (texte) => { throw new Refus(texte); };
const git = (dossier, ...args) => {
  try { return execFileSync('git', ['-C', dossier, ...args], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'], maxBuffer: 5e7 }); } catch { return null; }
};
const estCle = (chemin) => CLES.test(chemin) && !CLES_MODELE.test(chemin);

// Vrai chemin, même si le fichier ou son dossier n'existe pas encore.
function reel(chemin) {
  let d = resolve(chemin), reste = '';
  while (!existsSync(d) && dirname(d) !== d) { reste = join(basename(d), reste); d = dirname(d); }
  return join(realpathSync(d), reste);
}
const absolu = (chemin, cwd) => reel(resolve(cwd, chemin.replace(/^(~|\$HOME|\$\{HOME\})(?=\/|$)/, homedir())));

function dansLeDepot(chemin) {
  let d = dirname(chemin);
  while (!existsSync(d)) d = dirname(d);
  const racine = git(d, 'rev-parse', '--show-toplevel')?.trim();
  return racine ? relative(reel(racine), chemin) : null;
}

// Le bot qui a ouvert la session : première ligne « Bot : <nom> · Projet : <projet> » de sa consigne.
function lireBot(journal) {
  if (!journal || !existsSync(journal)) return null;
  const debut = Buffer.alloc(3e6), f = openSync(journal, 'r');
  const lu = readSync(f, debut, 0, debut.length, 0);
  closeSync(f);
  for (const ligne of debut.toString('utf8', 0, lu).split('\n')) {
    if (!ligne.includes('"user"')) continue;
    let l;
    try { l = JSON.parse(ligne); } catch { continue; }
    if (l.type !== 'user') continue;
    const c = l.message?.content;
    const texte = typeof c === 'string' ? c : Array.isArray(c) ? c.filter((b) => b?.type === 'text').map((b) => b.text).join('\n') : '';
    const m = texte.match(/Bot\s*:\s*`?([\p{L} -]+?)`?\s*·\s*Projet\s*:/iu);
    if (m) return m[1].toLowerCase().normalize('NFD').replace(/\p{M}/gu, '').replace(/ +/g, '-');
  }
  return null;
}

// Découpe une ligne de commande en commandes simples. Le texte entre guillemets reste un seul mot.
function commandes(ligne) {
  const sorties = [];
  const texte = ligne.replace(/\\\n/g, ' ').replace(/\d?>&\d/g, ' ').replace(/&>/g, '>')
    .replace(/<<-?\s*(['"]?)(\w+)\1([^\n]*)\n[\s\S]*?\n[ \t]*\2(?=[ \t]*(\n|$|\)))/g, '$3');
  let mots = [], mot = '', enCours = false, guillemet = '';
  const finMot = () => { if (enCours) mots.push(mot); mot = ''; enCours = false; };
  const fin = () => { finMot(); if (mots.length) sorties.push(mots); mots = []; };
  for (let i = 0; i < texte.length; i++) {
    const c = texte[i];
    if (guillemet) {
      if (c === guillemet) guillemet = '';
      else if (c === '\\' && guillemet === '"' && '"\\$`'.includes(texte[i + 1] ?? ' ')) mot += texte[++i];
      else mot += c;
    } else if (c === "'" || c === '"') { guillemet = c; enCours = true; }
    else if (c === '\\' && i + 1 < texte.length) { mot += texte[++i]; enCours = true; }
    else if (c === '#' && !enCours) { while (i + 1 < texte.length && texte[i + 1] !== '\n') i++; }
    else if (';|&\n()`'.includes(c)) fin();
    else if (c === '{' || c === '}') { if (enCours) mot += c; }
    else if (/\s/.test(c)) finMot();
    else { mot += c; enCours = true; }
  }
  fin();
  for (const m of texte.matchAll(/"[^"]*"/g)) for (const s of m[0].matchAll(/\$\(([^()]*)\)|`([^`]*)`/g)) sorties.push(...commandes(s[1] ?? s[2]));
  return sorties;
}

const PREFIXES = ['sudo', 'command', 'env', 'time', 'nohup', 'exec', 'then', 'do', 'else', 'if', 'while', '!', 'xargs'];
function epure(mots) {
  let m = mots;
  for (;;) {
    if (m.length && /^[A-Za-z_]\w*=/.test(m[0])) m = m.slice(1);
    else if (PREFIXES.includes(m[0])) { m = m.slice(1); while (m[0]?.startsWith('-')) m = m.slice(1); }
    else return m;
  }
}

function verifierPush(args, dossier) {
  const branche = git(dossier, 'branch', '--show-current')?.trim() ?? '';
  const positions = [];
  for (let i = 0; i < args.length; i++) {
    if (['--all', '--mirror', '--branches'].includes(args[i])) refuse('pousser toutes les branches enverrait aussi main');
    if (['-o', '--push-option', '--repo', '--receive-pack'].includes(args[i])) i++;
    else if (!args[i].startsWith('-')) positions.push(args[i]);
  }
  const cibles = positions.slice(1);
  if (!cibles.length) cibles.push(branche, git(dossier, 'rev-parse', '--abbrev-ref', '@{push}')?.trim().replace(/^[^/]+\//, '') ?? '');
  for (const c of cibles) {
    let cible = c.replace(/^\+/, '').split(':').pop().replace(/^refs\/heads\//, '');
    if (cible === 'HEAD' || cible === '@') cible = branche;
    if (cible === 'main' || cible === 'master') refuse("pousser sur main met en ligne : c'est l'utilisateur qui fusionne, dans GitHub");
  }
}

// Ne regarde que ce qui part dans le commit : déjà ajouté, plus ce que la même ligne de commande ajoute.
function verifierCommit(dossier, args, ajoutes, bot) {
  const racine = git(dossier, 'rev-parse', '--show-toplevel')?.trim();
  if (!racine) return;
  const liste = (d, ...a) => (git(d, ...a) ?? '').split('\0').filter(Boolean);
  const base = git(racine, 'rev-parse', '--verify', 'HEAD') ? 'HEAD' : '4b825dc642cb6eb9a060e54bf8d69288fbee4904';
  const chemins = [];
  let tout = false;
  for (let i = 0; i < args.length; i++) {
    if (args[i] === '--all' || /^-[a-zA-Z]*a/.test(args[i])) tout = true;
    if (/^-[a-zA-Z]*[mFCct]$/.test(args[i]) || ['--message', '--file', '--author', '--date', '--fixup', '--squash', '--trailer'].includes(args[i])) i++;
    else if (!args[i].startsWith('-')) chemins.push(args[i]);
  }
  const partent = new Set(liste(racine, 'diff', '--cached', '--name-only', '--no-renames', '-z', base));
  if (tout) for (const f of liste(racine, 'diff', '--name-only', '--no-renames', '-z', 'HEAD')) partent.add(f);
  for (const [d, quoi, force] of [...ajoutes, ...(chemins.length ? [[dossier, chemins]] : [])]) {
    for (const f of liste(d, 'ls-files', '-z', '--full-name', '-m', '-o', ...(force ? [] : ['--exclude-standard']), '--', ...quoi)) partent.add(f);
  }
  const fusion = git(racine, 'rev-parse', '--verify', 'MERGE_HEAD');
  const fichiers = [...partent].filter((f) => !(fusion && git(racine, 'diff', '--quiet', 'MERGE_HEAD', '--', f) !== null));
  for (const f of fichiers) {
    const p = join(racine, f), infos = statSync(p, { throwIfNoEntry: false });
    if (estCle(f) && infos) refuse(`${f} est un fichier de clés : il ne va jamais dans Git. Retire-le (git rm --cached) et ajoute-le à .gitignore`);
    verifierZone(f, bot, 'ne part pas dans ce commit. Commite seulement tes fichiers (git reset, puis git add <tes fichiers>), sans effacer le travail d’un autre bot', true);
    const suivi = git(racine, 'ls-files', '--error-unmatch', '--', f) !== null;
    const lignes = suivi ? ((git(racine, 'diff', base, '--', f) ?? '') + (git(racine, 'diff', '--cached', base, '--', f) ?? '')).split('\n').filter((l) => l.startsWith('+')).join('\n')
      : infos?.isFile() && infos.size < 2e6 ? readFileSync(p, 'utf8') : '';
    if (SECRETS.test(lignes)) refuse(`une clé semble présente dans ${f}. Retire-la, sans la recopier dans ta réponse`);
  }
}

function verifierZone(f, bot, suite, commit = false) {
  if (VERROUS.test(f) && bot && bot !== 'foreman') refuse(`${f} contient les garde-fous. Seul le Foreman les change, sur demande de l'utilisateur : ce fichier ${suite}`);
  if (bot === 'dev' && PLAN.test(f)) refuse(`le Dev ne touche ni au besoin, ni au plan, ni aux rapports : ${f} ${suite}`);
  if (!TESTS.test(f) || ECRIVENT_LES_TESTS.includes(bot)) return;
  if (bot) refuse(`seuls le Vérificateur, Contrôle sécurité et le Foreman écrivent les tests : ${f} ${suite}`);
  if (!commit) throw new Demande(`Cette session veut changer un test (${f}), sans dire quel bot l'a ouverte`);
}

function verifierCommande(ligne, cwd, racine, bot) {
  let ici = cwd;
  const ajoutes = [];
  let avant = null; // commande qui a pu changer un fichier plus tôt sur la même ligne
  for (const brut of commandes(ligne)) {
    const m = epure(brut);
    if (!m.length) continue;
    const nom = basename(m[0]), args = m.slice(1);
    if (nom === 'cd' && args[0]) { ici = absolu(args[0], ici); continue; }
    if (['bash', 'sh', 'zsh'].includes(nom)) { const i = args.findIndex((a) => /^-\w*c$/.test(a)); if (i >= 0 && args[i + 1]) verifierCommande(args[i + 1], ici, racine, bot); }
    if (nom === 'eval') verifierCommande(args.join(' '), ici, racine, bot);
    if (nom === 'git') {
      let dossier = ici, i = 0;
      while (args[i]?.startsWith('-')) { if (args[i] === '-C') dossier = absolu(args[i + 1] ?? '.', ici); i += ['-C', '-c', '--git-dir', '--work-tree'].includes(args[i]) ? 2 : 1; }
      if (args[i] === 'push') verifierPush(args.slice(i + 1), dossier);
      if (args[i] === 'commit' && avant) refuse(`lance git commit dans une commande à part : « ${avant} », sur la même ligne, peut changer des fichiers après ce contrôle`);
      if (!SANS_EFFET_GIT.includes(args[i])) avant = `git ${args[i] ?? ''}`;
      if (args[i] === 'commit') verifierCommit(dossier, args.slice(i + 1), ajoutes, bot);
      if (args[i] === 'add') {
        const quoi = args.slice(i + 1).filter((a) => !a.startsWith('-'));
        ajoutes.push([dossier, quoi.length ? quoi : [':/'], args.some((a) => a === '--force' || /^-[a-zA-Z]*f/.test(a))]);
      }
    }
    if ((!SANS_EFFET.includes(nom) && nom !== 'git') || args.some((a) => /^\d?>/.test(a) && !/^\d?>>?(\/dev\/null)?$/.test(a)) || args.some((a, k) => /^\d?>>?$/.test(a) && args[k + 1] !== '/dev/null')) avant = nom;
    if (nom === 'gh') {
      const t = args.join(' ');
      if (/\bpr merge\b/.test(t) || (/^api\b/.test(t) && (/\/merges?\b/.test(t) || /mergePullRequest|enablePullRequestAutoMerge/.test(t) || (/refs\/heads\/(main|master)\b/.test(t) && /(^| )(-X|--method|-f|-F|--field|--raw-field)/.test(t))))) refuse("fusionner met en ligne : c'est l'utilisateur qui clique sur Merge, dans GitHub");
    }
    const lus = args.filter((a) => !a.startsWith('-')).map((a) => a.replace(/^\d*</, ''));
    if (CHERCHEURS.includes(nom) && !args.some((a) => /^-[ef]$/.test(a))) lus.shift(); // le premier mot est ce qu'on cherche
    if (LECTEURS.includes(nom) && lus.some(estCle)) refuse('afficher un fichier de clés est interdit. Pour savoir quelles variables existent, lis .env.example');
    if (['rm', 'rmdir', 'unlink', 'trash'].includes(nom)) {
      for (const a of args.filter((x) => !x.startsWith('-'))) {
        const p = absolu(a, ici), r = relative(racine, p);
        const temporaire = [tmpdir(), '/tmp', '/private/tmp'].filter(existsSync).some((t) => { const x = relative(realpathSync(t), p); return x && !x.startsWith('..'); });
        if (temporaire && r.startsWith('..')) continue;
        if (!r || r.startsWith('..') || isAbsolute(r)) refuse(`${a} est hors du projet, ou est le projet lui-même : rien ne s'y supprime`);
        if (r === '.git' || r.startsWith('.git/')) refuse("supprimer .git effacerait l'historique du projet");
        verifierZone(r, bot, 'ne se supprime pas');
      }
    }
  }
}

function verifier(e) {
  const t = e.tool_input ?? {}, cwd = e.cwd ?? process.cwd();
  const racine = reel(process.env.CLAUDE_PROJECT_DIR || cwd);
  if (typeof t.command === 'string') return verifierCommande(t.command, reel(cwd), racine, lireBot(e.transcript_path));
  const chemin = t.file_path ?? t.notebook_path ?? t.path;
  if (e.tool_name === 'Read' || e.tool_name === 'Grep') {
    if ((chemin && estCle(chemin)) || (t.glob && estCle(t.glob))) refuse('lire un fichier de clés est interdit. Pour savoir quelles variables existent, lis .env.example');
    return;
  }
  const ecrit = [t.content, t.new_string, t.new_source].filter((x) => typeof x === 'string').join('\n');
  if (SECRETS.test(ecrit)) refuse('ce texte semble contenir une clé. Mets-la dans .env, à la main par l’utilisateur, et lis-la par son nom');
  if (!chemin) return;
  const f = dansLeDepot(absolu(chemin, cwd));
  if (f) verifierZone(f, lireBot(e.transcript_path), 'ne se modifie pas. Le test semble faux ? Dis-le au Foreman');
}

function essai() {
  const d = realpathSync(mkdtempSync(join(tmpdir(), 'garde-fous-'))), projet = join(d, 'projet');
  let rates = 0;
  try {
    mkdirSync(projet); mkdirSync(join(projet, 'tests'));
    const g = (...a) => execFileSync('git', ['-C', projet, '-c', 'user.name=essai', '-c', 'user.email=essai@example.com', ...a], { stdio: 'ignore' });
    execFileSync('git', ['init', '-q', '-b', 'main', projet], { stdio: 'ignore' });
    writeFileSync(join(projet, 'tests/a.test.js'), '1\n'); g('add', '-A'); g('commit', '-qm', 'depart'); g('checkout', '-qb', 'phase-1');
    const lance = (bot, outil, entree) => {
      const journal = join(d, `${bot}.jsonl`);
      writeFileSync(journal, JSON.stringify({ type: 'user', message: { content: `Bot : ${bot} · Projet : sev_essai` } }) + '\n');
      return spawnSync(process.execPath, [fileURLToPath(import.meta.url)], { encoding: 'utf8', env: { ...process.env, CLAUDE_PROJECT_DIR: projet }, input: JSON.stringify({ tool_name: outil, tool_input: entree, cwd: projet, transcript_path: journal }) }).status;
    };
    const cas = (texte, attendu, statut) => { const ok = statut === attendu; if (!ok) rates++; console.log(`${ok ? 'OK   ' : 'RATÉ '} ${texte}`); };
    const test = { file_path: join(projet, 'tests/a.test.js'), old_string: '1', new_string: '2' };
    cas('le Dev modifie un test : refusé', 2, lance('dev', 'Edit', test));
    cas('le Vérificateur modifie un test : permis', 0, lance('verificateur', 'Edit', test));
    cas('le Dev modifie le code : permis', 0, lance('dev', 'Write', { file_path: join(projet, 'src/app.js'), content: 'ok' }));
    writeFileSync(join(projet, 'tests/a.test.js'), '2\n');
    cas('le Dev commite un test modifié autrement : refusé', 2, lance('dev', 'Bash', { command: 'git add -A && git commit -m "ok"' }));
    cas('pousser sur main : refusé', 2, lance('sponsor', 'Bash', { command: 'git push origin HEAD:main' }));
    cas('pousser sa branche : permis', 0, lance('sponsor', 'Bash', { command: 'git push -u origin phase-1' }));
    cas('fusionner une PR : refusé', 2, lance('sponsor', 'Bash', { command: 'gh pr merge 3 --squash' }));
    cas('afficher le fichier de clés : refusé', 2, lance('dev', 'Bash', { command: 'cat .env' }));
    cas('écrire une clé dans le code : refusé', 2, lance('dev', 'Write', { file_path: join(projet, 'src/a.js'), content: `const c = "gh${'p_'}${'a'.repeat(36)}"` }));
    cas('supprimer hors du projet : refusé', 2, lance('dev', 'Bash', { command: 'rm -rf /usr/local' }));
    cas('supprimer dans le projet : permis', 0, lance('dev', 'Bash', { command: 'rm -rf node_modules' }));
    cas('un bot modifie ses garde-fous : refusé', 2, lance('dev', 'Edit', { file_path: join(projet, '.claude/settings.json'), old_string: 'a', new_string: 'b' }));
  } finally { rmSync(d, { recursive: true, force: true }); }
  console.log(rates ? `${rates} essai(s) raté(s) : préviens Claude avant de lancer un bot.` : 'Les garde-fous marchent : 12 essais sur 12.');
  process.exit(rates ? 1 : 0);
}

if (process.argv.includes('--essai')) essai();
else {
  try {
    verifier(JSON.parse(readFileSync(0, 'utf8')));
  } catch (err) {
    if (err instanceof Demande) {
      console.log(JSON.stringify({ hookSpecificOutput: { hookEventName: 'PreToolUse', permissionDecision: 'ask', permissionDecisionReason: `GARDE-FOU : ${err.message}. Accepter seulement si c'est toi qui le demandes.` } }));
      process.exit(0);
    }
    if (!(err instanceof Refus)) console.error(`GARDE-FOU en panne, action bloquée par prudence : ${err.message}. Préviens le Foreman.`);
    else console.error(`GARDE-FOU : ${err.message}. Ne contourne pas ce refus : adapte-toi, ou arrête et dis-le au Foreman.`);
    process.exit(2);
  }
}
