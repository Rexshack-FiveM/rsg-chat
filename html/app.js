'use strict';
const $ = s => document.querySelector(s);
const post = (name, data) => fetch('https://' + GetParentResourceName() + '/' + name, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data || {}) }).catch(() => {});
function h(tag, props, ...kids) {
  const el = document.createElement(tag);
  for (const [k, v] of Object.entries(props || {})) {
    if (v === undefined || v === null || v === false) continue;
    if (k.startsWith('on')) el.addEventListener(k.slice(2), v);
    else if (k === 'class') el.className = v;
    else if (k in el && !k.includes('-')) el[k] = v;
    else el.setAttribute(k, v);
  }
  el.append(...kids.flat().filter(x => x !== null && x !== undefined && x !== false));
  return el;
}
const ICONS = {
  send: ['M4 12l16-8-6 16-3-7z'], cog: ['M4 7h10', 'M18 7h2', 'M4 17h2', 'M10 17h10', 'M16 5v4', 'M8 15v4'], close: ['M6 6l12 12', 'M18 6L6 18'],
  smile: ['M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18z', 'M8.5 14.5c1.8 2.4 5.2 2.4 7 0', 'M9 9.5v.5', 'M15 9.5v.5'], down: ['M6 9l6 6 6-6'],
};
function icon(name) {
  const NS = 'http://www.w3.org/2000/svg', svg = document.createElementNS(NS, 'svg');
  svg.setAttribute('viewBox', '0 0 24 24');
  svg.setAttribute('aria-hidden', 'true');
  for (const d of ICONS[name]) { const p = document.createElementNS(NS, 'path'); p.setAttribute('d', d); svg.append(p); }
  return svg;
}
const EMOJI = '😀 😂 😅 😊 😉 😍 😎 🤔 😐 🙄 😴 😢 😭 😡 🤯 😱 🤢 🤡 👀 👋 👍 👎 👏 🙏 💪 🤝 ✌️ 👌 ❤️ 💔 🔥 💯 🎉 💰 🚗 🚓 🚑 🔫 🍕 🍺'.split(' ');
const MAX_MESSAGES = 200;

let labels = {}, prefs = {}, defaults = {}, commands = {}, maxLength = 250;
let channels = {}, usable = [], staff = false, me = { id: 0, name: '' };
let messages = [], tab = 'all', channel = 'say', unread = {}, templates = {}, modes = {};
let suggestions = new Map(), removed = new Set();
let open = false, covered = false, history = [], historyAt = -1, draft = '', isTyping = false, panel = null, fadeTimer = 0, pinned = true;
let ui = null;
const T = (k, ...a) => { let i = 0; return (labels[k] || k).replace(/%[sd]/g, () => a[i++] ?? ''); };
const TABS = ['all', 'local', 'ooc', 'work', 'pm', 'staff'];

/* ---------- settings ---------- */
const LIMITS = { width: [20, 60], height: [12, 60], font: [11, 24], opacity: [0, 100], fade: [3, 60] };
const CHOICES = { visibility: ['active', 'always', 'hidden'], position: ['tl', 'ml', 'bl', 'tr'] };
function cleanPrefs(p) {
  p = p && typeof p === 'object' ? p : {};
  const out = { off: {} };
  for (const [k, [lo, hi]] of Object.entries(LIMITS)) out[k] = Math.min(hi, Math.max(lo, Number.isFinite(p[k]) ? p[k] : defaults[k]));
  for (const [k, list] of Object.entries(CHOICES)) out[k] = list.includes(p[k]) ? p[k] : defaults[k];
  for (const k of ['time', 'sound']) out[k] = typeof p[k] === 'boolean' ? p[k] : !!defaults[k];
  for (const k of ['looc', 'ooc', 'ad']) if (p.off && p.off[k] === true) out.off[k] = true;
  return out;
}
function applyPrefs() {
  const s = ui.root.style;
  s.setProperty('--w', prefs.width + 'vw');
  s.setProperty('--h', prefs.height + 'vh');
  s.setProperty('--font', prefs.font + 'px');
  s.setProperty('--back', prefs.opacity / 100);
  ui.root.dataset.pos = prefs.position;
  ui.root.classList.toggle('times', prefs.time);
}
function setPref(k, v) {
  prefs[k] = v;
  prefs = cleanPrefs(prefs);
  applyPrefs();
  filterAll();
  refresh();
  post('prefs', prefs);
}

