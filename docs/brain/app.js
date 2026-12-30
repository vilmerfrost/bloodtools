'use strict';
const isStatic = document.documentElement.dataset.mode === 'static';
const $ = (id) => document.getElementById(id);
const TIERS = [['SYMBOLS_FOUND', 't-found', 'Code found'], ['IMPLEMENTED', 't-built', 'Implemented'], ['TESTED', 't-tested', 'Tested'], ['VERIFIED', 't-verified', 'Verified']];
const STATUS_CLASS = { ALREADY_BUILT: 't-built', SYMBOLS_FOUND: 't-found', CODE_FOUND: 't-found', IN_FLIGHT: 't-found', PARTIAL: 't-found' };
const AGAINST = ['REVERTED', 'REMOVED', 'PARTIAL_REMOVED', 'SUPERSEDED', 'FLAG_OFF', 'EXCLUDED', 'CONTRADICTED'];
const ACTIONS = isStatic ? ['investigate', 'impact', 'trace'] : ['investigate', 'impact', 'trace', 'verify'];
let meta = { repos: [], readonly: true };
let view = { q: '', repo: '', action: '', target: '' };
let searchRun = 0, briefRun = 0;

function h(tag, attrs, ...kids) {
  const el = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs || {})) {
    if (k.startsWith('on')) el.addEventListener(k.slice(2), v);
    else if (v === true) el.setAttribute(k, '');
    else if (v !== false && v !== undefined && v !== null) el.setAttribute(k, v);
  }
  el.append(...kids.flat(Infinity).filter((k) => k !== null && k !== undefined && k !== false && k !== ''));
  return el;
}
function s(tag, attrs, ...kids) {
  const el = document.createElementNS('http://www.w3.org/2000/svg', tag);
  for (const [k, v] of Object.entries(attrs || {})) el.setAttribute(k, v);
  el.append(...kids);
  return el;
}
function toast(text) {
  $('toast').textContent = text;
  clearTimeout(toast.timer);
  toast.timer = setTimeout(() => { $('toast').textContent = ''; }, 3200);
}

// Live data: the local server.
async function ask(path, args, post) {
  const url = path + (args ? '?' + new URLSearchParams(args) : '');
  const r = await fetch(url, post ? { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(post) } : {});
  if (!r.ok) {
    let why = 'The server answered ' + r.status + '.';
    try { why = (await r.json()).error || why; } catch (e) { /* not JSON */ }
    throw new Error(why);
  }
  return (r.headers.get('content-type') || '').includes('json') ? r.json() : r.text();
}
const live = {
  meta: () => ask('/api/meta'),
  search: async (q, repo) => {
    const r = await ask('/api/search', { q, repo });
    return { status: r.status, summary: r.summary, hits: [...r.already_built, ...r.in_flight, ...r.decisions, ...r.related] };
  },
  brief: (action, target, repo) => ask('/api/brief', { action, target, repo }),
  timeline: (repo, path) => ask('/api/timeline', { repo, path }),
  diff: (repo, sha, path) => ask('/api/diff', { repo, sha, path }),
};

