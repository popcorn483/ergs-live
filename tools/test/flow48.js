// Coaches: sort the list and filter by role (12 December 2026). Squads' own find box and filters are in flow35.
// usage: STUB3=1 node flow48.js
const { chromium } = require('playwright'); const { open } = require('./real.js');
let fails = 0; const ok = (c, m) => { console.log((c ? '  ok   ' : '  FAIL ') + m); if (!c) fails++; };
(async () => { const b = await chromium.launch(); const p = await open(b, 'admin', {ctx:await b.newContext({viewport:{width:1200, height:900}})}); await p.addInitScript(() => localStorage.setItem('ergs.pwNo', '1')); await p.goto('http://app.test/app/'); await p.waitForTimeout(7000);
  await p.evaluate(() => window.__int.go('people')); await p.waitForTimeout(4000);
  await p.evaluate(() => { const t = [...document.querySelectorAll('button')].find(b => /^Coaches\s*\d+$/i.test(b.textContent.trim()) && b.offsetParent); t && t.click(); }); await p.waitForTimeout(2500);
  const names = () => p.evaluate(() => [...document.querySelectorAll('#coSec tr.pa-r')].filter(r => !r.hidden).map(r => r.querySelector('.pa-name b').textContent + '/' + r.querySelector('[data-cos]').selectedOptions[0].textContent));
  const base = await names(), nm = a => a.map(x => x.split('/')[0]), rl = a => a.map(x => x.split('/')[1]);
  const c = await p.evaluate(() => ({sort:[...document.querySelectorAll('#afSort option')].map(o => o.textContent).join(), role:!!document.querySelector('#afRole').offsetParent && !!document.querySelector('#afSort').offsetParent, th:[...document.querySelectorAll('#coSec th.af-sortable')].map(t => t.textContent).join()}));
  ok(c.role && c.sort === 'Sort: As added,Sort: Name,Sort: Role,Sort: Last opened' && c.th === 'Coach,Role,Last opened', 'the Coaches bar has a Sort box and an “Any role” box, and the Coach, Role and Last opened headings can be pressed');
  await p.selectOption('#afSort', 'role'); await p.waitForTimeout(500); const byR = rl(await names());
  ok(byR.length === base.length && byR[0] === 'Full access' && byR.indexOf('All squads') > byR.lastIndexOf('Full access') && byR.every((x, i) => !i || byR.indexOf(x) <= i), 'Sort by role groups them: ' + [...new Set(byR)].join(', '));
  await p.evaluate(() => document.querySelector('#coSec th.pa-n').click()); await p.waitForTimeout(500); const byN = nm(await names());
  ok(byN.every((x, i) => !i || byN[i - 1].toLowerCase().localeCompare(x.toLowerCase()) <= 0) && await p.$eval('#afSort', e => e.value) === 'name' && await p.evaluate(() => document.querySelector('#coSec th.pa-n').getAttribute('aria-sort')) === 'ascending', 'pressing the Coach heading sorts by name, and the Sort box follows');
  await p.selectOption('#afSort', 'seen'); await p.waitForTimeout(500);
  ok(nm(await names())[0] === 'Admin', 'Last opened puts the most recent first (' + nm(await names())[0] + ')');
  await p.selectOption('#afRole', 'admin'); await p.waitForTimeout(500); const f = await names();
  ok(f.length > 0 && f.length < base.length && rl(f).every(x => x === 'Full access') && new RegExp('^Showing ' + f.length + ' of ' + base.length + '$').test(await p.$eval('#afN', e => e.textContent)), '“Any role” narrows the list to one role (Full access: ' + f.length + ' of ' + base.length + ')');
  await p.click('#afClear'); await p.waitForTimeout(500);
  ok((await names()).length === base.length && await p.$eval('#afRole', e => e.value) === '', 'Clear brings everyone back');
  await p.selectOption('#afSort', ''); await p.waitForTimeout(500);
  ok(JSON.stringify(await names()) === JSON.stringify(base) && await p.evaluate(() => localStorage.getItem('ergs.afSort')) === '', '“As added” puts the list back as it was; nothing about the coaches is changed by sorting');
  console.log(fails ? fails + ' FAILED' : 'all passed'); await b.close(); process.exit(fails ? 1 : 0); })();
