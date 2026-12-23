// Turns a message into page elements. Text from players only ever becomes text; templates of other resources are rebuilt from a short
// list of tags and attributes, so nothing in them can run.
'use strict';
const Format = (() => {
  const COLORS = ['#f0f0f0', '#ff6b6b', '#4ade80', '#fde047', '#60a5fa', '#67e8f9', '#c084fc', '#ffffff', '#f97316', '#9ca3af'];
  const GAME = { r: '#ff6b6b', b: '#60a5fa', g: '#4ade80', y: '#fde047', p: '#c084fc', o: '#fb923c', c: '#9ca3af', m: '#6b7280', u: '#111111', w: '#ffffff', s: '#ffffff' };
  const TAGS = new Set(['DIV', 'SPAN', 'B', 'STRONG', 'I', 'EM', 'U', 'S', 'P', 'BR', 'PRE', 'CODE', 'SMALL', 'IMG', 'H1', 'H2', 'H3', 'H4', 'UL', 'OL', 'LI', 'HR', 'TABLE', 'TBODY', 'TR', 'TD', 'TH', 'FONT', 'CENTER']);

  // ^1 to ^9, ^#ff0000, ~r~ and the styles ^* ^_ ^~ ^r. The style goes on through the whole message, like in the native chat.
  function codes(text, state) {
    const out = [], re = /\^([0-9])|\^#([0-9a-f]{6}|[0-9a-f]{3})|~([a-z])~|\^([*_~=r])/gi;
    let last = 0, m;
    const push = s => {
      if (!s) return;
      const el = document.createElement('span');
      el.textContent = s;
      if (state.color) el.style.color = state.color;
      if (state.bold) el.style.fontWeight = '700';
      if (state.line) el.style.textDecoration = state.line;
      out.push(el);
    };
    while ((m = re.exec(text))) {
      push(text.slice(last, m.index));
      last = re.lastIndex;
      if (m[1]) state.color = COLORS[+m[1]];
      else if (m[2]) state.color = '#' + m[2];
      else if (m[3]) state.color = GAME[m[3].toLowerCase()] || state.color;
      else if (m[4] === '*') state.bold = true;
      else if (m[4] === 'r') state.bold = state.line = null;
      else state.line = { _: 'underline', '~': 'line-through', '=': 'underline line-through' }[m[4]];
    }
    push(text.slice(last));
    return out;
  }

  const list = args => (Array.isArray(args) ? args : args && typeof args === 'object' ? Object.values(args) : args === undefined || args === null ? [] : [args]).map(String);

  // Replaces {0} and {{name}}. The values are never read as a template themselves.
  function fill(text, msg, each) {
    const args = list(msg.args), params = msg.params || {};
    let last = 0;
    text.replace(/\{\{([\w-]+)\}\}|\{(\d+)\}/g, (all, name, n, at) => {
      each(text.slice(last, at), -1);
      const v = name !== undefined ? params[name] : args[+n];
      each(v === undefined || v === null ? all : String(v), name === undefined ? +n : -1);
      last = at + all.length;
      return all;
    });
    each(text.slice(last), -1);
  }

  const safeUrl = u => /^(https:\/\/|nui:\/\/|data:image\/(png|jpe?g|gif|webp);)/i.test(u.trim());

  function template(html, msg) {
    const state = {}, root = document.createDocumentFragment();
    const walk = (from, to) => {
      for (const node of from.childNodes) {
        if (node.nodeType === 3) {
          fill(node.nodeValue, msg, (s, n) => {
            const parts = codes(s, state);
            if (n === 0 && Array.isArray(msg.color)) {
              const w = document.createElement('span');
              w.style.color = `rgb(${msg.color.slice(0, 3).map(Number).join(',')})`;
              w.append(...parts);
              to.append(w);
            } else to.append(...parts);
          });
        } else if (node.nodeType === 1) {
          if (['SCRIPT', 'STYLE', 'IFRAME', 'OBJECT', 'EMBED', 'TEMPLATE'].includes(node.tagName)) continue;
          const el = document.createElement(TAGS.has(node.tagName) ? node.tagName : 'span');
          for (const name of ['style', 'class', 'src', 'width', 'height', 'color', 'title', 'alt']) {
            if (!node.hasAttribute(name)) continue;
            let v = '';
            fill(node.getAttribute(name), msg, s => { v += s; });
            if (name === 'src' && !(el.tagName === 'IMG' && safeUrl(v))) continue;
            if (name === 'style') {
              if (!/url\s*\(|expression|@import|\\/i.test(v)) el.style.cssText = v;
              for (const p of ['position', 'z-index']) el.style.removeProperty(p); // stays inside its message
            } else el.setAttribute(name, v);
          }
          walk(node, el);
          to.append(el);
        }
      }
    };
    walk(new DOMParser().parseFromString(html, 'text/html').body, root);
    return root;
  }

  return { codes, list, template };
})();