// Static data: files that `bbrain export-site` wrote. Same shapes as the server.
const packs = new Map();
async function readJson(path) {
  const r = await fetch(path);
  if (!r.ok) throw new Error('This copy lacks ' + path + '.');
  return r.json();
}
function pack(repo) {
  if (!packs.has(repo)) {
    const entry = meta.packs.find((p) => p.repo === repo);
    const load = readJson('data/' + entry.file).then((d) => {
      d.syms = d.syms.map(([name, kind, path, line, test, sig], id) => ({ id, name, kind, path: d.paths[path], line, test: test === 1, sig, repo, low: name.toLowerCase(), words: splitWords(name) }));
      d.up = d.syms.map(() => []); d.down = d.syms.map(() => []);
      for (const [from, to, line, call] of d.edges) { d.down[from].push({ to, line, call }); d.up[to].push({ to: from, line, call }); }
      return d;
    });
    load.catch(() => packs.delete(repo));
    packs.set(repo, load);
  }
  return packs.get(repo);
}
const splitWords = (t) => t.replace(/([a-z0-9])([A-Z])/g, '$1 $2').toLowerCase().split(/[^a-z0-9]+/).filter((w) => w.length > 1);
async function rank(q, repo) {
  const names = repo ? [repo] : meta.repos;
  const data = await Promise.all(names.map(pack));
  const want = [...new Set(splitWords(q))], low = q.trim().toLowerCase(), out = [];
  for (const d of data) {
    for (const y of d.syms) {
      if (y.kind === 'file') continue;
      let n = 0;
      for (const w of want) if (y.words.some((v) => v === w)) n += 3; else if (w.length > 2 && y.low.includes(w)) n += 1;
      if (!n) continue;
      const tail = y.low.split('.').pop();
      const score = (y.low === low || tail === low ? 1000 : 0) + n * 100 / want.length - y.words.length - (y.test ? 40 : 0);
      out.push({ kind: 'symbol', score, sym: y, repo: d.repo, title: y.name, path: y.path, line: y.line, snippet: y.sig, live_status: y.test ? 'test' : y.kind });
    }
    for (const [title, path, line, text] of d.docs) {
      const t = splitWords(title + ' ' + text), n = want.filter((w) => t.includes(w)).length;
      if (n && n * 2 >= want.length) out.push({ kind: 'spec', score: n * 200 / want.length, repo: d.repo, title, path: d.paths[path], line, snippet: text, live_status: 'document' });
    }
    for (const [sha, date, title] of d.commits) {
      const t = splitWords(title), n = want.filter((w) => t.includes(w)).length;
      if (n && n * 2 >= want.length) out.push({ kind: 'commit', score: n * 180 / want.length, repo: d.repo, title, commit_sha: sha, date, live_status: 'commit', path: '', line: 0, snippet: '' });
    }
  }
  return out.sort((a, b) => b.score - a.score || a.title.length - b.title.length);
}
function reach(d, start, side, depthMax) {
  const seen = new Set(start), out = [];
  let level = start;
  for (let depth = 1; depth <= depthMax && level.length; depth++) {
    const next = [];
    for (const from of level) for (const e of d[side][from]) {
      if (seen.has(e.to) || out.length >= 200) continue;
      seen.add(e.to); next.push(e.to);
      out.push({ sym: d.syms[e.to], depth, via: d.syms[from].name, line: side === 'up' ? e.line : d.syms[e.to].line });
    }
    level = next;
  }
  return out;
}
const packed = {
  meta: async () => readJson('data/site.json'),
  search: async (q, repo) => {
    const hits = (await rank(q, repo)).slice(0, 24);
    const code = hits.some((x) => x.kind === 'symbol');
    return { status: code ? 'SYMBOLS_FOUND' : hits.length ? 'PARTIAL' : 'GAP', summary: code ? 'Code matches these words. Read it before you rely on it.' : hits.length ? 'Only texts match.' : 'Nothing matches.', hits };
  },
  brief: async (action, target, repo) => {
    const ranked = await rank(target, repo);
    const exact = ranked.filter((x) => x.sym && x.score >= 1000 && !x.sym.test);
    const loose = ranked.filter((x) => x.sym && !x.sym.test && x.score > (ranked[0].score * 0.6)).slice(0, 5);
    const picks = exact.length ? exact.slice(0, 1) : action === 'investigate' ? loose : [];
    const b = { action, target, tier: 'GAP', tier_reason: 'no matching code in this copy', next: 'Try other words.', symbols: [], callers: [], callees: [], tests: [], failures: [], handlers: [], similar: [], docs: [], contradictions: [], history: [], notes: [], missing: [], files: [], nodes: [], links: [], callers_total: 0, callees_total: 0, tests_total: 0, failures_total: 0 };
    if (picks.length) {
      const d = await pack(picks[0].repo), ids = picks.filter((p) => p.repo === d.repo).map((p) => p.sym.id);
      const place = (r) => ({ name: r.sym.name, repo: d.repo, path: r.sym.path, line: r.line, depth: r.depth, via: r.via, note: '' });
      const up = reach(d, ids, 'up', 4), down = reach(d, ids, 'down', action === 'trace' ? 4 : 1);
      b.tier = 'SYMBOLS_FOUND';
      b.tier_reason = 'code matches; this public copy holds no cards or test results that could prove more';
      b.next = 'Read the symbols and compare them with what you need.';
      b.symbols = ids.map((i) => ({ ...d.syms[i], note: d.syms[i].sig }));
      const callers = up.filter((r) => !r.sym.test), tests = up.filter((r) => r.sym.test);
      b.callers = callers.slice(0, 12).map(place); b.callers_total = callers.length;
      b.callees = down.slice(0, 12).map(place); b.callees_total = down.length;
      b.tests = tests.slice(0, 12).map(place); b.tests_total = tests.length;
      const scope = new Set([...ids, ...down.map((r) => r.sym.id)]);
      const fails = d.fails.filter((f) => scope.has(f[0]));
      b.failures = fails.slice(0, 12).map(([i, kind, line, text]) => ({ kind, name: d.syms[i].name, path: d.syms[i].path, line, text }));
      b.failures_total = fails.length;
      b.files = [...new Set([...ids.map((i) => d.syms[i].path), ...up.filter((r) => r.depth === 1).map((r) => r.sym.path)])];
      if (!tests.length) b.missing.push('no test reaches it by static calls');
      const all = [...ids.map((i) => ({ sym: d.syms[i], depth: 0, role: 'subject' })), ...up.map((r) => ({ ...r, role: r.sym.test ? 'test' : 'caller' })), ...down.map((r) => ({ ...r, role: 'callee' }))].slice(0, 80);
      const kept = new Set(all.map((n) => n.sym.id));
      b.nodes = [...new Map(all.map((n) => [n.sym.id, { id: n.sym.id, name: n.sym.name, path: n.sym.path, line: n.sym.line, role: n.role, depth: n.depth }])).values()];
      for (const i of kept) for (const e of d.down[i]) if (kept.has(e.to)) b.links.push({ source: i, target: e.to });
    } else if (action !== 'investigate') b.missing.push('no function or type has exactly this name');
    b.docs = ranked.filter((x) => x.kind === 'spec').slice(0, 5).map((x) => ({ name: x.title, repo: x.repo, path: x.path, line: x.line, note: x.snippet }));
    return { brief: b, text: briefText(b) };
  },
  timeline: async (repo, path) => {
    const d = await pack(repo), i = d.paths.indexOf(path);
    return d.commits.filter((c) => c[3].includes(i)).slice(0, 40).map(([sha, date, title]) => ({ sha, date, title }));
  },
  diff: async () => null,
};
function briefText(b) {
  const out = [b.action.toUpperCase() + ' ' + b.target, b.tier + ': ' + b.tier_reason];
  const list = (name, rows) => { if (rows.length) out.push(name + ':', ...rows.slice(0, 8).map((p) => '  ' + p.name + ' ' + p.path + ':' + p.line + (p.text ? ' ' + p.kind + ' ' + p.text : ''))); };
  list('symbols', b.symbols); list('callers', b.callers); list('callees', b.callees); list('tests', b.tests); list('failures', b.failures); list('documents', b.docs);
  if (b.missing.length) out.push('missing:', ...b.missing.map((m) => '  ' + m));
  out.push('next: ' + b.next);
  return out.join('\n') + '\n';
}
const source = isStatic ? packed : live;

