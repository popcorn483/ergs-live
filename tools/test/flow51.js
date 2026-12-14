// Fixtures graphic: downloading or posting it makes ERGS Live match the graphic (14 December 2026)
// usage: STUB3=1 node flow51.js
const { chromium } = require('playwright'); const { open } = require('./real.js');
let fails = 0; const ok = (c, m) => { console.log((c ? '  ok   ' : '  FAIL ') + m); if (!c) fails++; };
const ev = (p, src) => p.evaluate(s => window.__ev(s), src);
(async () => { const b = await chromium.launch(); const p = await open(b, 'admin', {ctx:await b.newContext({viewport:{width:1100, height:900}})}); const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.addInitScript(() => localStorage.setItem('ergs.pwNo', '1')); await p.goto('http://app.test/app/'); await p.waitForTimeout(7000);
  const day = new Date(Date.now() + 6*864e5).toISOString().slice(0, 10);
  // one fixture picked from ERGS Live and then edited on the graphic; two typed by hand, one of which is already on ERGS Live
  await ev(p, `(async () => { const day = ${JSON.stringify(day)}; await Cloud.set('matches/pvA', {home:'ERGS', away:'Friends', us:'H', team:'1XV', status:'pre', ko:day + 'T10:30', venue:'Castle Lane', comp:'', events:[], updated:Date.now()});
    await Cloud.set('matches/pvB', {home:'ERGS', away:'Wallace High School', us:'H', team:'U14', status:'pre', ko:day + 'T11:00', venue:'', comp:'', events:[], updated:Date.now()}); await new Promise(r => setTimeout(r, 700));
    sheet.kind = 'fixtures'; sheet.fixAuto = false; sheet.fixPick = ['pvA']; sheet.fxOrder = []; sheet.fxHi = {}; sheet.fxBadge = {}; sheet.fxEdit = {'m:pvA':{opp:'Friends School Lisburn 2nd XV', ha:'A', venue:'Lisburn', time:'11:15', timeSet:true}};
    sheet.fixtures = day + ' | 2XV | Touring Side | H | 14:00\\n' + day + ' | U14 | Wallace HS | A | 11:00'; sheet.fxBadge['t:' + day + '|2XV|Touring Side|H|14:00'] = 'TOUR MATCH'; })()`);
  const pre = JSON.parse(await ev(p, "JSON.stringify({pend:fxgPending().map(x => Object.keys(x.ch).sort().join()), typed:fxgTypedNew().map(x => x.r.opp + ':' + (x.hit ? x.hit.id : 'new')), n:Cloud.matches.length})"));
  ok(pre.pend.join('|') === 'ha,opp,time,venue' && pre.typed.slice().sort().join('|') === 'Touring Side:new|Wallace HS:pvB', 'before downloading it knows what differs: the edited fixture (' + pre.pend[0] + '), one typed fixture to add and one that is already on ERGS Live');
  await ev(p, "fxgPushLive()"); await p.waitForTimeout(3500);
  const r = JSON.parse(await ev(p, `JSON.stringify((() => { const a = Cloud.matches.find(x => x.id === 'pvA'), t = Cloud.matches.filter(x => /Touring Side/.test(x.home + x.away)), w = Cloud.matches.filter(x => /Wallace/.test(x.home + x.away));
    return {a:[a.home, a.away, a.us, a.venue, a.ko.slice(11, 16), a.team].join('|'), t:t.map(x => [x.home, x.away, x.us, x.team, x.ko, x.koTbc, x.status].join('|')), tid:(t[0] || {}).id, w:w.length, n:Cloud.matches.length, left:sheet.fixtures, pick:sheet.fixPick, edit:Object.keys(sheet.fxEdit || {}), badge:sheet.fxBadge, rows:fxgRows().map(x => x.key.slice(0, 2) + x.opp)}; })())`));
  ok(r.a === 'Friends School Lisburn 2nd XV|ERGS|A|Lisburn|11:15|1XV', 'the edited fixture is changed on ERGS Live: opponent, away, venue and kick-off (' + r.a + ')');
  ok(r.t.length === 1 && r.t[0] === 'ERGS|Touring Side|H|2XV|' + day + 'T14:00|false|pre' && r.n === pre.n + 1, 'the typed fixture is added to ERGS Live as a fixture (' + r.t[0] + ')');
  ok(r.w === 1, 'the typed fixture that was already on ERGS Live is not added twice');
  ok(r.left.trim() === '' && r.pick.includes(r.tid) && r.pick.includes('pvB') && r.pick.includes('pvA') && r.rows.length === 3 && r.rows.every(x => x.startsWith('m:')) && r.badge['m:' + r.tid] === 'TOUR MATCH' && !r.edit.length, 'on the graphic the typed lines are swapped for the ERGS Live fixtures, keeping the badge, and nothing is left waiting');
  const ban = await p.evaluate(() => (document.querySelector('#fxgLive') || {textContent:''}).textContent.replace(/\s+/g, ' ').trim());
  ok(/ERGS Live updated/.test(ban) && /1 fixture now shows the same details/.test(ban) && /1 fixture typed here was added to ERGS Live/.test(ban) && /1 typed fixture was already there/.test(ban), 'it says what it did: “' + ban + '”');
  await ev(p, "FXG_PUSH_AT = 0; fxgPushLive()"); await p.waitForTimeout(1500);
  ok(JSON.parse(await ev(p, "JSON.stringify(Cloud.matches.length)")) === r.n, 'downloading again adds nothing more');
  ok(!errs.filter(x => !/reading 'set'|sandboxed/.test(x)).length, 'no page errors ' + errs.join(' | '));
  console.log(fails ? fails + ' FAILED' : 'all passed'); await b.close(); process.exit(fails ? 1 : 0); })();
