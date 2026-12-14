// Fixtures: upload your own crest for an opponent, kept against the team name (14 December 2026)
// usage: STUB3=1 node flow50.js
const { chromium } = require('playwright'); const { open } = require('./real.js');
const lv = (p, fn, arg) => p.evaluate(src => window.__lv(src), '(' + fn.toString() + ')(' + JSON.stringify(arg === undefined ? null : arg) + ')');
let fails = 0; const ok = (c, m) => { console.log((c ? '  ok   ' : '  FAIL ') + m); if (!c) fails++; };
const ev = (p, src) => p.evaluate(s => window.__ev(s), src);
const PNG = {name:'logo.png', mimeType:'image/png', buffer:Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAIAAABLbSncAAAAFklEQVR4nGP8z8Dwn4EIwESMolGF1FMIAD2cAg6mD4wYAAAAAElFTkSuQmCC', 'base64')};
(async () => { const b = await chromium.launch();
  { const p = await open(b, 'admin', {ctx:await b.newContext({viewport:{width:420, height:900}})}); const errs = []; p.on('pageerror', e => errs.push(e.message));
    await p.addInitScript(() => localStorage.setItem('ergs.pwNo', '1')); await p.goto('http://app.test/app/'); await p.waitForTimeout(7000);
    await ev(p, `(async () => { const day = new Date(Date.now() + 6*864e5).toISOString().slice(0, 10); for (const [id, opp] of [['cu1', 'Barbarians Select'], ['cu2', 'Barbarians Select'], ['cu3', 'Old Boys XV']]) await Cloud.set('matches/' + id, {home:'ERGS', away:opp, team:'1XV', status:'pre', date:day, ko:day + 'T10:30', events:[], updated:Date.now()});
      await new Promise(r => setTimeout(r, 700)); sheet.fixAuto = false; sheet.fixPick = ['cu1', 'cu2', 'cu3']; sheet.fxOrder = []; sheet.fxEdit = {}; fxgEdit('m:cu1'); })()`); await p.waitForTimeout(700);
    const row = () => p.evaluate(() => { const r = document.querySelector('#feCrestRow'); return r && r.offsetParent ? {s:document.querySelector('#feCrestS').textContent, btn:document.querySelector('#feCrestBtn').hidden ? '' : document.querySelector('#feCrestBtn').textContent, img:!!r.querySelector('#feCrestPic img'), loaded:!!(r.querySelector('#feCrestPic img') || {}).naturalWidth, pic:document.querySelector('#feCrestPic').textContent, wide:r.scrollWidth > r.clientWidth + 1} : null; });
    let r = await row();
    ok(r && r.btn === 'Upload your own' && !r.img && r.pic === 'BS' && /^No crest for Barbarians Select yet\./.test(r.s) && !r.wide, 'the fixture’s edit box has an “Upload your own” crest row: “' + (r && r.s) + '”');
    await p.setInputFiles('#feCrestFile', PNG); await p.waitForTimeout(2500); r = await row();
    const sc = JSON.parse(await ev(p, `JSON.stringify((() => { const s = schoolFor('Barbarians Select') || {}, o = schoolFor('Old Boys XV') || {}, rows = fxgRows(); return {name:s.name, crest:String(s.crest || '').slice(0, 11), id:!!s.id, other:!!o.crest, both:rows.filter(x => /Barbarians/.test(x.opp)).every(x => !!(schoolFor(x.opp) || {}).crest), n:rows.filter(x => /Barbarians/.test(x.opp)).length, ergs:!!(schoolFor('ERGS') || {}).ours}; })())`));
    ok(sc.name === 'Barbarians Select' && sc.id && /^data:image|^https?:|^fsimg:|^\/_blob/.test(sc.crest) && r.img && r.loaded && r.btn === 'Change crest' && /^Saved for Barbarians Select\./.test(r.s), 'choosing an image saves it against the team name, and the box shows it: “' + r.s + '”');
    ok(sc.n === 2 && sc.both && !sc.other, 'the other fixture against the same team picks it up too; a different opponent is untouched');
    // a screenshot pasted in, for another opponent
    await p.evaluate(() => document.querySelector('#tagModal [data-tclose]').click()); await ev(p, "fxgEdit('m:cu3')"); await p.waitForTimeout(600);
    await p.evaluate(async b64 => { const bin = atob(b64), u = new Uint8Array(bin.length); for (let i = 0; i < bin.length; i++) u[i] = bin.charCodeAt(i); const dt = new DataTransfer(); dt.items.add(new File([u], 'Screenshot.png', {type:'image/png'})); const e = new ClipboardEvent('paste', {clipboardData:dt, bubbles:true, cancelable:true}); document.querySelector('#feOpp').dispatchEvent(e); }, PNG.buffer.toString('base64')); await p.waitForTimeout(2500);
    r = await row(); ok(r && r.img && /^Saved for Old Boys XV\./.test(r.s), 'a screenshot pasted into the box (Ctrl+V) is saved the same way: “' + (r && r.s) + '”');
    await p.fill('#feOpp', 'ERGS'); await p.waitForTimeout(200); r = await row(); ok(r && r.btn === '' && /our own crest/.test(r.s), 'our own crest cannot be replaced from here');
    await p.fill('#feOpp', ''); await p.waitForTimeout(200); r = await row(); ok(r && r.btn === '' && /Type the opponent’s name first/.test(r.s), 'with no name typed it asks for the name first');
    ok(!errs.filter(x => !/reading 'set'|sandboxed/.test(x)).length, 'no page errors ' + errs.join(' | ')); await p.close(); }
  { const p = await open(b, 'coach', {ctx:await b.newContext({viewport:{width:390, height:800}})}); await p.addInitScript(() => { try { sessionStorage.setItem('ergs.liveOK', '1'); } catch(e){} }); await p.goto('http://app.test/?live'); await p.waitForTimeout(5000);
    await lv(p, async () => { ERFC_TRIED = true; await save(d => { d.matches = d.matches.filter(m => m.id !== 'cuL'); d.matches.push({id:'cuL', team:'1XV', home:'ERGS', away:'Touring Side', status:'pre', date:new Date(Date.now() + 5*864e5).toISOString().slice(0, 10), time:'10:30', events:[], code:'union'}); }); matchForm(DATA.matches.find(m => m.id === 'cuL')); }); await p.waitForTimeout(700);
    const st = () => p.evaluate(() => { const r = document.querySelector('#mfCrest'); return r && r.offsetParent ? {s:document.querySelector('#mfCrS').textContent, btn:document.querySelector('#mfCrBtn span').textContent, away:document.querySelector('#fAway').value, wide:r.scrollWidth > r.clientWidth + 1} : null; });
    let s = await st(); ok(s && s.btn === 'Upload your own' && /^No crest for Touring Side yet/.test(s.s) && !s.wide, 'ERGS Live match form: the same row, “' + (s && s.s) + '”');
    await p.fill('#fVenue', 'Castle Lane'); await p.setInputFiles('#mfCrFile', PNG); await p.waitForTimeout(2500); s = await st();
    const d = await lv(p, () => { const sc = DATA.schools[schoolKey('Touring Side')] || {}; return {crest:String(sc.crest || '').slice(0, 10), name:sc.name, shown:crest('Touring Side').includes(String(sc.crest || 'x').slice(0, 40)), venue:(document.querySelector('#fVenue') || {}).value}; });
    ok(d.name === 'Touring Side' && /^data:image/.test(d.crest) && d.shown && s && s.btn === 'Change crest' && /^Saved for Touring Side/.test(s.s), 'the crest is saved against the team name and used straight away');
    ok(s && s.away === 'Touring Side' && d.venue === 'Castle Lane', 'the form stays open with what was typed still in it'); await p.close(); }
  console.log(fails ? fails + ' FAILED' : 'all passed'); await b.close(); process.exit(fails ? 1 : 0); })();
