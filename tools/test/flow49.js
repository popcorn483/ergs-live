// Rugby terms: the long list, with groups, plain definitions and a few new animations (12 December 2026)
// usage: STUB3=1 node flow49.js
const { chromium } = require('playwright'); const { open } = require('./real.js');
let fails = 0; const ok = (c, m) => { console.log((c ? '  ok   ' : '  FAIL ') + m); if (!c) fails++; };
(async () => { const b = await chromium.launch(); const p = await open(b, 'player', {ctx:await b.newContext({viewport:{width:400, height:860}})}); const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.goto('http://app.test/app/'); await p.waitForTimeout(7000); await p.evaluate(() => window.__int.go('terms')); await p.waitForTimeout(3000);
  const vis = () => p.evaluate(() => [...document.querySelectorAll('#tmGrid .term')].filter(e => !e.hidden).map(e => ({t:e.querySelector('h3').textContent, g:e.querySelector('.term-g').textContent, pic:!!e.querySelector('canvas'), d:e.querySelector('p').textContent.length})));
  const all = await vis(), titles = all.map(x => x.t);
  ok(all.length >= 125 && new Set(titles).size === titles.length && all.every(x => x.d > 40), all.length + ' terms, none twice, each with an explanation');
  ok(['Truck and trailer', 'Hard line', 'Unders line', 'Overs line', 'Fold', 'Line speed', 'Front-foot ball', 'Caterpillar ruck', 'Crouch, bind, set', 'Use it', 'Tight five', 'Contestable kick'].every(t => titles.includes(t)), 'it has truck and trailer, hard line, unders and overs, fold, line speed, front-foot ball, caterpillar ruck and the rest');
  const tt = all.find(x => x.t === 'Truck and trailer'), plain = all.filter(x => !x.pic).length;
  ok(tt && tt.pic && tt.g === 'Laws & referee' && plain >= 55 && all.filter(x => x.pic).length >= 70, 'truck and trailer has its own animation; ' + plain + ' of the new terms are plain definitions');
  const groups = await p.$$eval('#tmGroups button', e => e.map(x => x.textContent.replace(/\s+/g, ' ').trim()));
  ok(groups.length === 8 && /^All \d+$/.test(groups[0]) && groups.slice(1).map(x => x.replace(/ \d+$/, '')).join() === 'Attack,Defence,Breakdown,Set piece,Kicking,Laws & referee,Positions' && groups.every(x => +x.match(/\d+$/)[0] > 0), 'the terms are in groups you can pick: ' + groups.join(', '));
  await p.click('#tmGroups [data-tmg="Defence"]'); await p.waitForTimeout(300); const d = await vis();
  ok(d.length > 10 && d.every(x => x.g === 'Defence') && d.some(x => x.t === 'Drift defence') && d.some(x => x.t === 'Line speed') && new RegExp('^' + d.length + ' of ' + all.length + ' terms$').test(await p.$eval('#tmCount', e => e.textContent)), 'picking Defence shows the ' + d.length + ' defence terms, old and new');
  await p.click('#tmGroups [data-tmg=""]'); await p.fill('#tmQ', 'truck'); await p.waitForTimeout(300); const s = await vis();
  ok(s.length === 2 && s.map(x => x.t).sort().join() === 'Truck and trailer,Truck it up', 'searching “truck” finds Truck and trailer and Truck it up');
  await p.fill('#tmQ', 'bodyguard'); await p.waitForTimeout(300);
  ok((await vis()).some(x => x.t === 'A, B, C defenders'), 'a term is found by its other names too (“bodyguard”)');
  await p.fill('#tmQ', ''); await p.waitForTimeout(300);
  // the new animation runs
  const an = await p.evaluate(() => window.__ev(`(() => { const c = TERM_CARDS.find(x => x.term.t === 'Truck and trailer'), p = c.term.p; return JSON.stringify({frames:p.frames.length, caps:p.frames.map(f => f.caption || '').filter(Boolean), tot:totalTime(p)}); })()`));
  const A = JSON.parse(an); ok(A.frames === 4 && A.tot > 2.5 && /obstruction/i.test(A.caps[A.caps.length - 1]), 'the truck and trailer animation plays in three steps and ends “' + A.caps[A.caps.length - 1] + '”');
  ok(await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1), 'nothing runs off the side of a phone');
  ok(!errs.filter(x => !/reading 'set'|sandboxed/.test(x)).length, 'no page errors ' + errs.join(' | '));
  await p.evaluate(() => { document.querySelector('#tmQ').value = 'truck and'; document.querySelector('#tmQ').dispatchEvent(new Event('input')); scrollTo(0, 0); }); await p.waitForTimeout(2600); await p.screenshot({path:'/tmp/rugby-terms.png'});
  console.log(fails ? fails + ' FAILED' : 'all passed'); await b.close(); process.exit(fails ? 1 : 0); })();
