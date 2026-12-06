// Sticker Pop docs site. No build step and no dependencies: hash routes,
// pages rendered from the generated tokens and the component registry.
import tokens from './sp/tokens.mjs';
import { components, groups } from './content/components.js';
import { guidePages } from './content/guides.js';
import { foundationPages } from './content/foundations.js';
import * as icons from './sp/icons.mjs';
import { otherPages } from './content/pages.js';
import { esc, kebab, store, contrast } from './content/util.js';
import { stabilizePopChips, wirePopDials, layoutPopDial, wirePopMenus, wirePopSelects, wirePopTopBars, wirePopSearch, wirePopDateTiles, mountPopCalendar, wirePopTabs, wirePopSliders, wirePopSteppers, wirePopKeypads, wirePopAvatars, wirePopTooltips, wirePopTagInputs, wirePopAttachments, wirePopPullToRefresh, renderPopPagination, renderPopPin, renderPopIconPicker, renderPopColorPicker, renderPopChipGroup } from './sp/behaviors.mjs';
import { applyPopKey } from './sp/format.mjs';

const VERSION = '0.1.2';
const main = document.getElementById('main');
const nav = document.getElementById('nav');

// Alphabetical, so no platform is the default. The site remembers the last pick.
const PLATFORMS = [
  ['compose', 'Compose'],
  ['flutter', 'Flutter'],
  ['swift', 'SwiftUI'],
  ['html', 'Web'],
];

/** A tabbed code block. `code` maps platform → source (missing = not available). */
export function codeBlock(code) {
  const available = PLATFORMS.filter(([k]) => code[k]);
  if (!available.length) return '';
  let current = store.get('sp-platform', PLATFORMS[0][0]);
  if (!code[current]) current = available[0][0];
  return `<div class="code">
    <div class="code__tabs" role="tablist" aria-label="Platform">
      ${available.map(([k, label]) => `<button role="tab" data-platform="${k}" aria-selected="${k === current}">${label}</button>`).join('')}
      <button class="code__copy" data-copy>Copy</button>
    </div>
    ${available.map(([k]) => `<pre ${k === current ? '' : 'hidden'} data-pane="${k}"><code>${esc(code[k].trim())}</code></pre>`).join('')}
  </div>`;
}

function wireCode(root) {
  root.querySelectorAll('.code').forEach((block) => {
    block.querySelectorAll('[role=tab]').forEach((tab) => tab.addEventListener('click', () => {
      const p = tab.dataset.platform;
      store.set('sp-platform', p);
      root.querySelectorAll('.code').forEach((b) => {
        if (!b.querySelector(`[data-pane="${p}"]`)) return;
        b.querySelectorAll('[role=tab]').forEach((t) => t.setAttribute('aria-selected', t.dataset.platform === p));
        b.querySelectorAll('pre').forEach((pre) => { pre.hidden = pre.dataset.pane !== p; });
      });
    }));
    block.querySelector('[data-copy]')?.addEventListener('click', async (e) => {
      const pre = block.querySelector('pre:not([hidden])');
      try {
        await navigator.clipboard.writeText(pre.textContent);
        e.target.textContent = 'Copied';
      } catch {
        e.target.textContent = 'Select and copy';
      }
      setTimeout(() => { e.target.textContent = 'Copy'; }, 1500);
    });
  });
}

/** The add menu demos and their review controls (layout, slow motion, reduced motion, replay). */
function wireDialLab(root) {
  wirePopDials(root);
  root.querySelectorAll('[data-pop-dial]').forEach((d) => d.addEventListener('pop-dial-select', (e) => toast(`${e.detail.label} opens here`)));
  root.querySelectorAll('[data-dial-layout]').forEach((seg) => seg.querySelectorAll('button').forEach((b) => b.addEventListener('click', () => {
    const dial = document.getElementById(seg.dataset.dialLayout);
    dial.popDial?.close();
    dial.classList.toggle('sp-dial--stack', b.dataset.layout === 'stack');
    layoutPopDial(dial);
  })));
  root.querySelectorAll('[data-dial-slow]').forEach((sw) => sw.addEventListener('click', () => {
    document.getElementById(sw.dataset.dialSlow).style.setProperty('--sp-motion-scale', sw.getAttribute('aria-checked') === 'true' ? '4' : '1');
  }));
  root.querySelectorAll('[data-dial-reduced]').forEach((sw) => sw.addEventListener('click', () => {
    document.getElementById(sw.dataset.dialReduced).classList.toggle('sp-motion-reduced', sw.getAttribute('aria-checked') === 'true');
  }));
  root.querySelectorAll('[data-dial-replay]').forEach((b) => b.addEventListener('click', () => {
    const dial = document.getElementById(b.dataset.dialReplay);
    const scale = Number(getComputedStyle(dial).getPropertyValue('--sp-motion-scale')) || 1;
    dial.popDial.open();
    setTimeout(() => dial.popDial.close(), 1600 * scale);
  }));
}

