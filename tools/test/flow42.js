// One crest per school, whichever way its name is written: "Friends" and "Friends School Lisburn" (2 December 2026)
// usage: STUB3=1 node flow42.js
const { chromium } = require('playwright'); const { open } = require('./real.js');
const lv = (p, fn, arg) => p.evaluate(src => window.__lv(src), '(' + fn.toString() + ')(' + JSON.stringify(arg === undefined ? null : arg) + ')');
let fails = 0; const ok = (c, m) => { console.log((c ? '  ok   ' : '  FAIL ') + m); if (!c) fails++; };
const PIX = 'data:image/webp;base64,UklGRhoAAABXRUJQVlA4TA0AAAAvAAAAEAcQERGIiP4HAA==';
(async () => { const b = await chromium.launch();
  { const p = await open(b, 'coach', {ctx:await b.newContext({viewport:{width:390, height:800}})}); await p.addInitScript(() => { try { sessionStorage.setItem('ergs.liveOK', '1'); } catch(e){} }); await p.goto('http://app.test/?live'); await p.waitForTimeout(5000);
    const r = await lv(p, async PIX => { const day = new Date(Date.now() + 5*864e5).toISOString().slice(0, 10);
      await save(d => { d.schools = d.schools || {}; Object.keys(d.schools).forEach(k => { if (/friends|wallace|royal school/.test(k)) delete d.schools[k]; });
        d.schools['friends'] = {name:'Friends', crest:PIX, color:'#0a5c36'};                                   // the crest was saved under the short name
        d.schools[schoolKey('Friends School Lisburn')] = {name:'Friends School Lisburn'};                      // and typing the long name in a fixture made an empty entry
        d.schools[schoolKey('Royal School Dungannon')] = {name:'Royal School Dungannon', crest:PIX + '#rsd'};
        d.matches = d.matches.filter(m => m.id !== 'fx1'); d.matches.push({id:'fx1', team:'1XV', home:'ERGS', away:'Friends School Lisburn', status:'pre', date:day, time:'10:30', code:'union', events:[]}); }, 'fx1');
      const has = n => { const s = school(n); return s && s.crest ? (s.crest === PIX ? 'friends' : 'other') : 'none'; };
      return {names:['Friends', 'Friends School Lisburn', 'Friends’ School Lisburn', "Friends' School, Lisburn", 'friends school', 'Friends School Lisburn 2nd XV', 'FRIENDS'].map(n => n + '=' + has(n)), colour:school('Friends School Lisburn').color, kept:school('Friends School Lisburn').name,
        rsd:has('Royal School Dungannon'), rsa:has('Royal School Armagh'), royal:has('Royal School'), wallace:has('Wallace High School'), html:crest('Friends School Lisburn').includes('<img')}; }, PIX);
    ok(r.names.every(x => /=friends$/.test(x)), 'ERGS Live: every way of writing Friends gets the one crest: ' + r.names.map(x => x.split('=')[0]).join(' · '));
    ok(r.html && r.colour === '#0a5c36' && r.kept === 'Friends School Lisburn', '…including the fixture typed as “Friends School Lisburn”, whose own entry had no crest; it takes the crest and colour and keeps its own name');
    ok(r.rsd === 'other' && r.rsa === 'none' && r.royal === 'none' && r.wallace === 'none', 'other schools are not mixed up: Dungannon keeps its own crest, and Armagh, “Royal School” and Wallace get none');
    await lv(p, () => { V.open = null; render(); }); await p.waitForTimeout(1200); await p.evaluate(() => { const b = [...document.querySelectorAll('button')].find(b => b.textContent.trim() === 'Fixtures'); if (b) b.click(); }); await p.waitForTimeout(1500);
    const fx = await p.evaluate(() => { const hit = [...document.querySelectorAll('#view *')].filter(e => /Friends/.test(e.textContent) && e.querySelector('.crest') && e.textContent.length < 300); if (!hit.length) return null; const el = hit[hit.length - 1], cs = [...el.querySelectorAll('.crest')]; return {tag:el.tagName + '.' + String(el.className).slice(0, 24), n:cs.length, img:cs.filter(c => c.querySelector('img')).length, ini:cs.filter(c => c.classList.contains('ini')).length}; });
    ok(fx && fx.img >= 1 && fx.ini === 0, 'in the fixtures list the ERGS v Friends School Lisburn fixture shows crests, not initials (' + (fx ? fx.img + ' pictures, ' + fx.ini + ' initials' : 'row not found') + ')');
    await lv(p, () => save(d => { delete d.schools['friends']; delete d.schools[schoolKey('Friends School Lisburn')]; d.matches = d.matches.filter(m => m.id !== 'fx1'); }));
    ok(!p.errs.length, 'ERGS Live: no page errors ' + p.errs.join(' | ')); await p.close(); }
  { const p = await open(b, 'coach', {ctx:await b.newContext({viewport:{width:390, height:800}})}); await p.addInitScript(() => localStorage.setItem('ergs.pwNo', '1')); await p.goto('http://app.test/app/'); await p.waitForTimeout(5000);
    const r = await p.evaluate(PIX => { const C = window.__int.Cloud, keep = C.schools; C.schools = [{id:'a', name:'Friends', crest:PIX, color:'#0a5c36'}, {id:'b', name:'Friends School Lisburn'}, {id:'c', name:'Royal School Dungannon', crest:PIX + '#rsd'}, {id:'d', name:'Methody', crest:PIX + '#mcb'}];
      const has = n => { const s = window.__ev('schoolFor')(n); return s && s.crest ? (s.crest === PIX ? 'friends' : s.crest.endsWith('#mcb') ? 'mcb' : 'other') : 'none'; };
      const out = {names:['Friends', 'Friends School Lisburn', 'Friends’ School Lisburn', 'Friends School', 'Friends School Lisburn 2nd XV'].map(n => n + '=' + has(n)), rsd:has('Royal School Dungannon'), rsa:has('Royal School Armagh'), wallace:has('Wallace High School'), mcb:has('Methodist College Belfast'), ours:!!window.__ev('schoolFor')('ERGS 1st XV').ours}; C.schools = keep; return out; }, PIX);
    ok(r.names.every(x => /=friends$/.test(x)), 'team app: every way of writing Friends gets the one crest: ' + r.names.map(x => x.split('=')[0]).join(' · '));
    ok(r.rsd === 'other' && r.rsa === 'none' && r.wallace === 'none' && r.mcb === 'mcb' && r.ours, 'team app: other schools are not mixed up, a nickname still finds its school (Methody), and ERGS is still ERGS');
    ok(!p.errs.filter(x => !/reading 'set'|sandboxed/.test(x)).length, 'team app: no page errors'); await p.close(); }
  await b.close(); console.log(fails ? fails + ' FAILED' : 'all passed'); process.exit(fails ? 1 : 0); })();