// Address: every view has a link.
function writeHash(push) {
  const p = new URLSearchParams();
  for (const k of ['q', 'repo', 'action', 'target']) if (view[k]) p.set(k, view[k]);
  const url = '#' + p;
  if (url === (location.hash || '#')) return;
  if (push) history.pushState(null, '', url); else history.replaceState(null, '', url);
}
function readHash() {
  const p = new URLSearchParams(location.hash.slice(1));
  view = { q: p.get('q') || '', repo: p.get('repo') || '', action: p.get('action') || '', target: p.get('target') || '' };
  $('q').value = view.q;
  $('repo').value = view.repo;
  if ($('repo').value !== view.repo) { view.repo = ''; $('repo').value = ''; }
  search();
  if (view.target && ACTIONS.includes(view.action)) showBrief(); else showStart();
}
function open(action, target, repo) {
  view.action = action; view.target = target;
  if (repo !== undefined) { view.repo = repo; $('repo').value = repo; }
  writeHash(true);
  showBrief();
}

async function search() {
  const run = ++searchRun, q = view.q.trim();
  $('found').hidden = !q;
  if (!q) { $('verdict').replaceChildren(); $('hits').replaceChildren(); return; }
  try {
    const r = await source.search(q, view.repo);
    if (run !== searchRun) return;
    const cls = STATUS_CLASS[r.status] || (AGAINST.includes(r.status) ? 't-against' : '');
    $('verdict').replaceChildren(h('strong', { class: 'badge ' + cls }, r.status), h('p', {}, r.summary));
    const seen = new Set();
    $('hits').replaceChildren(...r.hits.filter((x) => { const k = [x.kind, x.repo, x.path, x.line, x.title].join('|'); return !seen.has(k) && seen.add(k); }).map(hitRow));
  } catch (e) {
    if (run === searchRun) { $('verdict').replaceChildren(h('strong', { class: 'badge t-against' }, 'Search failed'), h('p', {}, e.message)); $('hits').replaceChildren(); }
  }
}
function hitRow(x) {
  const name = x.kind === 'symbol' ? (x.ref_id || x.title) : (x.kind.startsWith('todo') && x.ref_id) ? x.ref_id : x.title;
  const where = x.kind === 'commit' ? [x.commit_sha || x.ref_id, x.date].filter(Boolean).join(' ') : x.path ? x.path + (x.line > 0 ? ':' + x.line : '') : '';
  return h('li', {}, h('button', { class: 'hit', type: 'button', onclick: (ev) => {
    for (const b of document.querySelectorAll('.hit')) b.removeAttribute('aria-current');
    ev.currentTarget.setAttribute('aria-current', 'true');
    open('investigate', name);
    if (matchMedia('(max-width: 860px)').matches) { $('work').scrollIntoView(); $('work').focus({ preventScroll: true }); }
  } }, h('b', {}, x.title), h('span', {}, [x.repo, where].filter(Boolean).join('  ')), h('span', {}, [x.live_status, x.live_evidence].filter(Boolean).join(': ').slice(0, 160))));
}

