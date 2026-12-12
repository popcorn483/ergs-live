// Squads: short one-line rows, and who has no email at a glance (24 November 2026)
// usage: STUB3=1 node flow35.js
const { chromium } = require('playwright'); const { open } = require('./real.js');
let fails = 0; const ok = (c, m) => { console.log((c ? '  ok   ' : '  FAIL ') + m); if (!c) fails++; };
(async () => { const b = await chromium.launch(); const p = await open(b, 'admin', {ctx:await b.newContext({viewport:{width:400, height:860}})});
  await p.addInitScript(() => localStorage.setItem('ergs.pwNo', '1')); await p.addInitScript(() => { if (window.__fsSeed) window.__fsSeed['members/seenSam'] = {login:'sam@example.com', email:'sam@example.com', name:'Sam Smith', seen:Date.now() - 3*864e5}; }); await p.goto('http://app.test/app/'); await p.waitForTimeout(7000);
  await p.evaluate(() => { window.__ev("SQ.team = '*'"); window.__int.go('squads'); }); await p.waitForTimeout(3500);
  const tabs = await p.$$eval('#squads .sq-tabs [data-sqv]', e => e.filter(x => x.offsetParent).map(x => x.textContent.trim()));
  ok(tabs.join() === 'Squads,Coaches', 'the tabs are ' + tabs.join(' · ') + ' (no Team sheets)');
  const r = await p.evaluate(() => { const vis = e => !!e && !!e.offsetParent; const rows = [...document.querySelectorAll('#sqList .sq-row')].filter(vis); const h = rows.map(x => x.getBoundingClientRect().height);
    return {n:rows.length, max:Math.max(...h), grip:rows.filter(x => vis(x.querySelector('.sq-grip'))).length, pen:rows.filter(x => vis(x.querySelector('.sq-ed'))).length, nopos:rows.filter(x => vis(x.querySelector('.sq-chip.none'))).length, no:rows.filter(x => x.classList.contains('noacc')).map(x => x.querySelector('.sq-login').textContent.trim()), wide:rows.some(x => x.scrollWidth > x.clientWidth + 1)}; });
  ok(r.max <= 40, 'each player is one short line (' + r.max + 'px; it was 57px), so about ' + Math.floor(700 / r.max) + ' fit on a phone screen instead of 12');
  ok(!r.grip && !r.pen && !r.nopos && !r.wide, 'no drag handle, pencil or “No position” on a closed row, and nothing runs off the side');
  { const sn = await p.evaluate(() => { const vis = e => !!e && !!e.offsetParent, rows = [...document.querySelectorAll('#sqList .sq-row')].filter(vis), row = rows.find(x => /Sam Smith/.test(x.textContent)), el = row && row.querySelector('.sq-seen');
      return {sam:el && vis(el) ? [...el.children].filter(vis).map(c => c.textContent).join('') : '', lab:el ? el.getAttribute('aria-label') : '', h:row ? row.getBoundingClientRect().height : 0, wide:row ? row.scrollWidth > row.clientWidth + 1 : true, never:rows.filter(x => vis(x.querySelector('.sq-seen.never'))).map(x => x.querySelector('.sq-seen').textContent.replace('Not opened yet', '')), noacc:rows.filter(x => x.classList.contains('noacc') && x.querySelector('.sq-seen')).length}; });
    ok(sn.sam === '3 d' && /3 days ago/.test(sn.lab) && sn.h <= 40 && !sn.wide, 'each player with a sign-in shows when they last opened the app, on the row itself (Sam Smith: “' + sn.sam + '”), still one short line');
    ok(sn.never.length > 0 && sn.never.every(t => t === 'Never') && sn.noacc === 0, 'a player who has a sign-in but hasn’t opened the app says “Never” (' + sn.never.length + '); players with no email just say “No email”');
    await p.evaluate(() => document.querySelector('#sqCleanBar').scrollIntoView()); await p.screenshot({path:'/tmp/sq-seen.png'}); await p.evaluate(() => scrollTo(0, 0)); }
  { // the Sort box beside All / No email yet
    const names = () => p.evaluate(() => { const out = []; let g = []; [...document.querySelector('#sqList').children].forEach(e => { if (e.classList.contains('sq-row')){ if (e.offsetParent) g.push({n:(e.querySelector('.sq-sum b') || {}).textContent || '', pos:parseInt(((e.querySelector('.sq-sum small') || {}).textContent || '').trim(), 10) || 99, t:+((e.querySelector('.sq-seen') || {dataset:{}}).dataset.t || -1)}); } else if (g.length){ out.push(g); g = []; } }); if (g.length) out.push(g); return out; });
    const opts = await p.$$eval('#sqcSort option', e => e.map(x => x.textContent)), vis = await p.evaluate(() => { const s = document.querySelector('#sqcSort'), b = document.querySelector('#sqCleanBar'); return !!s.offsetParent && s.getBoundingClientRect().top < document.querySelector('#sqList').getBoundingClientRect().top && b.scrollWidth <= b.clientWidth + 1; });
    ok(vis && opts.join() === 'Squad order,Position,First name,Surname,Last opened', 'a Sort box sits above the list, beside All / No email yet: ' + opts.join(', '));
    const base = await names(), flat = g => g.map(x => x.n).join('|'), sur = n => n.trim().split(/\s+/).slice(1).join(' ').toLowerCase(), sorted = (g, f) => g.every((x, i) => !i || f(g[i - 1], x) <= 0);
    await p.selectOption('#sqcSort', 'last'); await p.waitForTimeout(400); const byL = await names();
    ok(byL.length === base.length && byL.every(g => sorted(g, (a, b) => sur(a.n).localeCompare(sur(b.n)))) && byL.some((g, i) => flat(g) !== flat(base[i])) && byL.every((g, i) => g.length === base[i].length), 'Surname sorts A to Z, each squad under its own heading (' + byL[0].slice(0, 3).map(x => x.n).join(', ') + '…)');
    await p.selectOption('#sqcSort', 'first'); await p.waitForTimeout(400); const byF = await names();
    ok(byF.every(g => sorted(g, (a, b) => a.n.toLowerCase().localeCompare(b.n.toLowerCase()))), 'First name sorts A to Z (' + byF[0].slice(0, 3).map(x => x.n).join(', ') + '…)');
    const g0 = await p.evaluate(() => { const ids = []; for (const e of document.querySelector('#sqList').children){ if (e.classList.contains('sq-row')) ids.push(e.dataset.id); else if (ids.length) break; } return ids; });
    await p.evaluate(ids => window.__ev(`(() => { const ids = ${JSON.stringify(ids)}; sqRows().forEach(p => { const i = ids.indexOf(p.id); if (i >= 0 && i < 10) p.pos = String(10 - i); }); sqUI(); })()`), g0); await p.waitForTimeout(600);
    await p.selectOption('#sqcSort', 'pos'); await p.waitForTimeout(400);
    const posNow = await p.evaluate(() => { const ids = []; for (const e of document.querySelector('#sqList').children){ if (e.classList.contains('sq-row')) ids.push(e.dataset.id); else if (ids.length) break; } const pos = JSON.parse(window.__ev("JSON.stringify(Object.fromEntries(sqRows().map(p => [p.id, +p.pos || 99])))")); return ids.map(id => pos[id]); });
    ok(posNow.slice(0, 10).join() === '1,2,3,4,5,6,7,8,9,10' && posNow.slice(10).every(x => x === 99), 'Position sorts 1 upwards, with players who have no position last (' + posNow.slice(0, 12).join(' ') + ')');
    await p.evaluate(() => window.__ev("SQ.rows = null; SQ.dirty = false; sqUI()")); await p.waitForTimeout(600);
    await p.selectOption('#sqcSort', 'seen'); await p.waitForTimeout(400); const byS = await names();
    ok(byS.every(g => sorted(g, (a, b) => b.t - a.t)) && byS.some(g => g[0].t > 0), 'Last opened puts the most recent first, then “Never”, then players with no email');
    const dirty = await p.evaluate(() => window.__ev("SQ.dirty")), kept = await p.evaluate(() => localStorage.getItem('ergs.sqSort'));
    await p.selectOption('#sqcSort', ''); await p.waitForTimeout(400); const back = await names();
    ok(!dirty && kept === 'seen' && back.every((g, i) => flat(g) === flat(base[i])), 'sorting only changes what is shown: nothing to save, the choice is remembered on this device, and “Squad order” puts it back');
  }
  ok(r.no.length > 0 && r.no.every(t => t === 'No email'), 'players with no sign-in are marked “No email” (' + r.no.length + ')');
  const bar = await p.$$eval('#sqCleanBar button', e => e.map(x => x.textContent.replace(/\s+/g, ' ').trim()));
  ok(bar.length === 4 && bar[0] === 'All ' + r.n && bar[1] === 'No email yet ' + r.no.length && /^Never opened \d+$/.test(bar[2]) && /^On the app \d+$/.test(bar[3]), 'above the list: ' + bar.join(' | '));
  { // the other filters, and the find box
    const vis = () => p.evaluate(() => [...document.querySelectorAll('#sqList .sq-row')].filter(x => x.offsetParent).map(x => ({n:(x.querySelector('.sq-sum b') || {}).textContent || '', never:!!x.querySelector('.sq-seen.never'), seen:!!x.querySelector('.sq-seen'), no:x.classList.contains('noacc')})));
    const want = k => +bar[k].replace(/\D+/g, '');
    await p.click('#sqCleanBar [data-sqf="never"]'); await p.waitForTimeout(400); let v = await vis();
    ok(v.length === want(2) && v.every(x => x.never), '“Never opened” leaves the ' + v.length + ' with a sign-in they have not used');
    await p.click('#sqCleanBar [data-sqf="on"]'); await p.waitForTimeout(400); v = await vis();
    ok(v.length === want(3) && v.every(x => x.seen && !x.never && !x.no), '“On the app” leaves the ' + v.length + ' who have opened it');
    await p.click('#sqCleanBar [data-sqf=""]'); await p.waitForTimeout(300);
    await p.fill('#sqcFind', 'armstr'); await p.waitForTimeout(400); v = await vis();
    const heads = await p.evaluate(() => [...document.querySelectorAll('#sqList .sq-gh')].filter(h => h.offsetParent).length);
    ok(v.length > 0 && v.every(x => /armstrong/i.test(x.n)) && heads <= v.length && await p.evaluate(() => document.activeElement.id === 'sqcFind'), 'typing in “Find a player” narrows the list as you type (' + v.length + ' Armstrongs), and empty squad headings go');
    await p.fill('#sqcFind', 'zzzz'); await p.waitForTimeout(300);
    ok(/No player matches “zzzz”/.test(await p.evaluate(() => { const e = document.querySelector('#sqcNone'); return e && e.offsetParent ? e.textContent : ''; })), 'a search that finds nobody says so');
    await p.fill('#sqcFind', ''); await p.waitForTimeout(300); ok((await vis()).length === r.n, 'clearing it brings everyone back'); }
  await p.click('#sqCleanBar [data-sqc="1"]'); await p.waitForTimeout(300);
  const f = await p.evaluate(() => { const vis = e => !!e && !!e.offsetParent; return {rows:[...document.querySelectorAll('#sqList .sq-row')].filter(vis).length, heads:[...document.querySelectorAll('#sqList .sq-gh')].filter(vis).length, allHeads:document.querySelectorAll('#sqList .sq-gh').length}; });
  ok(f.rows === r.no.length && f.heads > 0 && f.heads < f.allHeads, '“No email yet” shows only those ' + f.rows + ', under just their squads (' + f.heads + ' of ' + f.allHeads + ' headings)');
  await p.evaluate(() => [...document.querySelectorAll('#sqList .sq-row')].find(x => x.offsetParent).querySelector('.sq-login').click()); await p.waitForTimeout(600);
  ok(await p.$eval('#naE', e => !!e.offsetParent), 'tapping “No email” asks for their email'); await p.evaluate(() => window.__ev('tagModalClose()'));
  await p.click('#sqCleanBar [data-sqc=""]'); await p.waitForTimeout(300);
  await p.evaluate(() => [...document.querySelectorAll('#sqList .sq-row')].find(x => x.offsetParent).querySelector('.sq-sum').click()); await p.waitForTimeout(400);
  ok(await p.evaluate(() => { const e = document.querySelector('#sqList .sq-row.editing'); const vis = x => !!x && !!x.offsetParent; return !!e && vis(e.querySelector('.sq-grip')) && vis(e.querySelector('input[data-k="f"]')) && vis(e.querySelector('.sq-ts')); }), 'tapping a name still opens the player to edit, with the drag handle, name, position and squad');
  ok(!p.errs.filter(x => !/reading 'set'|sandboxed/.test(x)).length, 'no page errors ' + p.errs.join(' | '));
  await b.close(); console.log(fails ? fails + ' FAILED' : 'all passed'); process.exit(fails ? 1 : 0); })();
