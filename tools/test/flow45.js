// Training drills: six headings only, and each squad's drillbook built from the Drill library (10 December 2026)
// usage: STUB3=1 node flow45.js
const { chromium } = require('playwright'); const { open } = require('./real.js');
let fails = 0; const ok = (c, m) => { console.log((c ? '  ok   ' : '  FAIL ') + m); if (!c) fails++; };
const ev = (p, src) => p.evaluate(s => window.__ev(s), src);
const SIX = ['Ball Skills', 'Tackle Technique', 'Ball Carry', 'Breakdown', 'Kicking & Fielding', 'Game Understanding'];
const heads = p => p.evaluate(() => [...document.querySelectorAll('#drList .lib-sec')].filter(e => e.offsetParent).map(e => e.textContent.trim()));
(async () => { const b = await chromium.launch(); const p = await open(b, 'admin', {ctx:await b.newContext({viewport:{width:1100, height:900}})}); const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.addInitScript(() => localStorage.setItem('ergs.pwNo', '1')); await p.goto('http://app.test/app/'); await p.waitForTimeout(7000);
  await p.evaluate(() => window.__int.go('drills')); await p.waitForTimeout(6000);
  await p.selectOption('#bkDTeam', 'U14'); await p.waitForTimeout(1200);
  const tabs = await p.$$eval('#drBookBar .bk2-tabs button b', e => e.map(x => x.textContent));
  ok(tabs.join('|') === 'Under 14 drillbook|Drill library', 'two tabs: “' + tabs.join('” and “') + '”');
  await p.click('#drBookBar [data-bkd="all"]'); await p.waitForTimeout(1500);
  // every drill has one of the six headings, whatever its tags
  const cat = JSON.parse(await ev(p, `(() => { const all = drillList().filter(d => !d.hidden), by = {}; all.forEach(d => { const c = drCat(d); by[c] = (by[c] || 0) + 1; });
    return JSON.stringify({n:all.length, by, t:drCat({tags:['Defence', 'Tackling']}), k:drCat({tags:['Warm-up', 'Kicking']}), r:drCat({tags:['Rucks']}), own:drCat({tags:['Jackal practice']}), none:drCat({tags:['Stretch']}), set:drCat({tags:['Tackling'], cat:'Breakdown'}), bad:drCat({tags:['Tackling'], cat:'Something else'})}); })()`));
  ok(Object.keys(cat.by).every(k => SIX.includes(k)) && Object.values(cat.by).reduce((a, x) => a + x, 0) === cat.n, 'all ' + cat.n + ' drills fall under one of the six headings: ' + SIX.map(k => k + ' ' + (cat.by[k] || 0)).join(', '));
  ok(cat.t === 'Tackle Technique' && cat.k === 'Kicking & Fielding' && cat.r === 'Breakdown' && cat.own === 'Breakdown' && cat.none === 'Game Understanding', 'the heading comes from what the drill trains (Defence + Tackling is Tackle Technique; a coach’s own “Jackal practice” tag is Breakdown)');
  ok(cat.set === 'Breakdown' && cat.bad === 'Tackle Technique', 'a heading picked by a coach wins; anything that is not one of the six is ignored');
  await ev(p, "(() => { const m = document.querySelector('#drList .dr-more button'); let n = 0; while (document.querySelector('#drList .dr-more button') && n++ < 40) document.querySelector('#drList .dr-more button').click(); })()"); await p.waitForTimeout(1500);
  const h = await heads(p);
  ok(h.length >= 5 && h.every(x => SIX.includes(x)) && h.join() === SIX.filter(x => h.includes(x)).join(), 'Drill library: the headings on the page are only the six, in order (' + h.join(', ') + ')');
  const chips = await p.$$eval('#drTagPick [data-dt]', e => e.map(x => x.textContent));
  ok(chips.join() === SIX.join(), 'the filter buttons are the same six headings');
  await p.evaluate(() => document.querySelector('#drTagPick [data-dt="Tackle Technique"]').click()); await p.waitForTimeout(1200);
  const h2 = await heads(p), nT = await p.$$eval('#drList .dr-card', e => e.filter(x => x.offsetParent).length);
  ok(h2.join() === 'Tackle Technique' && nT > 0, 'pressing “Tackle Technique” leaves just that heading (' + nT + ' drills on the page)');
  // add a tackle drill to the Under 14 drillbook
  const name = await p.$eval('#drList .dr-card h3', e => e.textContent.trim());
  await p.evaluate(() => { const c = document.querySelector('#drList .dr-card'); [...c.querySelectorAll('.card-a .btn')].find(b => /\+ Add/.test(b.textContent)).click(); }); await p.waitForTimeout(1500);
  await p.evaluate(() => document.querySelector('#drTagPick [data-dt="Tackle Technique"]').click()); await p.waitForTimeout(600);
  await p.click('#drBookBar [data-bkd="mine"]'); await p.waitForTimeout(1500);
  const mine = await p.evaluate(() => { const out = []; let h = ''; document.querySelectorAll('#drList .lib-sec, #drList .dr-card').forEach(e => { if (!e.offsetParent) return; if (e.classList.contains('lib-sec')) h = e.textContent.trim(); else out.push(h + ': ' + e.querySelector('h3').textContent.trim()); }); return out; });
  ok(mine.length === 2 && mine.some(x => x === 'Tackle Technique: ' + name) && mine.some(x => /^Ball Skills: .*Lane passing/i.test(x)), 'added from the library, it shows in the Under 14 drillbook under its heading (' + mine.join(' | ') + ')');
  // drill details: the heading can be picked
  await ev(p, "drillDetails(null, false)"); await p.waitForTimeout(500);
  const opts = await p.$$eval('#ddCat option', e => e.map(x => x.textContent));
  ok(opts.length === 7 && /^Automatic/.test(opts[0]) && opts.slice(1).join() === SIX.join(), 'Drill details has a Heading box: Automatic, or one of the six');
  await p.evaluate(() => document.querySelector('#tagModal [data-tclose]').click());
  ok(!errs.filter(x => !/reading 'set'|sandboxed/.test(x)).length, 'no page errors ' + errs.join(' | '));
  await p.close();
  // a player sees their squad's drillbook under the same headings
  { const q = await open(b, 'player', {}); await q.goto('http://app.test/app/'); await q.waitForTimeout(7000); await q.evaluate(() => window.__int.go('drills')); await q.waitForTimeout(6000);
    const hp = await heads(q); ok(hp.length >= 1 && hp.every(x => SIX.includes(x)), 'a player’s drills use only the six headings too (' + hp.join(', ') + ')'); await q.close(); }
  console.log(fails ? fails + ' FAILED' : 'all passed'); await b.close(); process.exit(fails ? 1 : 0); })();