function showStart() {
  briefRun++;
  document.body.classList.remove('busy');
  $('work').replaceChildren(h('div', { class: 'start' },
    h('h2', {}, 'Find out what exists before you build it'),
    h('p', {}, 'Type a symbol, a ticket or a behavior. Pick a result to see its callers, tests, failure paths and history, and how much of it is proven.'),
    h('div', { class: 'repos' }, meta.repos.map((r) => h('button', { class: 'btn', type: 'button', onclick: () => { view.repo = r; $('repo').value = r; writeHash(true); search(); $('q').focus(); } }, r)))));
}

const prose = (t) => t.split('`').map((x, i) => i % 2 ? h('code', {}, x) : x);
const locText = (p) => (meta.repos.length > 1 && p.repo ? p.repo + '/' : '') + p.path + (p.line > 0 ? ':' + p.line : '');
function part(title, total, shown, body) {
  if (!body) return null;
  return h('section', { class: 'part' }, h('h3', {}, title, total > shown ? h('small', {}, shown + ' of ' + total) : null), body);
}
function places(rows, linked) {
  if (!rows.length) return null;
  return h('ul', { class: 'rows' }, rows.map((p) => h('li', {},
    linked ? h('button', { class: 'name', type: 'button', onclick: () => open(view.action === 'investigate' || view.action === 'verify' ? 'impact' : view.action, p.name) }, p.name) : h('span', { class: 'plain' }, p.name),
    h('span', { class: 'where' }, locText(p)),
    (p.note || p.depth > 1) && h('span', { class: 'note' }, [p.note, p.depth > 1 ? p.depth + ' calls away, through ' + p.via : ''].filter(Boolean).join('. ')))));
}

