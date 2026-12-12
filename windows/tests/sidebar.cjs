// Generate a self-contained browser fixture without connecting to a desktop client.
'use strict';
const path = require('node:path');
const { installUsageBadge } = require(process.argv[2] ? path.resolve(process.argv[2]) : '../lib/agent.cjs');

console.log(`<!doctype html><meta charset="utf-8">
<style>
  .toolbar, nav { display: flex; align-items: center }
  button { width: 36px; height: 36px }
  nav { flex-direction: column }
</style>
<aside><div class="sidebar-navigation"><div class="toolbar"><button aria-label="用量"></button></div></div></aside>
<script>
(${installUsageBadge})();
const api = window.__codexUsageBadge;
const data = { mode: 'dual', stale: false, updatedAt: Date.now(), rings: [
  { label: '5h', percent: 100, resetText: '17:49', title: '5h' },
  { label: 'weekly', percent: 88, resetText: '12-19', title: 'weekly' }
]};
function check(ok, name) {
  if (!ok) throw Error(name);
}
try {
  api.update(data);
  const badge = document.querySelector('#codex-usage-badge');
  const labels = () => Array.from(badge.querySelectorAll('.usage-reset'), n => n.innerText).join('|');
  check(badge && badge.nextElementSibling === document.querySelector('button'), 'placement');
  check(labels() === '17\\n49|12\\n19', 'stacked reset labels');
  for (const n of badge.querySelectorAll('.usage-reset,.usage-number')) {
    check(n.scrollWidth <= n.clientWidth && n.scrollHeight <= n.clientHeight, 'overflow ' + n.className);
  }
  api.update({...data, updatedAt: Date.now() - 151000});
  check(labels() === '—|—', 'expired data');
  document.querySelector('button').ariaLabel = 'Usage';
  api.update(data);
  check(api.status().placed && api.status().badgeCount === 1 && labels() === '17\\n49|12\\n19', 'recovery');
  document.querySelector('aside').outerHTML = '<nav data-app-navigation-rail><button></button></nav>';
  api.place();
  check(api.status().placed && labels() === '17:49|12-19' &&
    badge.querySelector('.usage-number').innerText === '100%', 'legacy sidebar');
  document.title = 'PASS';
} catch (error) {
  document.title = 'FAIL ' + error.message;
}
</script>`);
