// Shared helpers for the maintenance scripts: read the PROJECTS table out of index.html,
// and list the owner's repositories from the GitHub API.
//
// index.html is deliberately a single hand-edited file with no build step, so these scripts
// treat it as text: the table is READ by evaluating the literal (robust against whitespace
// and field order) but WRITTEN by a line-anchored replacement (preserves the hand alignment).

import { readFile, writeFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

export const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
export const INDEX = path.join(ROOT, 'index.html');
// Machine-readable copy of the PROJECTS table, served at /playground/projects.json for the
// Android and iOS apps. Generated: never edit it by hand, edit PROJECTS in index.html.
export const PROJECTS_JSON = path.join(ROOT, 'projects.json');

export const GH_USER = 'IamYVJ';
export const PAGES_HOST = 'iamyvj.github.io';

export const codeUrl = (repo) => `https://github.com/${GH_USER}/${repo}`;
export const liveUrl = (repo) => `https://${PAGES_HOST}/${repo}/`;

// The end anchor is the four-space `};` that closes the literal. Matching that exact
// indentation avoids brace-counting through apostrophes and em dashes in descriptions.
const BLOCK_RE = /const PROJECTS = \{[\s\S]*?\n {4}\};/;

export async function readIndex() {
  return readFile(INDEX, 'utf8');
}

/**
 * Parse the PROJECTS literal into a flat array of entries, each tagged with its bucket.
 * Evaluated rather than regex-scraped so every optional field (noLive, status, pendingLive)
 * comes through without this parser needing to know they exist.
 */
export function parseProjects(html) {
  const block = html.match(BLOCK_RE);
  if (!block) {
    throw new Error('Could not find the `const PROJECTS = { … };` block in index.html. ' +
      'If the literal was reformatted, update BLOCK_RE in scripts/projects.mjs.');
  }
  // eslint-disable-next-line no-new-func
  const table = new Function(`${block[0]}\nreturn PROJECTS;`)();

  const flat = [];
  for (const [bucket, entries] of Object.entries(table)) {
    for (const entry of entries) flat.push({ ...entry, bucket });
  }
  return flat;
}

/**
 * Replace the `date:` of one entry, matching on the line that carries its `repo:`.
 * Returns the new HTML, or the original string untouched if the date already matches.
 */
export function setDate(html, repo, date) {
  // Repo slugs are [A-Za-z0-9._-] only, so they need no regex escaping — but assert it
  // rather than assume, since a stray character would silently corrupt the file.
  if (!/^[\w.-]+$/.test(repo)) throw new Error(`Unexpected characters in repo slug: ${repo}`);

  const line = new RegExp(`^(.*repo: '${repo}',\\s*date: ')(\\d{4}-\\d{2}-\\d{2})(')`, 'm');
  const found = html.match(line);
  if (!found) throw new Error(`No PROJECTS line found for repo '${repo}'`);
  if (found[2] === date) return html;
  return html.replace(line, `$1${date}$3`);
}

// GitHub's language names -> the short tags the cards already use (JS, TS, ...).
const LANG_TAG = { JavaScript: 'JS', TypeScript: 'TS' };

const quote = (s) => `'${String(s).replace(/\\/g, '\\\\').replace(/'/g, "\\'")}'`;

/** "my-cool_app" -> "My Cool App". Repos that already have capitals keep them (SecureKit). */
function displayName(repo) {
  if (/[A-Z]/.test(repo)) return repo;
  return repo.split(/[-_.]+/).filter(Boolean).map(w => w[0].toUpperCase() + w.slice(1)).join(' ');
}

/** One PROJECTS line for a repo that has no entry yet: links only, description left for a human. */
export function formatEntry(repo) {
  const tags = repo.language ? [LANG_TAG[repo.language] || repo.language] : [];
  const parts = [
    `name: ${quote(displayName(repo.name))}`,
    `repo: ${quote(repo.name)}`,
    `date: ${quote(repo.pushed)}`,
    `description: ${quote(repo.description || '')}`,
    `tags: [${tags.map(quote).join(', ')}]`
  ];
  if (!repo.hasPages) parts.push('noLive: true');
  return `        { ${parts.join(', ')} }`;
}

// A best guess from the GitHub description, which on this account says "... Game" for games.
// A human can move a card to the other bucket when they write its description.
const bucketFor = (repo) => (/\bgames?\b/i.test(repo.description) ? 'games' : 'tools');

// Each bucket ends where the next one starts. `both` is never auto-filled.
const NEXT_BUCKET = { tools: 'games', games: 'both' };

/**
 * Append entries to the end of their bucket (`games` if the GitHub description says game,
 * otherwise `tools`). Returns the new HTML. Tolerates CRLF checkouts and keeps the file's
 * own line endings.
 */
export function addEntries(html, repos) {
  for (const bucket of Object.keys(NEXT_BUCKET)) {
    const mine = repos.filter(r => bucketFor(r) === bucket);
    if (!mine.length) continue;

    // `}` (optional comma) EOL, then the closing `],` of this bucket and the next bucket's opener.
    const end = new RegExp(`\\}(,?)(\\r?\\n)( {6}\\],\\r?\\n {6}${NEXT_BUCKET[bucket]}: \\[)`);
    const m = html.match(end);
    if (!m) {
      throw new Error(`Could not find the end of the \`${bucket}\` bucket in index.html. ` +
        'If the literal was reformatted, update the pattern in addEntries (scripts/projects.mjs).');
    }
    const eol = m[2];
    const lines = mine.map(formatEntry).join(`,${eol}`);
    html = html.replace(end, `},${eol}${lines}${eol}$3`);
  }
  return html;
}

/** Every non-fork repo the user owns, as { name, pushed, isFork, archived, hasPages, language, description }. */
export async function fetchRepos() {
  const headers = {
    'Accept': 'application/vnd.github+json',
    'User-Agent': `${GH_USER}-playground-maintenance`
  };
  // Actions injects GITHUB_TOKEN; without it the script still works at the 60/hr anon limit.
  if (process.env.GITHUB_TOKEN) headers.Authorization = `Bearer ${process.env.GITHUB_TOKEN}`;

  const out = [];
  for (let page = 1; ; page++) {
    const res = await fetch(
      `https://api.github.com/users/${GH_USER}/repos?per_page=100&sort=pushed&page=${page}`,
      { headers }
    );
    if (!res.ok) throw new Error(`GitHub API ${res.status} ${res.statusText}`);
    const batch = await res.json();
    if (!batch.length) break;
    out.push(...batch.map(r => ({
      name: r.name,
      pushed: r.pushed_at.slice(0, 10),
      isFork: r.fork,
      archived: r.archived,
      hasPages: r.has_pages,
      language: r.language || '',
      description: r.description || ''
    })));
    if (batch.length < 100) break;
  }
  return out;
}

/**
 * The PROJECTS table as the JSON the mobile apps read. Every field is always present (null or
 * false when unset) so a strict decoder (Swift Codable, Kotlin) needs no optional handling.
 * Entries keep the table's order; apps sort by `date` themselves, which keeps this file's diff
 * down to the lines that really changed.
 *
 *   bucket       'tools' | 'games' | 'both' (both = listed under Tools AND Games)
 *   status       'New' | 'WIP' | 'Beta' | null
 *   live         Pages URL, or null when the repo has no live site (noLive)
 *   pendingLive  true while the Pages site is still deploying (the link may 404)
 *   minAge       optional age rating from the table (e.g. 17 for mature themes), else null
 */
export function buildProjectsJson(entries) {
  const projects = entries.map((e) => ({
    name: e.name,
    repo: e.repo,
    bucket: e.bucket,
    description: e.description || '',
    tags: Array.isArray(e.tags) ? e.tags : [],
    status: e.status || null,
    date: e.date,
    live: e.noLive ? null : liveUrl(e.repo),
    code: codeUrl(e.repo),
    noLive: Boolean(e.noLive),
    pendingLive: Boolean(e.pendingLive),
    minAge: Number.isInteger(e.minAge) ? e.minAge : null
  }));
  // `updated` is the newest project date rather than the run time, so an unchanged table
  // produces a byte-identical file and the workflow has nothing to commit.
  const updated = projects.reduce((max, p) => (p.date > max ? p.date : max), '');
  return JSON.stringify({ version: 1, updated, count: projects.length, projects }, null, 2) + '\n';
}

/** Write projects.json if its content changed. Returns true when the file was (re)written. */
export async function writeProjectsJson(entries) {
  const next = buildProjectsJson(entries);
  const prev = await readFile(PROJECTS_JSON, 'utf8').catch(() => null);
  if (prev === next) return false;
  await writeFile(PROJECTS_JSON, next);
  return true;
}
