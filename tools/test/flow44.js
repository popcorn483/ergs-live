// Enniskillen RFC is not ERGS: the club keeps its own crest, and ERFC / the long name are renamed to "Enniskillen RFC" (9 December 2026)
// usage: STUB3=1 node flow44.js
const { chromium } = require('playwright'); const { open } = require('./real.js');
const lv = (p, fn, arg) => p.evaluate(src => window.__lv(src), '(' + fn.toString() + ')(' + JSON.stringify(arg === undefined ? null : arg) + ')');
let fails = 0; const ok = (c, m) => { console.log((c ? '  ok   ' : '  FAIL ') + m); if (!c) fails++; };
const PIX = 'data:image/webp;base64,UklGRhoAAABXRUJQVlA4TA0AAAAvAAAAEAcQERGIiP4HAA==';
(async () => { const b = await chromium.launch();
  { const p = await open(b, 'coach', {ctx:await b.newContext({viewport:{width:390, height:800}})}); await p.addInitScript(() => { try { sessionStorage.setItem('ergs.liveOK', '1'); } catch(e){} }); await p.goto('http://app.test/?live'); await p.waitForTimeout(5000);
    const names = await lv(p, () => ({yes:['ERGS', 'ERGS 1XV', 'Enniskillen', 'Enniskillen Royal GS 2nd XV', 'Enniskillen Royal Grammar School'].filter(n => !OUR_RX.test(n)), no:['Enniskillen RFC', 'Enniskillen Rugby Football Club', 'ERFC', 'Enniskillen Rugby Club U14', 'St Michael’s Enniskillen', 'Enniskillen Integrated'].filter(n => OUR_RX.test(n))}));
    ok(!names.yes.length && !names.no.length, 'ERGS Live: “Enniskillen” and “Enniskillen Royal GS 2nd XV” still mean the school; Enniskillen RFC, the long club name and other Enniskillen schools do not ' + JSON.stringify(names));
    await lv(p, async PIX => { const day = new Date(Date.now() + 5*864e5).toISOString().slice(0, 10); ERFC_TRIED = true;
      await save(d => { d.schools = d.schools || {}; Object.keys(d.schools).forEach(k => { if (/erfc|enniskillen/.test(k)) delete d.schools[k]; }); d.schools['erfc'] = {name:'ERFC', crest:PIX, color:'#123456'};
        d.matches = d.matches.filter(m => !/^erf/.test(m.id)); d.matches.push({id:'erf1', team:'2XV', home:'ERGS', away:'ERFC', status:'pre', date:day, time:'10:30', events:[], code:'union'}, {id:'erf2', team:'U14', home:'Enniskillen Rugby Football Club U14', away:'ERGS', us:'A', status:'pre', date:day, time:'11:30', events:[], code:'union'}); }); }, PIX);
    await p.waitForTimeout(1200);
    const pre = await lv(p, PIX => ({crest:crest('Enniskillen Rugby Football Club').includes(PIX), dn:dn('ERFC'), dn2:dn('Enniskillen Rugby Football Club U14')}), PIX);
    ok(pre.crest && pre.dn === 'Enniskillen RFC' && pre.dn2 === 'Enniskillen RFC U14', 'the long club name gets the club’s own crest (saved under ERFC), and both names read “Enniskillen RFC” on screen');
    await lv(p, () => { ERFC_TRIED = false; render(); }); await p.waitForTimeout(2500);
    const r = await lv(p, PIX => { const m1 = DATA.matches.find(m => m.id === 'erf1'), m2 = DATA.matches.find(m => m.id === 'erf2'), sc = DATA.schools[schoolKey('Enniskillen RFC')] || {};
      return {a:m1.away, h:m2.home, us1:usOf(m1), us2:usOf(m2), old:!!DATA.schools['erfc'], name:sc.name, crest:sc.crest === PIX, col:sc.color, ali:sc.aliases, club:crest(m1.away).includes(PIX), ergs:crest(m1.home).includes(PIX), same:crest(m1.home) === crest(m1.away)}; }, PIX);
    ok(r.a === 'Enniskillen RFC' && /^Enniskillen RFC( U14)?$/.test(r.h) && r.us1 === 'H' && r.us2 === 'A', 'opening ERGS Live as a coach renames the stored fixtures once: ' + r.a + ' / ' + r.h + ', and ERGS is still the right side of each');
    ok(!r.old && r.name === 'Enniskillen RFC' && r.crest && r.col === '#123456' && (r.ali || []).includes('ERFC'), 'the school entry is renamed too, keeping its crest and colour and remembering “ERFC”');
    ok(r.club && !r.ergs && !r.same, 'in the fixture the club shows its own crest and ERGS shows the school crest');
    // their team differs from ours: our 2XV against their U16s
    await lv(p, () => matchForm(DATA.matches.find(m => m.id === 'erf1'))); await p.waitForTimeout(600);
    ok(await p.evaluate(() => { const i = document.querySelector('#fOpp'), l = document.querySelector('label[for="fOpp"]'); return !!i && !!i.offsetParent && /Their team/.test(l.textContent) && i.value === ''; }), 'the match form has “Their team (if different)”, empty unless you fill it in');
    await p.fill('#fOpp', 'U16'); await p.evaluate(() => document.querySelector('#fGo').click()); await p.waitForTimeout(2000);
    const o = await lv(p, () => { const m = DATA.matches.find(x => x.id === 'erf1'); V.open = null; V.tab = 'fixtures'; V.flt = null; render(); const row = document.querySelector('[data-open="erf1"] .ri b'); const list = row ? row.textContent : ''; V.open = 'erf1'; V.openAt = Date.now(); render();
      return {t:m.oppTeam, away:m.away, list, sides:[...document.querySelectorAll('.sb .side > b')].map(b => b.textContent), share:matchShareText(m), crestOK:crest(m.away) === crest('Enniskillen RFC')}; });
    ok(o.t === 'U16' && o.away === 'Enniskillen RFC' && o.crestOK, 'it is saved beside the fixture (' + o.t + '); the club’s name, and so its crest and record, are unchanged');
    ok(/v Enniskillen RFC U16$/.test(o.list) && o.sides.join('|') === 'ERGS|Enniskillen RFC U16' && /v Enniskillen RFC U16/.test(o.share), 'the fixture list, the match page and the share text all say “Enniskillen RFC U16” (' + o.list + ')');
    await p.close(); }
  { const p = await open(b, 'admin', {ctx:await b.newContext({viewport:{width:400, height:860}})});
    await p.goto('http://app.test/app/'); await p.waitForTimeout(8000);
    await p.evaluate(PIX => window.__ev(`(async () => { await Cloud.set('matches/erfT', {home:'ERGS', away:'ERFC', team:'1XV', status:'pre', date:new Date(Date.now() + 5*864e5).toISOString().slice(0, 10), events:[], updated:Date.now()}); await Cloud.set('schools/erfc', {name:'ERFC', crest:${JSON.stringify(PIX)}, color:'#123456', aliases:[], updated:Date.now()}); await new Promise(r => setTimeout(r, 800)); await erfcTidy(true); })()`), PIX); await p.waitForTimeout(1500);
    const t = await p.evaluate(PIX => window.__ev(`(() => { const m = Cloud.matches.find(x => x.id === 'erfT') || {}, s = schoolFor('Enniskillen RFC') || {}, e = schoolFor('Enniskillen') || {}, l = schoolFor('Enniskillen Rugby Football Club') || {};
      return {away:m.away, us:m.id ? usOf(m) : '', name:s.name, crest:s.crest === ${JSON.stringify(PIX)}, ours:!!s.ours, eOurs:!!e.ours, lCrest:l.crest === ${JSON.stringify(PIX)}, lOurs:!!l.ours, ali:s.aliases}; })()`), PIX);
    ok(t.away === 'Enniskillen RFC' && t.us === 'H', 'team app: a full access coach opening the app renames the stored fixture to ' + t.away);
    ok(t.name === 'Enniskillen RFC' && t.crest && !t.ours && (t.ali || []).includes('ERFC'), 'the club’s crest entry is renamed and keeps its crest');
    ok(t.eOurs && t.lCrest && !t.lOurs, '“Enniskillen” alone is still ERGS; the long club name gets the club crest, not the school’s');
    // the fixtures graphic takes their team from the fixture, and either name can be edited for the graphic
    const g = await p.evaluate(() => window.__ev(`(async () => { await mPatch('erfT', d => { d.oppTeam = 'U16'; d.team = 'Meds'; d.ko = d.date + 'T10:30'; }); await new Promise(r => setTimeout(r, 600)); const m = Cloud.matches.find(x => x.id === 'erfT'), a = fxOpp(m), key = 'm:erfT';
      sheet.fxEdit = Object.assign({}, sheet.fxEdit, {[key]:{team:'Medallions', opp:'Enniskillen RFC Under 16s'}}); sheet.fixAuto = false; sheet.fixPick = ['erfT']; sheet.fxOrder = []; const r = fxgRows().find(x => x.key === key) || {};
      return {a, team:r.team, opp:r.opp, crest:!!(schoolFor(r.opp || '') || {}).crest, ours:!!(schoolFor(r.opp || '') || {}).ours}; })()`));
    ok(g.a === 'Enniskillen RFC U16', 'fixtures graphic: the opponent reads “' + g.a + '” without typing it again');
    ok(g.team === 'Medallions' && g.opp === 'Enniskillen RFC Under 16s' && g.crest && !g.ours, 'both names can be changed for the graphic (“' + g.team + ' v ' + g.opp + '”), and the club crest still shows');
    await p.close(); }
  console.log(fails ? fails + ' FAILED' : 'all passed'); await b.close(); process.exit(fails ? 1 : 0); })();