async function showBrief() {
  const run = ++briefRun, work = $('work');
  document.body.classList.add('busy');
  work.setAttribute('aria-busy', 'true');
  if (!work.querySelector('.head')) work.replaceChildren(h('p', { class: 'empty' }, 'Reading the sources'));
  let r;
  try { r = await source.brief(view.action, view.target, view.repo); } catch (e) {
    if (run === briefRun) { work.removeAttribute('aria-busy'); work.replaceChildren(tabs(), h('p', { class: 'empty' }, e.message)); }
    return;
  }
  if (run !== briefRun) return;
  work.removeAttribute('aria-busy');
  const b = r.brief;
  const at = TIERS.findIndex((t) => t[0] === b.tier);
  work.replaceChildren(...[
    h('div', { class: 'head' }, h('h2', {}, b.target), h('button', { class: 'btn main', type: 'button', onclick: () => copy(r.text) }, 'Copy compact agent brief')),
    tabs(),
    h('ol', { class: 'ladder', 'aria-label': 'Evidence: ' + b.tier }, TIERS.map(([id, cls, label], i) => h('li', { class: i <= at ? 'on ' + TIERS[at][1] : '', 'aria-current': i === at ? 'step' : null }, label))),
    h('p', { class: 'why' }, at < 0 ? 'Nothing found: ' + b.tier_reason + '.' : b.tier_reason[0].toUpperCase() + b.tier_reason.slice(1) + '.'),
    b.next ? h('p', { class: 'next' }, prose(b.next)) : null,
    b.missing.length ? part('Missing or unclear', 0, 0, h('ul', { class: 'missing' }, b.missing.map((m) => h('li', {}, prose(m))))) : null,
    part('Contradictions and refusals', 0, 0, places(b.contradictions)),
    part('Subject', 0, 0, places(b.symbols, true)),
    b.diff ? diffReport(b.diff) : null,
    part('Call graph', 0, 0, graph(b)),
    part('Callers', b.callers_total, b.callers.length, places(b.callers, true)),
    part('Calls', b.callees_total, b.callees.length, places(b.callees, true)),
    part('Failure path', b.failures_total, b.failures.length, b.failures.length ? h('ul', { class: 'rows' }, b.failures.map((f) => h('li', {}, h('span', { class: 'plain' }, f.kind + ' in ' + f.name), h('span', { class: 'where' }, f.path + ':' + f.line), h('span', { class: 'note' }, f.text)))) : null),
    part('Callers that handle a failure', 0, 0, places(b.handlers, true)),
    part('Tests that reach it', b.tests_total, b.tests.length, places(b.tests)),
    part('Similar code', 0, 0, places(b.similar, true)),
    part('Documents and cards', 0, 0, places(b.docs)),
    timeline(b),
    isStatic ? null : notes(b),
  ].filter(Boolean));
}
function tabs() {
  return h('div', { class: 'tabs', role: 'group', 'aria-label': 'View' }, ACTIONS.map((a) => h('button', { class: 'btn', type: 'button', 'aria-pressed': String(a === view.action), onclick: () => open(a, view.target) }, a[0].toUpperCase() + a.slice(1))));
}
function diffReport(d) {
  if (d.problem) return part('Your change', 0, 0, h('p', { class: 'empty' }, d.problem));
  return h('div', {},
    part('Your change since ' + d.base, d.changed_total, d.changed.length, places(d.changed) || h('p', {}, d.files_total ? d.files_total + ' files changed, no function among them.' : 'No change in the working tree.')),
    part('Changed without a test', 0, 0, places(d.untested)),
    d.outside.length ? part('Changed outside the subject', 0, 0, h('ul', { class: 'rows' }, d.outside.map((f) => h('li', {}, h('span', { class: 'plain' }, f))))) : null);
}
async function copy(text) {
  try { await navigator.clipboard.writeText(text); } catch (e) {
    const t = h('textarea', { class: 'sr', readonly: true });
    t.value = text;
    document.body.append(t);
    t.select();
    const ok = document.execCommand('copy');
    t.remove();
    if (!ok) { toast('The browser refused to copy.'); return; }
  }
  toast('Brief copied (' + new Blob([text]).size + ' bytes)');
}