/* ---------- visibility ---------- */
function refresh(fresh) {
  if (!ui) return;
  if (fresh) {
    ui.awake = true;
    clearTimeout(fadeTimer);
    fadeTimer = setTimeout(() => { ui.awake = false; refresh(); }, prefs.fade * 1000);
  }
  const show = open || (prefs.visibility === 'always') || (prefs.visibility === 'active' && ui.awake);
  ui.root.hidden = covered;
  ui.root.classList.toggle('open', open);
  ui.root.classList.toggle('faded', !show);
}

/* ---------- messages ---------- */
const groupOf = m => m.mode === 'pm' ? 'pm' : m.mode === 'report' ? 'staff' : channels[m.mode] ? channels[m.mode].group : null;
const visible = m => !(channels[m.mode] && prefs.off[m.mode]) && (tab === 'all' ? !(m.modeData && m.modeData.isChannel) : tab.startsWith('mode:') ? m.mode === tab.slice(5) || (m.modeData && m.modeData.isGlobal) : groupOf(m) === tab || m.mode === 'system');

function mentions(text) {
  const t = text.toLowerCase(), first = me.name.split(' ')[0].toLowerCase();
  if (me.id && new RegExp('@' + me.id + '(?!\\d)').test(t)) return true;
  if (!first) return false;
  const at = t.indexOf('@' + first);
  return at >= 0 && !/[\p{L}\p{N}]/u.test(t.charAt(at + first.length + 1));
}

function body(m) {
  const args = Format.list(m.args), c = channels[m.mode], state = {};
  const text = s => m.plain ? [document.createTextNode(s)] : Format.codes(s, state);
  const special = m.mode === 'pm' || m.mode === 'report';
  if (m.template || (m.templateId && templates[m.templateId])) {
    const base = templates[m.templateId] || (args.length > 1 ? '<b>{0}</b>: {1}' : '{0}');
    return Format.template(String(m.template || base).replace('@default', () => base), { ...m, args });
  }
  if (m.templateId === 'print') return h('span', { class: 'print' }, args.join(' '));
  if (c || special) {
    const who = m.src ? h('button', { class: 'who', tabIndex: -1, onclick: e => menu(e, m) }, text(args[0]), !special && c && c.name === 'player' && h('small', {}, ` [${m.src}]`)) : h('b', {}, text(args[0]));
    const said = h('span', { class: 'said' }, text(args[args.length - 1] || ''));
    if (c && c.style === 'me') return h('span', { class: 'act' }, '* ', who, ' ', said, m.result && h('b', { class: 'roll ' + m.result }, (m.result === 'yes' ? ' ✓ ' : ' ✕ ') + T('try_' + m.result)));
    if (c && c.style === 'do') return h('span', { class: 'act' }, '* ', said, ' (', who, ')');
    return h('span', {}, who, ': ', said);
  }
  // A message of another resource.
  if (args.length < 2) return h('span', {}, text(args[0] || ''));
  const name = h('b', {}, text(args[0]));
  if (Array.isArray(m.color)) name.style.color = `rgb(${m.color.slice(0, 3).map(Number).join(',')})`;
  return h('span', {}, name, ': ', text(args.slice(1).join(' ')));
}

function render(m) {
  const c = channels[m.mode], custom = m.modeData;
  const label = custom && custom.isChannel ? custom.displayName : m.tag || (c || ['pm', 'report', 'system'].includes(m.mode) ? T('ch_' + m.mode) : null);
  const plainSay = m.mode === 'say'; // the usual one needs no label
  const el = h('div', { class: 'msg ' + (c ? 'chan' : 'mode-' + (['pm', 'report', 'system'].includes(m.mode) ? m.mode : 'other')) },
    h('time', {}, m.at), label && !plainSay && h('span', { class: 'tag' }, label), body(m));
  if (c) el.style.setProperty('--c', c.color);
  if (m.mention) el.classList.add('mention');
  m.el = el;
  el.hidden = !visible(m);
  return el;
}