/** Makes the demos interactive: chips, segments, switches, nav, snackbars, dialogs. */
function wireDemos(root) {
  stabilizePopChips(root);
  wirePopMenus(root);
  wirePopSelects(root);
  wirePopTopBars(root);
  wirePopSearch(root);
  wirePopDateTiles(root);
  wirePopTabs(root);
  wirePopSliders(root);
  wirePopSteppers(root);
  wirePopKeypads(root);
  wirePopAvatars(root);
  wirePopTooltips(root);
  wirePopTagInputs(root);
  wirePopAttachments(root);
  root.querySelectorAll('[data-pin-demo]').forEach((wrap) => {
    const pin = wrap.querySelector('.sp-pin');
    const err = wrap.querySelector('.sp-form-error');
    let v = '';
    const draw = () => { const wrong = v.length === 4 && v !== '1234'; renderPopPin(pin, v, { error: wrong }); err.hidden = !wrong; };
    wrap.querySelector('.sp-keypad').addEventListener('pop-key', (e) => {
      if (v.length === 4) v = '';
      v = applyPopKey(v, e.detail.key, { decimals: 0, maxDigits: 4 });
      if (v === '1234') toast('Unlocked');
      draw();
    });
    draw();
  });
  root.querySelectorAll('.sp-pin[data-value]').forEach((p) => renderPopPin(p, p.dataset.value, { error: p.dataset.error === 'true' }));
  root.querySelectorAll('[data-keypad-for]').forEach((pad) => { const out = document.getElementById(pad.dataset.keypadFor); let v = out.dataset.value ?? ''; pad.addEventListener('pop-key', (e) => { v = applyPopKey(v, e.detail.key); out.textContent = '₹' + (v || '0'); }); });
  root.querySelectorAll('[data-inr-for]').forEach((out) => { const i = document.getElementById(out.dataset.inrFor); const f = () => { out.textContent = '₹' + Number(i.value).toLocaleString('en-IN'); i.setAttribute('aria-valuetext', out.textContent); }; i.addEventListener('input', f); f(); });
  root.querySelectorAll('[data-chip-group]').forEach((el) => renderPopChipGroup(el, {
    values: ['Food', 'Groceries', 'Transport', 'Rent', 'Bills', 'Shopping', 'Health', 'Travel', 'Pets', 'Gifts', 'Education', 'Other'],
    selected: el.dataset.chipGroup || 'Food', label: 'Category',
    trailing: { label: 'New', icon: 'add', onClick: () => toast('New category opens here') },
  }));
  root.querySelectorAll('[data-choice-demo]').forEach((el) => {
    const colorOf = (n) => `var(--sp-color-${n})`;
    let color = 'mint';
    const icons = renderPopIconPicker(el.querySelector('[data-icons]'), { selected: 'paw', color: colorOf(color) });
    renderPopColorPicker(el.querySelector('[data-colors]'), { selected: color, onChange: (c) => { color = c; icons.setColor(colorOf(c)); } });
  });
  root.querySelectorAll('[data-pagination]').forEach((el) => renderPopPagination(el, { page: Number(el.dataset.page), count: Number(el.dataset.count) }));
  root.querySelectorAll('[data-refresh-demo]').forEach((el) => {
    const r = wirePopPullToRefresh(el.querySelector('[data-refresh-list]'), () => new Promise((done) => setTimeout(() => { toast('Up to date'); done(); }, 1200)));
    el.querySelector('[data-refresh-button]')?.addEventListener('click', () => r.refresh());
  });
  root.querySelectorAll('[data-calendar-range]').forEach((el) => mountPopCalendar(el, { range: true, start: new Date(2026, 10, 12), end: new Date(2026, 10, 18), today: new Date(2026, 10, 21), onChange: (s, e) => { if (e) toast(`${s.getDate()}–${e.getDate()} ${e.toLocaleString('en-GB', { month: 'short' })}`); } }));
  root.querySelectorAll('[data-calendar]').forEach((el) => mountPopCalendar(el, { value: new Date(2026, 10, 21), today: new Date(2026, 10, 21), max: new Date(2026, 10, 21), onChange: (d) => toast(`Picked ${d.getDate()} ${d.toLocaleString('en-GB', { month: 'short' })}`) }));
  root.querySelectorAll('input[data-indeterminate]').forEach((i) => { i.indeterminate = true; });
  root.querySelectorAll('.sp-chip[aria-pressed]:not(:disabled)').forEach((b) =>
    b.addEventListener('click', () => b.setAttribute('aria-pressed', b.getAttribute('aria-pressed') !== 'true')));
  root.querySelectorAll('.sp-segmented:not([aria-disabled]) > button').forEach((b) =>
    b.addEventListener('click', () => b.parentElement.querySelectorAll('button').forEach((x) => x.setAttribute('aria-pressed', x === b))));
  root.querySelectorAll('.sp-switch:not(:disabled)').forEach((b) =>
    b.addEventListener('click', () => b.setAttribute('aria-checked', b.getAttribute('aria-checked') !== 'true')));
  root.querySelectorAll('.sp-nav').forEach((n) => n.querySelectorAll('.sp-nav__item').forEach((b) =>
    b.addEventListener('click', () => { n.querySelectorAll('.sp-nav__item').forEach((x) => x.removeAttribute('aria-current')); b.setAttribute('aria-current', 'page'); })));
  root.querySelectorAll('[data-snack]').forEach((b) => b.addEventListener('click', () => toast(b.dataset.snack, b.dataset.action)));
  wireDialLab(root);
  root.querySelectorAll('[data-dialog]').forEach((b) => b.addEventListener('click', () => {
    const d = document.getElementById(b.dataset.dialog);
    if (d && typeof d.showModal === 'function') d.showModal();
  }));
  root.querySelectorAll('.app-frame').forEach(async (frame) => {
    // The Flutter app ships only with full builds (tools/build-site.mjs).
    let ok = false;
    try { ok = (await fetch('app/flutter_bootstrap.js', { method: 'HEAD' })).ok; } catch { ok = false; }
    if (!ok) {
      frame.outerHTML = `<div class="sp-card sp-hint"><span class="sp-icon">info</span><div><div class="sp-text-row-title">The gallery app isn't in this copy of the site</div><div class="sp-text-body">Build the site with <code>node tools/build-site.mjs</code> to include it, or run <code>flutter run -d chrome</code> in <code>packages/flutter/sticker_pop/example</code>.</div></div></div>`;
    }
  });
  root.querySelectorAll('dialog [data-close]').forEach((b) => b.addEventListener('click', () => b.closest('dialog').close()));
}