function graph(b) {
  if (!b.nodes || b.nodes.length < 2) return null;
  const W = 216, H = 34, box = 184, cols = new Map();
  for (const n of b.nodes) {
    const c = n.role === 'subject' ? 0 : n.role === 'callee' ? n.depth : -n.depth;
    if (!cols.has(c)) cols.set(c, []);
    cols.get(c).push(n);
  }
  const keys = [...cols.keys()].sort((x, y) => x - y), tall = Math.max(...[...cols.values()].map((v) => v.length)), at = new Map();
  const width = keys.length * W + 16, height = tall * H + 48;
  keys.forEach((c, i) => cols.get(c).forEach((n, j) => at.set(n.id, { x: 16 + i * W, y: 34 + j * H + (tall - cols.get(c).length) * H / 2 })));
  const svg = s('svg', { width, height, viewBox: '0 0 ' + width + ' ' + height, role: 'group', 'aria-label': 'Callers on the left, the subject, and what it calls on the right' });
  keys.forEach((c, i) => { const t = s('text', { x: 16 + i * W, y: 20, class: 'col' }); t.textContent = c === 0 ? 'Subject' : (c < 0 ? 'Callers' : 'Calls') + (Math.abs(c) > 1 ? ', step ' + Math.abs(c) : ''); svg.append(t); });
  const lines = [];
  for (const l of b.links) {
    const p = at.get(l.source), q = at.get(l.target);
    // Only steps to the next column: the rest of the links would hide them.
    if (!p || !q || q.x - p.x !== W) continue;
    const x1 = p.x + box, y1 = p.y + 13, x2 = q.x, y2 = q.y + 13, bend = (x2 - x1) / 2;
    const line = s('path', { d: 'M' + x1 + ' ' + y1 + ' C' + (x1 + bend) + ' ' + y1 + ' ' + (x2 - bend) + ' ' + y2 + ' ' + x2 + ' ' + y2 });
    lines.push([l, line]);
    svg.append(line);
  }
  for (const n of b.nodes) {
    const p = at.get(n.id), text = s('text', { x: 9, y: 17 });
    text.textContent = n.name.length > 23 ? n.name.slice(0, 22) + '…' : n.name;
    const tip = s('title', {});
    tip.textContent = n.name + ' ' + n.path + ':' + n.line;
    const g = s('g', { class: n.role, transform: 'translate(' + p.x + ' ' + p.y + ')', tabindex: '0', role: 'button', 'aria-label': n.role + ' ' + n.name }, tip, s('rect', { width: box, height: 26, rx: 5 }), text);
    const go = () => open('trace', n.name), heat = (on) => { for (const [l, el] of lines) if (l.source === n.id || l.target === n.id) el.classList.toggle('hot', on); };
    g.addEventListener('click', go);
    g.addEventListener('keydown', (e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); go(); } });
    for (const e of ['pointerenter', 'focus']) g.addEventListener(e, () => heat(true));
    for (const e of ['pointerleave', 'blur']) g.addEventListener(e, () => heat(false));
    svg.append(g);
  }
  const frame = h('div', { class: 'graph' }, svg);
  const mid = at.get(b.nodes[0].id);
  requestAnimationFrame(() => { frame.scrollLeft = mid.x + box / 2 - frame.clientWidth / 2; frame.scrollTop = mid.y - frame.clientHeight / 2; });
  return frame;
}