function add(m) {
  if (!m || typeof m !== 'object') return;
  const d = new Date();
  m.at = `${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`;
  m.modeData = modes[m.mode];
  const args = Format.list(m.args), mine = m.src && m.src === me.id;
  m.mention = !!(m.src && !mine && channels[m.mode] && args.length && mentions(args[args.length - 1]));
  messages.push(m);
  ui.list.append(render(m));
  while (messages.length > MAX_MESSAGES) messages.shift().el.remove();
  if (channels[m.mode] && prefs.off[m.mode]) return;
  const group = modes[m.mode] && modes[m.mode].isChannel ? 'mode:' + m.mode : groupOf(m);
  if (group && !visible(m) && !mine) { unread[group] = true; drawTabs(); }
  if (prefs.sound && (m.incoming || m.mention)) post('sound');
  if (pinned || !open) bottom(); else ui.more.hidden = false;
  refresh(true);
}
function bottom() { pinned = true; ui.more.hidden = true; ui.list.scrollTop = ui.list.scrollHeight; }
function filterAll() { for (const m of messages) m.el.hidden = !visible(m); bottom(); }

/* ---------- tabs and channels ---------- */
function drawTabs() {
  const has = { all: true, local: true, ooc: true, pm: true, work: usable.some(c => channels[c.id].group === 'work'), staff };
  const list = TABS.filter(t => has[t]).map(t => [t, t === 'all' ? T('tab_all') : t === 'local' ? T('ch_say') : t === 'work' ? T('ch_job') : T('ch_' + t)]);
  for (const m of Object.values(modes)) if (m.isChannel) list.push(['mode:' + m.name, m.displayName]);
  if (!list.some(([id]) => id === tab)) { tab = 'all'; filterAll(); }
  ui.tabs.replaceChildren(...list.map(([id, name]) => h('button', { class: 'tab', role: 'tab', 'aria-selected': String(id === tab), onclick: () => { tab = id; delete unread[id]; drawTabs(); filterAll(); ui.input.focus(); } },
    name, unread[id] && h('i', { class: 'dot', title: T('unread') }))));
}
const pickable = () => [...usable.filter(c => channels[c.id].pick).map(c => ({ id: c.id, name: c.tag || T('ch_' + c.id), color: channels[c.id].color })),
  ...Object.values(modes).filter(m => !m.hidden).map(m => ({ id: m.name, name: m.displayName, color: m.color || '#fff' }))];
