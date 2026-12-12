// Photos: inside an album, sort by most liked, and a plain prompt that players tag themselves (12 December 2026)
// usage: STUB3=1 node flow47.js
const { chromium } = require('playwright'); const { open } = require('./real.js');
let fails = 0; const ok = (c, m) => { console.log((c ? '  ok   ' : '  FAIL ') + m); if (!c) fails++; };
const ev = (p, src) => p.evaluate(s => window.__ev(s), src);
// a stand-in Drive: one season, one album of five photos
const DRIVE = `(() => { const img = (id, t) => ({id, name:id + '.jpg', mimeType:'image/jpeg', createdTime:'2026-12-05T10:0' + t + ':00Z'});
  driveList = async id => id === 'SEASON' ? [{id:'ALB', name:'2026-12-05 ERGS v Friends', mimeType:'application/vnd.google-apps.folder'}] : id === 'ALB' ? [img('P1', 1), img('P2', 2), img('P3', 3), img('P4', 4), img('P5', 5)] : [];
  PH.cache.clear(); PH.season = 'SEASON'; PH.path = [{id:'ALB', name:'2026-12-05 ERGS v Friends'}]; })()`;
const tiles = p => p.$$eval('#phBody .ph-tile', e => e.map(x => x.dataset.fid).join());
(async () => { const b = await chromium.launch();
  { const p = await open(b, 'admin', {ctx:await b.newContext({viewport:{width:1000, height:900}})}); const errs = []; p.on('pageerror', e => errs.push(e.message));
    await p.addInitScript(() => localStorage.setItem('ergs.pwNo', '1')); await p.goto('http://app.test/app/'); await p.waitForTimeout(7000);
    await ev(p, `(async () => { const d = Cloud.docs['team/photos'] || {}; await Cloud.set('team/photos', Object.assign({}, d, {seasons:[{label:'2026/27', folder:'SEASON'}]}));
      await ERGS_AUTH.setAccess('likes', 'a@example.com', {name:'A', at:Date.now(), p:{P4:{t:Date.now(), s:'SEASON', n:'P4.jpg'}, P2:{t:Date.now(), s:'SEASON', n:'P2.jpg'}}}); await ERGS_AUTH.setAccess('likes', 'b@example.com', {name:'B', at:Date.now(), p:{P4:{t:Date.now(), s:'SEASON', n:'P4.jpg'}}});
      await ERGS_AUTH.setAccess('phtags', 'sam@example.com', {name:'Sam Smith', at:Date.now(), p:{P1:{t:Date.now(), x:.5, y:.5}}}); })()`);
    await p.evaluate(() => window.__int.go('photos')); await p.waitForTimeout(2500); await ev(p, DRIVE); await ev(p, 'renderPhotos()'); await p.waitForTimeout(2500);
    const s0 = await p.evaluate(() => ({sort:[...document.querySelectorAll('#phBody .ph-sort button')].map(b => b.textContent + (b.getAttribute('aria-pressed') === 'true' ? '*' : '')).join('/'), tip:(document.querySelector('#phBody .ph-tagtip') || {textContent:''}).textContent.replace(/\s+/g, ' ').trim(), above:!!document.querySelector('#phBody .ph-albar') && document.querySelector('#phBody .ph-albar').getBoundingClientRect().bottom <= document.querySelector('#phBody .ph-grid').getBoundingClientRect().top + 1}));
    ok(s0.sort === 'As taken*/Most liked' && s0.above && await tiles(p) === 'P1,P2,P3,P4,P5', 'inside an album there is a Sort switch above the photos: “As taken” (the default) and “Most liked”');
    await p.click('#phBody [data-phsort="liked"]'); await p.waitForTimeout(1500);
    ok(await tiles(p) === 'P4,P2,P1,P3,P5' && await p.evaluate(() => localStorage.getItem('ergs.phSort')) === 'liked', '“Most liked” puts the photo with 2 likes first, then 1 like, then the rest in the order taken (' + await tiles(p) + '), and is remembered');
    await p.evaluate(() => document.querySelector('#phBody .ph-tile .ph-open').click()); await p.waitForTimeout(800);
    ok(await p.evaluate(() => { const v = document.querySelector('.ph-view'); return !!v && !v.hidden && /P4/.test((v._tgf || {}).id || ''); }), 'opening the first photo opens the most liked one, and swiping follows the same order');
    await p.keyboard.press('Escape'); await p.waitForTimeout(300);
    ok(/^🏷 Players tag themselves ?Each player opens a photo they are in and presses “Tag me”\. 1 of 5 photos have a tag so far\.$/.test(s0.tip), 'a coach is told players tag themselves, and how many photos have a tag: “' + s0.tip + '”');
    await p.click('#phBody [data-phsort=""]'); await p.waitForTimeout(800); ok(await tiles(p) === 'P1,P2,P3,P4,P5', '“As taken” puts them back');
    ok(!errs.filter(x => !/reading 'set'|sandboxed/.test(x)).length, 'no page errors ' + errs.join(' | ')); await p.close(); }
  { const p = await open(b, 'player', {ctx:await b.newContext({viewport:{width:400, height:860}})}); await p.goto('http://app.test/app/'); await p.waitForTimeout(7000);
    await ev(p, "Cloud.docs['team/photos'] = {seasons:[{label:'2026/27', folder:'SEASON'}]}");
    await p.evaluate(() => window.__int.go('photos')); await p.waitForTimeout(2500); await ev(p, DRIVE); await ev(p, 'renderPhotos()'); await p.waitForTimeout(2500);
    const t = await p.evaluate(() => { const e = document.querySelector('#phBody .ph-tagtip'); return e ? {txt:e.textContent.replace(/\s+/g, ' ').trim(), me:e.classList.contains('me'), top:e.getBoundingClientRect().top < document.querySelector('#phBody .ph-grid').getBoundingClientRect().top, wide:document.documentElement.scrollWidth > innerWidth + 1} : null; });
    ok(t && t.me && t.top && !t.wide && /^🏷 Are you in these photos\? ?Open a photo and press Tag me, then tap yourself\./.test(t.txt), 'a player sees a gold prompt above the album: “' + (t && t.txt) + '”');
    await p.evaluate(() => document.querySelectorAll('#phBody .ph-tile .ph-open')[1].click()); await p.waitForTimeout(900);
    const bar = await p.evaluate(() => { const b = document.querySelector('#tgBar'); return b ? {ask:(b.querySelector('.tg-ask') || {}).textContent || '', btn:(b.querySelector('#tgMe') || {}).textContent || ''} : null; });
    ok(bar && bar.ask === 'Are you in this photo?' && /Tag me/.test(bar.btn), 'on an opened photo the bar asks “Are you in this photo?” beside the Tag me button');
    await p.click('#tgMe'); await p.waitForTimeout(300); await p.click('#tgSkip'); await p.waitForTimeout(1500);
    ok(await p.evaluate(() => /You’re tagged in this one/.test((document.querySelector('#tgBar .tg-ask.done') || {}).textContent || '')), 'after tagging it says “You’re tagged in this one”');
    await p.keyboard.press('Escape'); await p.waitForTimeout(300); await ev(p, 'renderPhotos()'); await p.waitForTimeout(1500);
    ok(/You’ve tagged 1 so far\./.test(await p.evaluate(() => (document.querySelector('#phBody .ph-tagtip') || {textContent:''}).textContent)), 'and the album prompt counts it: “You’ve tagged 1 so far.”'); await p.close(); }
  console.log(fails ? fails + ' FAILED' : 'all passed'); await b.close(); process.exit(fails ? 1 : 0); })();