function timeline(b) {
  if (!b.symbols.length || !b.files.length) return null;
  const repo = b.symbols[0].repo, list = h('ol', {}), pane = h('div', {});
  const pick = h('select', { 'aria-label': 'File', onchange: () => load(pick.value) }, b.files.map((f) => h('option', { value: f }, f)));
  async function load(path) {
    pane.replaceChildren();
    try {
      const rows = await source.timeline(repo, path);
      list.replaceChildren(...rows.map((c) => h('li', {}, h('button', { class: 'commit', type: 'button', 'aria-pressed': 'false', onclick: (ev) => show(ev.currentTarget, c.sha, path) }, c.title, h('span', {}, c.date + ' ' + c.sha.slice(0, 10))))));
      if (!rows.length) list.replaceChildren(h('li', { class: 'empty' }, 'No commit of this file is indexed.'));
      else pane.replaceChildren(h('p', { class: 'empty' }, isStatic ? 'This public copy holds no diffs.' : 'Pick a commit to compare before and after.'));
    } catch (e) { list.replaceChildren(h('li', { class: 'empty' }, e.message)); }
  }
  async function show(button, sha, path) {
    for (const x of list.querySelectorAll('.commit')) x.setAttribute('aria-pressed', String(x === button));
    try {
      const text = await source.diff(repo, sha, path);
      if (button.getAttribute('aria-pressed') !== 'true') return;
      pane.replaceChildren(text ? diffTable(text) : h('p', { class: 'empty' }, isStatic ? 'This public copy holds no diffs.' : 'This commit has no text change in this file.'));
    } catch (e) { pane.replaceChildren(h('p', { class: 'empty' }, e.message)); }
    // On a phone the pane lies below the list of commits.
    if (matchMedia('(max-width: 860px)').matches) pane.scrollIntoView();
  }
  pick.value = b.symbols[0].path;
  load(pick.value);
  return part('Timeline, before and after', 0, 0, h('div', { class: 'time' }, h('div', {}, pick, list), pane));
}
function diffTable(text) {
  const wide = !matchMedia('(max-width: 860px)').matches, body = h('tbody', {});
  let left = 0, right = 0, dels = [], adds = [];
  const cell = (n, t, cls) => [h('td', { class: 'n ' + cls }, n ? String(n) : ''), h('td', { class: cls }, t)];
  const flush = () => {
    if (wide) for (let i = 0; i < Math.max(dels.length, adds.length); i++) {
      const d = dels[i], a = adds[i];
      body.append(h('tr', {}, d ? cell(d[0], d[1], 'del') : cell(0, '', ''), a ? cell(a[0], a[1], 'add') : cell(0, '', '')));
    } else {
      for (const d of dels) body.append(h('tr', {}, cell(d[0], '-' + d[1], 'del')));
      for (const a of adds) body.append(h('tr', {}, cell(a[0], '+' + a[1], 'add')));
    }
    dels = []; adds = [];
  };
  let inside = false;
  for (const l of text.split('\n')) {
    const m = /^@@ -(\d+)(?:,\d+)? \+(\d+)(?:,\d+)? @@(.*)/.exec(l);
    if (m) { flush(); inside = true; left = +m[1]; right = +m[2]; body.append(h('tr', { class: 'hunk' }, h('td', { colspan: wide ? 4 : 2 }, 'Line ' + right + m[3]))); continue; }
    if (l.startsWith('diff --git')) { flush(); inside = false; }
    if (!inside) continue;
    if (l[0] === '-') dels.push([left++, l.slice(1)]);
    else if (l[0] === '+') adds.push([right++, l.slice(1)]);
    else if (l[0] === ' ') { flush(); body.append(h('tr', {}, wide ? [cell(left, l.slice(1), ''), cell(right, l.slice(1), '')] : cell(right, ' ' + l.slice(1), ''))); left++; right++; }
    else if (l === '[cut]') { flush(); body.append(h('tr', { class: 'hunk' }, h('td', { colspan: wide ? 4 : 2 }, 'The rest is too long to show.'))); }
  }
  flush();
  if (!body.children.length) return h('p', { class: 'empty' }, 'This commit has no text change in this file.');
  const group = wide ? [h('col', { class: 'n' }), h('col', {}), h('col', { class: 'n' }), h('col', {})] : [h('col', { class: 'n' }), h('col', {})];
  const top = wide ? [h('th', { colspan: 2, scope: 'colgroup' }, 'Before'), h('th', { colspan: 2, scope: 'colgroup' }, 'After')] : h('th', { colspan: 2 }, 'Before (−) and after (+)');
  return h('div', { class: 'diff', tabindex: '0', role: 'region', 'aria-label': 'Before and after' }, h('table', {}, h('colgroup', {}, group), h('thead', {}, h('tr', {}, top)), body));
}