function drawChannel() {
  const list = pickable();
  const cur = list.find(c => c.id === channel) || list[0];
  if (!cur) return;
  channel = cur.id;
  ui.channel.replaceChildren(cur.name);
  ui.channel.style.setProperty('--c', /^#[0-9a-f]{3,8}$/i.test(cur.color) ? cur.color : '#fff');
}
function cycle(step) {
  const list = pickable(), at = list.findIndex(c => c.id === channel);
  if (!list.length) return;
  channel = list[(at + step + list.length) % list.length].id;
  drawChannel();
  typing();
}

/* ---------- typing, suggestions, sending ---------- */
function typing() {
  const v = ui.input.value, first = v.split(' ')[0].slice(1);
  const c = v.startsWith('/') ? Object.values(channels).find(x => x.command === first || x.alias === first) : channels[channel];
  const on = open && v.trim() !== '' && !!(c && c.range) && (!v.startsWith('/') || v.includes(' '));
  if (on !== isTyping) { isTyping = on; post('typing', { on }); }
}
function matches() {
  const v = ui.input.value;
  if (!v.startsWith('/') || v.length < 2) return [];
  const word = v.split(' ')[0].toLowerCase(), spaced = v.includes(' ');
  return [...suggestions.values()].filter(s => !removed.has(s.name) && (spaced ? s.name.toLowerCase() === word : s.name.toLowerCase().startsWith(word)))
    .sort((a, b) => a.name.length - b.name.length || a.name.localeCompare(b.name)).slice(0, 6);
}
function drawSuggestions() {
  const list = matches(), parts = ui.input.value.split(' ').length - 2;
  ui.suggest.hidden = !list.length;
  ui.suggest.replaceChildren(...list.map(s => {
    const params = s.params || [], cur = Math.min(parts, params.length - 1);
    const help = parts >= 0 && params[cur] && params[cur].help ? params[cur].help : s.help;
    return h('button', { class: 'sug', tabIndex: -1, onclick: () => complete(s) }, h('b', {}, s.name), params.map((p, i) => h('span', { class: i === cur ? 'param now' : 'param' }, ` [${p.name}]`)), help && h('small', {}, help));
  }));
}
function complete(s) { ui.input.value = s.name + ' '; changed(); ui.input.focus(); }
function grow() { ui.input.style.height = 'auto'; ui.input.style.height = Math.min(ui.input.scrollHeight, 110) + 'px'; }
function changed() {
  const n = [...ui.input.value].length;
  ui.count.textContent = n > maxLength - 50 ? `${n}/${maxLength}` : '';
  ui.count.classList.toggle('over', n > maxLength);
  grow(); drawSuggestions(); typing();
}
function setInput(v) { ui.input.value = v; changed(); ui.input.setSelectionRange(v.length, v.length); }
function insert(s) { const i = ui.input; i.setRangeText(s, i.selectionStart, i.selectionEnd, 'end'); changed(); i.focus(); }
function submit() {
  const text = ui.input.value.replace(/\s+/g, ' ').trim();
  if (!text) return post('close');
  if (history[0] !== text) history.unshift(text);
  history.length = Math.min(history.length, 50);
  post('submit', { text, channel });
}
function key(e) {
  if (e.isComposing) return; // still choosing a character (Japanese and others)
  if (e.key === 'Enter') { e.preventDefault(); submit(); }
  else if (e.key === 'Tab') {
    e.preventDefault();
    const list = matches();
    if (list.length && !ui.input.value.includes(' ')) complete(list[0]); else cycle(e.shiftKey ? -1 : 1);
  } else if (e.key === 'ArrowUp' || e.key === 'ArrowDown') {
    e.preventDefault();
    if (historyAt === -1) draft = ui.input.value;
    historyAt = Math.max(-1, Math.min(history.length - 1, historyAt + (e.key === 'ArrowUp' ? 1 : -1)));
    setInput(historyAt === -1 ? draft : history[historyAt]);
  } else if (e.key === 'PageUp' || e.key === 'PageDown') {
    e.preventDefault();
    ui.list.scrollBy(0, (e.key === 'PageUp' ? -0.8 : 0.8) * ui.list.clientHeight);
  }
}

/* ---------- panels: settings, emoji, player menu ---------- */
function shut() { if (panel) panel.remove(); panel = null; }
function show(kind, el) {
  const same = panel && panel.dataset.kind === kind && kind !== 'menu';
  shut();
  if (same) return ui.input.focus();
  el.dataset.kind = kind;
  panel = el;
  ui.root.append(el);
}
function copy(text) {
  const t = h('textarea', { class: 'offscreen', value: text });
  document.body.append(t);
  t.select();
  document.execCommand('copy');
  t.remove();
}
function menu(e, m) {
  if (!open) return;
  const item = (label, fn) => h('button', { class: 'item', role: 'menuitem', onclick: () => { shut(); fn(); ui.input.focus(); } }, label);
  const mine = m.src === me.id;
  const el = h('div', { class: 'panel menu', role: 'menu' },
    !mine && commands.pm && item(T('menu_pm'), () => setInput(`/${commands.pm} ${m.src} `)),
    !mine && item(T('menu_mention'), () => insert(`@${m.src} `)),
    !mine && commands.ignore && item(T('menu_ignore'), () => post('ignore', { id: m.src })),
    !mine && staff && commands.mute && item(T('menu_mute'), () => setInput(`/${commands.mute} ${m.src} 10 `)),
    item(T('menu_copy'), () => copy(Format.list(m.args).slice(-1)[0] || '')));
  show('menu', el);
  el.style.left = Math.min(e.clientX, innerWidth - el.offsetWidth - 10) + 'px';
  el.style.top = Math.min(e.clientY, innerHeight - el.offsetHeight - 10) + 'px';
  el.querySelector('button').focus();
}
const emojiPanel = () => h('div', { class: 'panel emoji' }, EMOJI.map(x => h('button', { title: x, onclick: () => insert(x) }, x)));
function settingsPanel() {
  const select = (k, text, options) => h('label', { class: 'field' }, h('span', {}, text),
    h('select', { onchange: e => setPref(k, e.target.value) }, options.map(([v, t]) => h('option', { value: v, selected: prefs[k] === v }, t))));
  const range = (k, text, unit) => {
    const out = h('output', {}, prefs[k] + unit);
    return h('label', { class: 'field' }, h('span', {}, text, out), h('input', { type: 'range', min: LIMITS[k][0], max: LIMITS[k][1], value: prefs[k], oninput: e => { out.textContent = e.target.value + unit; setPref(k, +e.target.value); } }));
  };
  const check = (text, on, set) => h('label', { class: 'check' }, h('input', { type: 'checkbox', checked: on, onchange: e => set(e.target.checked) }), text);
  return h('section', { class: 'panel settings', 'aria-label': T('set_title') },
    h('header', {}, h('h2', {}, T('set_title')), h('button', { class: 'ib', title: T('close'), 'aria-label': T('close'), onclick: () => { shut(); ui.input.focus(); } }, icon('close'))),
    select('visibility', T('set_visibility'), CHOICES.visibility.map(v => [v, T('vis_' + v)])),
    select('position', T('set_position'), CHOICES.position.map(v => [v, T('pos_' + v)])),
    h('div', { class: 'two' }, range('width', T('set_width'), '%'), range('height', T('set_height'), '%'), range('font', T('set_font'), ' px'), range('opacity', T('set_opacity'), '%')),
    range('fade', T('set_fade'), ' s'),
    check(T('set_time'), prefs.time, v => setPref('time', v)),
    check(T('set_sound'), prefs.sound, v => setPref('sound', v)),
    h('h3', {}, T('set_channels')),
    ['ooc', 'looc', 'ad'].filter(id => channels[id]).map(id => check(T('ch_' + id), !prefs.off[id], v => setPref('off', { ...prefs.off, [id]: !v }))),
    h('button', { class: 'btn', onclick: () => { prefs = cleanPrefs({}); setPref('time', prefs.time); shut(); show('settings', settingsPanel()); } }, T('set_reset')));
}

/* ---------- page ---------- */
function build() {
  const root = $('#chat');
  ui = { root, awake: false };
  ui.tabs = h('nav', { class: 'tabs', role: 'tablist' });
  ui.list = h('div', { class: 'list', role: 'log', onscroll: () => { pinned = ui.list.scrollHeight - ui.list.scrollTop - ui.list.clientHeight < 30; if (pinned) ui.more.hidden = true; } });
  ui.more = h('button', { class: 'more', hidden: true, onclick: () => { bottom(); ui.input.focus(); } }, icon('down'), T('new_messages'));
  ui.channel = h('button', { class: 'channel', title: T('switch_channel'), onclick: () => { cycle(1); ui.input.focus(); } });
  ui.input = h('textarea', { class: 'input', rows: 1, maxLength: 1000, spellcheck: false, placeholder: T('placeholder'), 'aria-label': T('placeholder'), oninput: () => { historyAt = -1; changed(); }, onkeydown: key });
  ui.count = h('span', { class: 'count' });
  ui.suggest = h('div', { class: 'suggest', hidden: true });
  const ib = (name, text, fn) => h('button', { class: 'ib', title: text, 'aria-label': text, onclick: fn }, icon(name));
  ui.entry = h('div', { class: 'entry' }, ui.channel, ui.input, ui.count,
    ib('smile', T('emoji'), () => show('emoji', emojiPanel())), ib('cog', T('set_title'), () => show('settings', settingsPanel())), ib('send', T('send'), submit));
  root.replaceChildren(ui.tabs, h('div', { class: 'box' }, ui.list, ui.more), ui.entry, ui.suggest);
  root.hidden = false;
}

const ACTIONS = {
  setup(d) {
    labels = d.labels; defaults = d.defaults; commands = d.commands; maxLength = d.max; channel = d.first;
    channels = Object.fromEntries(d.channels.map(c => [c.id, c]));
    usable = d.channels.filter(c => !c.to);
    prefs = cleanPrefs(d.prefs);
    build(); applyPrefs(); drawTabs(); drawChannel(); refresh();
  },
  access({ data }) { usable = (data.channels || []).filter(c => channels[c.id]); staff = data.staff === true; me = { id: data.id, name: data.name || '' }; drawTabs(); drawChannel(); },
  open() { open = true; historyAt = -1; draft = ''; setInput(''); drawChannel(); bottom(); refresh(); },
  focus() { ui.input.focus(); },
  close() { open = false; isTyping = false; shut(); setInput(''); ui.input.blur(); bottom(); refresh(true); },
  toggle() {
    const next = CHOICES.visibility[(CHOICES.visibility.indexOf(prefs.visibility) + 1) % 3];
    setPref('visibility', next);
    clearTimeout(ui.noteTimer);
    if (ui.note) ui.note.remove();
    ui.note = h('div', { class: 'note', role: 'status' }, `${T('set_visibility')}: ${T('vis_' + next)}`);
    ui.note.dataset.pos = prefs.position;
    document.body.append(ui.note);
    ui.noteTimer = setTimeout(() => ui.note.remove(), 1800);
  },
  cover({ on }) { covered = on; $('#bubbles').hidden = on; refresh(); },
  clear() { messages = []; unread = {}; ui.list.replaceChildren(); drawTabs(); },
  message({ message }) { add(message); },
  suggest({ list }) {
    for (const s of Array.isArray(list) ? list : [list]) {
      if (!s || typeof s.name !== 'string') continue;
      const params = Array.isArray(s.params) ? s.params.filter(p => p && p.name) : [], old = suggestions.get(s.name);
      if (s.help || params.length) { removed.delete(s.name); suggestions.set(s.name, { name: s.name, help: String(s.help || ''), params }); }
      else if (!old) suggestions.set(s.name, { name: s.name, help: '', params: [] });
    }
    if (open) drawSuggestions();
  },
  unsuggest({ name }) { removed.add(name); },
  template({ id, html }) { if (typeof html === 'string') templates[id] = html; },
  mode({ mode }) { if (mode && mode.name && !channels[mode.name]) { modes[mode.name] = mode; drawTabs(); drawChannel(); } },
  unmode({ name }) { delete modes[name]; drawTabs(); drawChannel(); },
  bubbles({ list }) { drawBubbles(Array.isArray(list) ? list : []); },
};

const bubbles = new Map();
function drawBubbles(list) {
  const seen = new Set();
  for (const b of list) {
    seen.add(b.id);
    let el = bubbles.get(b.id);
    if (!el) {
      el = b.text ? h('div', { class: 'bubble' }, h('span', {}, b.text)) : h('div', { class: 'bubble dots' }, h('i'), h('i'), h('i'));
      if (b.color) el.style.setProperty('--c', b.color);
      bubbles.set(b.id, el);
      $('#bubbles').append(el);
    }
    el.style.transform = `translate(${b.x * innerWidth}px, ${b.y * innerHeight - b.row * 34}px) translate(-50%, -100%) scale(${1 - b.far * 0.4})`;
    el.style.opacity = 1 - b.far * 0.5;
  }
  for (const [id, el] of bubbles) if (!seen.has(id)) { el.remove(); bubbles.delete(id); }
}

window.addEventListener('message', e => { const d = e.data; if (d && Object.hasOwn(ACTIONS, d.action)) ACTIONS[d.action](d); });
window.addEventListener('keydown', e => {
  if (e.key !== 'Escape' || !open) return;
  e.preventDefault();
  if (panel) { shut(); ui.input.focus(); } else post('close');
});
window.addEventListener('mousedown', e => { if (panel && !panel.contains(e.target) && !e.target.closest('.entry')) shut(); });
// The scripts of the resource may start after the page, so ask until there is an answer.
post('loaded');
const asking = setInterval(() => { if (ui) clearInterval(asking); else post('loaded'); }, 2000);