let toastTimer;
function toast(message, action) {
  document.querySelector('.toast-host')?.remove();
  const host = document.createElement('div');
  host.className = 'toast-host';
  host.setAttribute('role', 'status');
  host.innerHTML = `<div class="sp-snackbar">${esc(message)}${action ? `<button>${esc(action)}</button>` : ''}</div>`;
  document.body.append(host);
  host.querySelector('button')?.addEventListener('click', () => host.remove());
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => host.remove(), action ? tokens.motion.snackbarWithAction : tokens.motion.snackbar);
}

function renderNav(path) {
  const link = (href, label) => `<a href="#${href}" ${path === href ? 'aria-current="page"' : ''}>${esc(label)}</a>`;
  nav.innerHTML = `
    ${link('', 'Overview')}
    ${link('install', 'Install')}
    <h2>Foundations</h2>
    ${foundationPages.map((p) => link(p.id, p.title)).join('')}
    <h2>Guidelines</h2>
    ${guidePages.map((g) => link(g.id, g.title)).join('')}
    ${groups.map((g) => `<h2>${esc(g)}</h2>${components.filter((c) => c.group === g).map((c) => link(`c-${c.id}`, c.name)).join('')}`).join('')}
    <h2>Examples</h2>
    ${link('home', 'Home screen')}
    ${link('app', 'Gallery apps')}
  `;
}