function notes(b) {
  const day = (t) => new Date(t * 1000).toISOString().slice(0, 10);
  const rows = b.notes.length ? h('ul', { class: 'rows' }, b.notes.map((n) => h('li', {},
    h('span', {}, n.body),
    h('span', { class: 'where' }, n.kind + ', ' + day(n.created_s) + ' ', meta.readonly ? null : h('button', { class: 'btn quiet', type: 'button', onclick: async (ev) => {
      const el = ev.currentTarget;
      if (el.dataset.sure !== '1') { el.dataset.sure = '1'; el.textContent = 'Click again to delete'; return; }
      try { await ask('/api/notes/delete', null, { id: n.id }); toast('Note deleted'); showBrief(); } catch (e) { toast(e.message); }
    } }, 'Delete'))))) : null;
  if (meta.readonly) return part('Notes', 0, 0, h('div', {}, rows, h('p', { class: 'next' }, 'This copy is read-only, so it takes no notes.')));
  const kind = h('select', { 'aria-label': 'Kind of note' }, h('option', { value: 'correction' }, 'Correction'), h('option', { value: 'context' }, 'Context'), h('option', { value: 'verified' }, 'I verified this behavior'));
  const text = h('textarea', { 'aria-label': 'Note', maxlength: 4000, placeholder: 'What did bbrain get wrong, or what did you check?' });
  const save = h('button', { class: 'btn', type: 'submit' }, 'Save note');
  const form = h('form', { class: 'noteform', onsubmit: async (ev) => {
    ev.preventDefault();
    if (!text.value.trim()) { text.focus(); return; }
    save.disabled = true;
    try { await ask('/api/notes', null, { target: b.target, kind: kind.value, body: text.value, repo: view.repo }); toast('Note saved'); showBrief(); } catch (e) { toast(e.message); save.disabled = false; }
  } }, text, h('div', { class: 'line' }, kind, save));
  return part('Notes', 0, 0, h('div', {}, rows, form));
}

function ageText(m) {
  if (isStatic) return 'Public copy of ' + m.repos.length + (m.repos.length === 1 ? ' repository' : ' repositories');
  const a = m.index_age_s, age = a === null || a === undefined ? '' : a < 90 ? 'just now' : a < 5400 ? Math.round(a / 60) + ' min ago' : a < 129600 ? Math.round(a / 3600) + ' h ago' : Math.round(a / 86400) + ' days ago';
  return [age && 'Indexed ' + age, m.stale && 'older than HEAD', m.readonly && 'read-only'].filter(Boolean).join(', ');
}
async function start() {
  try { meta = await source.meta(); } catch (e) { $('work').replaceChildren(h('p', { class: 'empty' }, e.message)); return; }
  $('state').textContent = ageText(meta);
  $('repo').append(...meta.repos.map((r) => h('option', { value: r }, r)));
  $('ask').addEventListener('submit', (e) => { e.preventDefault(); const q = $('q').value.trim(); if (q) open('investigate', q); });
  let wait;
  $('q').addEventListener('input', () => { clearTimeout(wait); wait = setTimeout(() => { view.q = $('q').value; writeHash(false); search(); }, 120); });
  $('repo').addEventListener('change', () => { view.repo = $('repo').value; writeHash(true); search(); if (view.target) showBrief(); });
  document.addEventListener('keydown', (e) => { if (e.key === '/' && !/INPUT|TEXTAREA|SELECT/.test(document.activeElement.tagName)) { e.preventDefault(); $('q').focus(); } });
  addEventListener('popstate', readHash);
  readHash();
}
start();
