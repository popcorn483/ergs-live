// Squads: sign-in emails for players who have never opened the app, and each squad's list sent to its coaches (12 December 2026)
// usage: STUB3=1 node flow46.js
const { chromium } = require('playwright'); const { open } = require('./real.js');
let fails = 0; const ok = (c, m) => { console.log((c ? '  ok   ' : '  FAIL ') + m); if (!c) fails++; };
const ev = (p, src) => p.evaluate(s => window.__ev(s), src);
(async () => { const b = await chromium.launch(); const p = await open(b, 'admin', {ctx:await b.newContext({viewport:{width:1100, height:900}})}); const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.addInitScript(() => { localStorage.setItem('ergs.pwNo', '1'); }); await p.goto('http://app.test/app/'); await p.waitForTimeout(7000);
  // three players with an email typed in by a coach who have never opened the app: two Under 14s (one school address, one Gmail) and a Medallion
  const seed = JSON.parse(await ev(p, `(async () => { WQUIET.on = true; const R = roster(), u = R.filter(x => sqNorm(x.t) === 'U14' && x.id !== 'r1').slice(0, 2), m = R.filter(x => sqNorm(x.t) === 'MEDS').slice(0, 1), nm = x => (x.f + ' ' + x.l).trim();
    await ERGS_AUTH.setAccess('players', 'kid1@c2ken.net', {name:nm(u[0]), team:'U14', rid:u[0].id, added:Date.now()}); await ERGS_AUTH.setAccess('players', 'kid2@gmail.com', {name:nm(u[1]), team:'U14', rid:u[1].id, added:Date.now()}); await ERGS_AUTH.setAccess('players', 'kid3@c2ken.net', {name:nm(m[0]), team:'MEDS', rid:m[0].id, added:Date.now()});
    await ERGS_AUTH.setAccess('coaches', 'u14coach@example.com', {name:'Una Fourteen', scope:'U14', added:Date.now()}); LG.at = 0; return JSON.stringify({u:u.map(nm), m:nm(m[0]), ready:mailReady()}); })()`));
  await p.evaluate(() => { const m = document.querySelector('#tagModal'); if (m && !m.hidden){ const c = m.querySelector('[data-tclose]'); if (c) c.click(); } });
  await p.waitForTimeout(1500); await p.evaluate(() => { window.__links = []; window.__linkMax = 1; });   // adding a school address sends its own link; start the day's count afresh, with one left
  await p.evaluate(() => window.__int.go('squads')); await p.waitForTimeout(3000);
  ok(await p.evaluate(() => { const b = document.querySelector('#sqInvite'); return !!b && !!b.offsetParent && b.textContent === 'Sign-in emails'; }), 'Squads has a “Sign-in emails” button');
  await p.evaluate(() => document.querySelector('#sqInvite').click()); await p.waitForTimeout(1500);
  const dl = await p.evaluate(() => ({h:(document.querySelector('#tagModal h2') || {}).textContent, groups:[...document.querySelectorAll('#tagModal .sl-list section')].map(s => s.querySelector('h3').textContent.replace(/\s+/g, ' ').trim() + ': ' + [...s.querySelectorAll('li b')].map(x => x.textContent).join(', ')), emails:[...document.querySelectorAll('#tagModal [data-sle]')].map(x => x.dataset.sle), n:document.querySelector('#slN').textContent, off:['#slMail', '#slLink', '#slCopy'].every(q => document.querySelector(q).disabled), inv:!!document.querySelector('#slInv')}));
  ok(dl.h === 'Sign-in emails' && ['kid1@c2ken.net', 'kid2@gmail.com', 'kid3@c2ken.net'].every(e => dl.emails.includes(e)) && dl.groups.some(g => /^Under 14 \d+: /.test(g) && g.includes(seed.u[0])) && dl.groups.some(g => /^Medallions/.test(g) && g.includes(seed.m)), 'it lists players who have an email on file but have never opened the app, by squad (' + dl.groups.length + ' squads, ' + dl.emails.length + ' players)');
  ok(dl.n === 'Nobody ticked' && dl.off && dl.inv === seed.ready, 'nobody is ticked to start with, and the send buttons wait until someone is');
  // tick a whole squad, then everyone, then no one
  const gU = await p.evaluate(() => { const s = [...document.querySelectorAll('#tagModal .sl-list section')].find(x => /Under 14/.test(x.querySelector('h3').textContent)), g = s.querySelector('[data-slg]'); g.click(); return {n:document.querySelector('#slN').textContent, mine:s.querySelectorAll('[data-sle]').length, on:s.querySelectorAll('[data-sle]:checked').length, others:[...document.querySelectorAll('#tagModal [data-sle]:checked')].length}; });
  ok(gU.on === gU.mine && gU.others === gU.mine && gU.n === gU.mine + ' ticked', 'ticking a squad’s heading ticks that whole squad and no one else (' + gU.n + ')');
  await p.click('#slAll'); const nAll = await p.$eval('#slN', e => e.textContent); await p.click('#slNone'); const nNone = await p.$eval('#slN', e => e.textContent);
  ok(nAll === dl.emails.length + ' ticked' && nNone === 'Nobody ticked', '“Tick everyone” and “Untick everyone” do the lot (' + nAll + ')');
  // pick two by hand and send one-tap links: the free plan allows one more today
  await p.evaluate(() => ['kid1@c2ken.net', 'kid3@c2ken.net'].forEach(e => document.querySelector(`#tagModal [data-sle="${e}"]`).click())); await p.waitForTimeout(200);
  ok(await p.$eval('#slN', e => e.textContent) === '2 ticked' && await p.evaluate(() => !document.querySelector('#slLink').disabled && !document.querySelector('#slMail').disabled), 'or tick players one by one (2 ticked)');
  await p.click('#slLink'); await p.waitForTimeout(3500);
  const sent = await p.evaluate(() => ({links:window.__links || [], msg:document.querySelector('#slMsg').textContent, still:[...document.querySelectorAll('#tagModal [data-sle]:checked')].map(x => x.dataset.sle), small:[...document.querySelectorAll('#tagModal [data-sle]')].filter(x => /sent just now/.test(x.parentElement.textContent)).map(x => x.dataset.sle)}));
  const rec = JSON.parse(await ev(p, `(async () => JSON.stringify([(await ERGS_AUTH.getOne('players', 'kid1@c2ken.net')).invAt > 0, (await ERGS_AUTH.getOne('players', 'kid3@c2ken.net')).invAt > 0]))()`));
  const got = sent.links[0], other = got === 'kid1@c2ken.net' ? 'kid3@c2ken.net' : 'kid1@c2ken.net';
  ok(sent.links.length === 1 && /^kid[13]@c2ken\.net$/.test(got) && sent.small.join() === got && rec[0] !== rec[1], 'a one-tap link goes to each ticked player in turn, and the player is marked “sent just now”');
  ok(/^Sent to 1 player\. Firebase’s free plan sends 5 sign-in links a day.*1 is still ticked/.test(sent.msg) && sent.still.join() === other, 'when the daily limit is reached it stops and says who is left: “' + sent.msg + '”');
  await p.evaluate(() => document.querySelector('#tagModal [data-tclose]').click()); await p.waitForTimeout(300);
  // the list for each squad, to its coaches
  await p.evaluate(() => document.querySelector('#sqNsu').click()); await p.waitForTimeout(1500);
  ok(await p.evaluate(() => !!document.querySelector('#nsuCo') && !!document.querySelector('#nsuInv')), '“Who’s not on the app” has “Send to coaches” and “Sign-in emails”');
  await p.evaluate(() => document.querySelector('#nsuCo').click()); await p.waitForTimeout(1500);
  const co = await p.evaluate(() => [...document.querySelectorAll('#tagModal .nc-sq')].map(s => ({name:s.querySelector('h3').textContent.replace(/\s+/g, ' ').trim(), to:s.querySelector('.nc-to').textContent, href:decodeURIComponent((s.querySelector('[data-ncm]') || {href:''}).href)})));
  const u14 = co.find(x => /^Under 14/.test(x.name)) || {href:'', to:''};
  ok(co.length >= 2 && /^To: .*Una Fourteen/.test(u14.to) && /^mailto:[^?]*u14coach@example\.com[^?]*\?subject=Under 14: \d+ players not on the ERGS Rugby app yet/.test(u14.href), 'each squad is listed with its coaches; Under 14 goes to ' + u14.to.replace('To: ', ''));
  ok(/No sign-in yet: we need an email address for them \(\d+\)/.test(u14.href) && /Have a sign-in but have never opened the app \(\d+\)/.test(u14.href) && u14.href.includes('- ' + seed.u[1]) && !u14.href.includes(seed.m), 'the email lists that squad’s players with no sign-in and those who have never opened the app, and no other squad’s');
  ok(co.every(x => /^To: |No coach is set for this squad/.test(x.to)) && await p.evaluate(() => document.querySelectorAll('#tagModal [data-ncc]').length) === co.length, 'every squad says who it goes to, or that no coach is set, and each list can be copied');
  ok(!errs.filter(x => !/reading 'set'|sandboxed/.test(x)).length, 'no page errors ' + errs.join(' | '));
  console.log(fails ? fails + ' FAILED' : 'all passed'); await b.close(); process.exit(fails ? 1 : 0); })();