function componentPage(c) {
  const i = components.indexOf(c);
  const prev = components[i - 1];
  const next = components[i + 1];
  return `<div class="page">
    <span class="sp-badge sp-fill-lilac" style="justify-self:start">${esc(c.group)}</span>
    <h1>${esc(c.name)}</h1>
    <p class="lede">${c.summary}</p>
    <h2>States</h2>
    <div class="state-grid">${c.states.map((s) => `<div class="state${s.wide ? ' state--wide' : ''}"><span class="state__label">${esc(s.label)}</span><div class="state__body">${s.html}</div></div>`).join('')}</div>
    ${c.extra ?? ''}
    <h2>Usage</h2>
    ${codeBlock(c.code)}
    <h2>Spec</h2>
    <div class="table-wrap"><table><tbody>${c.spec.map(([k, v]) => `<tr><th style="width:34%">${esc(k)}</th><td>${v}</td></tr>`).join('')}</tbody></table></div>
    ${c.rules?.length ? `<h2>Guidelines</h2><ul>${c.rules.map((r) => `<li>${r}</li>`).join('')}</ul>` : ''}
    ${c.a11y ? `<h2>Accessibility</h2><p>${c.a11y}</p>` : ''}
    <p class="sp-text-caption">Available in: ${c.platforms.join(' · ')}</p>
    <div class="pager">
      ${prev ? `<a class="sp-card tile-link" href="#c-${prev.id}"><span class="sp-text-caption">Previous</span><b>${esc(prev.name)}</b></a>` : '<span></span>'}
      ${next ? `<a class="sp-card tile-link" style="text-align:right" href="#c-${next.id}"><span class="sp-text-caption">Next</span><b>${esc(next.name)}</b></a>` : ''}
    </div>
  </div>`;
}

const ctx = { esc, kebab, tokens, codeBlock, contrast, components, icons };
const allPages = [...otherPages, ...foundationPages, ...guidePages];

const menuBtn = document.querySelector('.menu-btn');

function route() {
  const path = location.hash.replace(/^#\/?/, '').replace(/^components\//, 'c-');
  let html;
  let title = 'Sticker Pop';
  if (path.startsWith('c-')) {
    const c = components.find((x) => x.id === path.slice(2));
    if (c) { html = componentPage(c); title = `${c.name} · Sticker Pop`; }
  } else {
    const p = allPages.find((x) => x.id === path);
    if (p) { html = `<div class="page"${p.wide ? ' style="max-width:none"' : ''}>${p.render(ctx)}</div>`; if (p.title) title = `${p.title} · Sticker Pop`; }
  }
  if (!html) html = '<div class="page"><h1>Page not found</h1><p class="lede">That page doesn\'t exist. <a href="#">Go to the overview</a>.</p></div>';
  main.innerHTML = html + `<footer class="site-footer sp-text-caption">Sticker Pop v${VERSION} · MIT licence · Bricolage Grotesque under the SIL OFL · <a href="https://github.com/stupidly-logical/sticker-pop">GitHub</a></footer>`;
  document.title = title;
  renderNav(path);
  wireCode(main);
  wireDemos(main);
  setMenu(false);
  window.scrollTo(0, 0);
  main.focus({ preventScroll: true });
}

// Phone menu: the button opens and closes it, Escape closes it and returns
// focus to the button, and the page behind doesn't scroll while it's open.
function setMenu(open) {
  nav.classList.toggle('is-open', open);
  document.body.classList.toggle('nav-open', open);
  menuBtn.setAttribute('aria-expanded', String(open));
}
menuBtn.addEventListener('click', () => setMenu(!nav.classList.contains('is-open')));
document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape' && nav.classList.contains('is-open')) {
    setMenu(false);
    menuBtn.focus();
  }
});
// Rotating to a wide screen shows the sidebar again: don't leave the page locked.
matchMedia('(min-width: 861px)').addEventListener('change', (e) => { if (e.matches) setMenu(false); });
window.addEventListener('hashchange', route);
route();
