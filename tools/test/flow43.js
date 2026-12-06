// Squads: merge players who are in the list more than once (6 December 2026)
// usage: STUB3=1 node flow43.js
const { chromium } = require('playwright'); const { open } = require('./real.js');
let fails = 0; const ok = (c, m) => { console.log((c ? '  ok   ' : '  FAIL ') + m); if (!c) fails++; };
const ev = (p, src) => p.evaluate(s => window.__ev(s), src);
(async () => { const b = await chromium.launch(); const p = await open(b, 'admin', {ctx:await b.newContext({viewport:{width:400, height:860}})}); const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.addInitScript(() => localStorage.setItem('ergs.pwNo', '1')); await p.goto('http://app.test/app/'); await p.waitForTimeout(7000);
  // Sam Smith (U14, signs in as sam@example.com) is in the list twice, the second entry with a position and its own login; a Medallion is in twice; and "Samuel Smith" is a different spelling
  const seed = await ev(p, `(async () => { const g0 = mgGroups().filter(g => g.kind === 'same'), cur = Cloud.docs['team/roster'], rows = clone(cur.players), sam = rows.find(x => x.id === 'r1'), med = rows.find(x => sqNorm(x.t) === 'MEDS' && x.id !== 'r1');
    rows.push({id:'dupA', f:'Sam', l:'Smith', t:sam.t, photo:'', pos:'7'}, {id:'dupB', f:med.f, l:med.l, t:med.t, photo:'', pos:''}, {id:'dupC', f:'Samuel', l:'Smith', t:sam.t, photo:'', pos:''});
    await Cloud.set('team/roster', Object.assign({}, cur, {players:rows, accSeen:(cur.accSeen || []).concat(['sam2@example.com'])})); await ERGS_AUTH.setAccess('players', 'sam2@example.com', {name:'Sam Smith', team:'U14', rid:'dupA', added:Date.now()}); LG.at = 0;
    return {n:rows.length, med:med.f + ' ' + med.l, samPos:sam.pos || '', g0:g0.length, x0:g0.reduce((n, g) => n + g.list.length - 1, 0)}; })()`);
  await ev(p, "SQ.rows = null; SQ.team = '*'"); await p.evaluate(() => window.__int.go('squads')); await p.waitForTimeout(3500);
  const bar = await p.evaluate(() => { const e = document.querySelector('#sqDupBar'); return e && e.offsetParent ? e.textContent.replace(/\s+/g, ' ').trim() : ''; });
  const N = seed.g0 + 2; console.log('  (the stand-in list already had ' + seed.g0 + ' repeated name(s) of its own)', await p.evaluate(() => { const m = document.querySelector('#tagModal'); return m && !m.hidden ? 'open box: ' + m.textContent.slice(0, 80) : ''; }));
  ok(new RegExp('^' + N + ' names are in a squad more than once\\. ?Merge$').test(bar), 'Squads says so above the list: “' + bar + '”');
  ok(await p.evaluate(() => { const b = document.querySelector('#sqMerge'); return !!b && !!b.offsetParent && b.textContent === 'Merge players'; }), 'and there is a “Merge players” button beside “Add emails”');
  await p.evaluate(() => document.querySelector('#tagModal').hidden = true); await p.evaluate(() => document.querySelector('#sqDupBar').scrollIntoView({block:'start'})); await p.evaluate(() => scrollBy(0, -70)); await p.screenshot({path:'/tmp/mg-bar.png'});
  await p.evaluate(() => document.querySelector('#sqDupGo').click()); await p.waitForTimeout(1200);
  const dlg = await p.evaluate(() => [...document.querySelectorAll('#tagModal .mg-g')].map(g => ({kind:g.className.replace('mg-g ', ''), name:g.querySelector('legend').firstChild.textContent, opts:[...g.querySelectorAll('.mg-o')].map(o => (o.querySelector('input').checked ? '*' : '') + o.querySelector('small').textContent), btn:g.querySelector('[data-mgdo]').textContent})));
  const gs = dlg.find(g => g.kind === 'same' && g.name === 'Sam Smith'), gm = dlg.find(g => g.kind === 'same' && g.name === seed.med), gy = dlg.find(g => g.kind === 'maybe' && g.name === 'Smith'), gx = dlg.filter(g => g.kind === 'cross');
  ok(dlg.filter(g => g.kind === 'same').length === N && gs && gm && gy && gs.btn === 'Merge these 2', 'the list shows each repeated name (Sam Smith, ' + seed.med + ') and, apart, a possible match spelt differently (Sam and Samuel Smith)');
  ok(!dlg.some(g => g.kind === 'maybe' && g.name === 'Clarke') && gx.every(g => g.btn === 'Same player: merge'), 'Ben and Beth Clarke are not offered as a match; a name in two different squads (' + gx.map(g => g.name).join() + ') is shown but left for you to decide');
  ok(gs && gs.opts.length === 2 && gs.opts.every(o => /signs in as sam2?@example\.com/.test(o)) && gs.opts.some(o => /No\. 7/.test(o)) && gs.opts.filter(o => o[0] === '*').length === 1, 'each entry says its squad, position and sign-in, and one is already picked to keep: ' + (gs ? gs.opts.join(' | ') : ''));
  await p.screenshot({path:'/tmp/mg-dlg.png'});
  ok(await p.$('#mgAll') && new RegExp('Merge all ' + N + ' repeated names').test(await p.$eval('#mgAll', e => e.textContent)), '“Merge all ' + N + ' repeated names” does them in one press (possible matches are left for you to decide)');
  await p.evaluate(() => document.querySelector('#mgAll').click()); await p.waitForTimeout(6000);
  const after = await ev(p, `(async () => { const rows = roster(), sams = rows.filter(x => normName(x.f + ' ' + x.l) === 'sam smith'), acc = await ERGS_AUTH.listFull('players'), a1 = acc.find(x => x.id === 'sam@example.com'), a2 = await ERGS_AUTH.getOne('players', 'sam2@example.com');
    return {n:rows.length, sams:sams.length, pos:sams[0] && sams[0].pos, id:sams[0] && sams[0].id, meds:rows.filter(x => normName(x.f + ' ' + x.l) === normName(${JSON.stringify(seed.med)})).length, rid1:a1 && a1.rid, rid2:a2 && a2.rid, ali1:a1 && a1.aliasOf || '', ali2:a2 && a2.aliasOf || ''}; })()`);
  ok(after.n === seed.n - 2 - seed.x0 && after.sams === 1 && after.meds === 1, 'after merging, each name is in the list once (' + seed.n + ' entries became ' + after.n + ')');
  ok(String(after.pos) === (seed.samPos || '7'), 'the kept entry took what the other had and it lacked (position ' + after.pos + ')');
  ok(!after.ali1 && after.ali2 === 'sam@example.com' && after.rid1 === after.id, 'the two logins became one player with two emails, pointing at the kept entry');
  const left = await p.evaluate(() => ({bar:!!(document.querySelector('#sqDupBar') || {}).offsetParent, dlg:[...document.querySelectorAll('#tagModal:not([hidden]) .mg-g')].map(g => g.className)}));
  ok(!left.bar && left.dlg.length >= 1 && left.dlg.every(c => /maybe|cross/.test(c)), 'the warning above the list has gone; the possible match is still offered');
  await p.evaluate(() => document.querySelector('#tagModal [data-tclose]').click()); await p.waitForTimeout(300);
  // by hand: open Samuel Smith and merge him with Sam Smith
  await p.evaluate(() => { const r = [...document.querySelectorAll('#sqList .sq-row')].find(x => x.dataset.id === 'dupC'); r.scrollIntoView({block:'center'}); r.querySelector('.sq-sum').click(); }); await p.waitForTimeout(500);
  ok(await p.evaluate(() => { const r = document.querySelector('#sqList .sq-row[data-id="dupC"]'), b = r && r.querySelector('.sq-mg'); return !!b && !!b.offsetParent && [...document.querySelectorAll('#sqList .sq-row:not(.editing) .sq-mg')].every(x => !x.offsetParent); }), 'an opened player has “Merge with…”; closed rows do not show it');
  await p.evaluate(() => document.querySelector('#sqList .sq-row[data-id="dupC"] .sq-mg').click()); await p.waitForTimeout(500);
  await p.fill('#mgQ', 'sam smith'); await p.waitForTimeout(200);
  const picks = await p.$$eval('#tagModal [data-mgp]', e => e.filter(x => !x.hidden).map(x => x.querySelector('b').textContent));
  ok(picks.length === 1 && picks[0] === 'Sam Smith', 'it lists the other players, with a search (“sam smith” leaves ' + picks.join() + ')');
  await p.evaluate(() => [...document.querySelectorAll('#tagModal [data-mgp]')].find(x => !x.hidden).click()); await p.waitForTimeout(400);
  ok(/Merge Sam Smith into Samuel Smith\?/.test(await p.$eval('#askH', e => e.textContent)), 'it asks first: “' + await p.$eval('#askH', e => e.textContent) + '”');
  await p.click('#askGo'); await p.waitForTimeout(4000);
  const fin = await ev(p, `(async () => { const rows = roster(), acc = await ERGS_AUTH.listFull('players'); return {smiths:rows.filter(x => /^sam(uel)? smith$/.test(normName(x.f + ' ' + x.l))).map(x => x.f + ' ' + x.l + '#' + x.id + '#' + x.pos), rids:acc.filter(x => /^sam2?@example/.test(x.id)).map(x => x.rid)}; })()`);
  ok(fin.smiths.length === 1 && /^Samuel Smith#dupC#/.test(fin.smiths[0]) && fin.rids.join() === 'dupC', 'one entry is left, under the name that was open, and the sign-in followed it (' + fin.smiths.join() + ')');
  ok(!errs.filter(x => !/reading 'set'|sandboxed/.test(x)).length, 'no page errors ' + errs.join(' | '));
  console.log(fails ? fails + ' FAILED' : 'all passed'); await b.close(); process.exit(fails ? 1 : 0); })();
