// A headless click-through of the waiver signing page at phone width
// (v22): a complete party of two adults and a child made through the
// API in stub mode, the forwardable sign link opened, Ana signing for
// herself, Ana then Cy signing for Bo, the page stamping each signature
// on page 2. Then the backoffice builds the party's signed PDF, which
// is checked with pdftotext: two pages per person, the names stamped,
// and an evidence page.
//
// Run: REG_BASE=http://localhost:8126 REG_COOKIE=<cookie file> node scripts/sign-click.js
//
// It drives a real ship and cancels the registration it made. Run it
// against a test ship.
'use strict';

const { readFileSync, readdirSync, mkdtempSync, writeFileSync } = require('fs');
const { homedir, tmpdir } = require('os');
const { join } = require('path');
const { execFileSync } = require('child_process');
const BASE = process.env.REG_BASE || 'http://localhost:8080';
const PAGE = BASE + '/apps/register/';
const API = BASE + '/apps/register/api';
const CHROME = process.env.REG_CHROME || '/usr/bin/chromium';
const PUPPETEER = process.env.REG_PUPPETEER || '/home/sneagan/software/personal/lattice/node_modules/puppeteer-core/lib/puppeteer/puppeteer-core.js';

let fails = 0;
const check = (m, c, d) => {
  console.log((c ? '  ok   ' : '  FAIL ') + m + (c || !d ? '' : '   ' + String(d).slice(0, 300)));
  if (!c) fails++;
};
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const cookie = readFileSync(process.env.REG_COOKIE || homedir() + '/.config/lattice-fs/cookie', 'utf8').trim();
const hdr = { 'content-type': 'application/json', cookie: cookie, 'x-actor': 'click' };
const j = async (res) => { try { return await res.json(); } catch (e) { return {}; } };
const post = (path, body) => fetch(API + path, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body || {}) });
const person = (first, last, child) => ({ first, last, child: !!child, days: { fri: true, sat: true, sun: true }, sun_ten: true,
  social_fri: false, social_sat: false, mass_fri: false, mass_sat: false, mass_sun: false,
  holy_hour: false, bus: false, trolley: false, first_bsc: true, knight_dame: false, volunteer: false });

// a signature drawn across the pad in three strokes
async function draw(p) {
  const box = await (await p.$('#sig-pad')).boundingBox();
  const at = (x, y) => [box.x + box.width * x, box.y + box.height * y];
  for (const stroke of [[[0.1, 0.7], [0.2, 0.2], [0.3, 0.7], [0.4, 0.3]], [[0.45, 0.6], [0.6, 0.4], [0.75, 0.65]], [[0.8, 0.3], [0.9, 0.7]]]) {
    await p.mouse.move(...at(...stroke[0]));
    await p.mouse.down();
    for (const pt of stroke.slice(1)) await p.mouse.move(...at(...pt), { steps: 8 });
    await p.mouse.up();
  }
}

async function signOne(p, link, i, who) {
  await p.goto(link + '/' + i, { waitUntil: 'networkidle2' });
  await p.waitForSelector('#sig-pad', { timeout: 60000 });
  if (who !== undefined) {
    if (who === '') {
      await p.click('input[name="sign-who"][value=""]');
      await p.waitForSelector('#sign-other', { visible: true });
      await p.type('#sign-other', 'Dee Silva');
    } else {
      await p.click('input[name="sign-who"][value="' + who + '"]');
    }
  }
  await p.click('[data-act="sign-submit"]');
  await sleep(300);
  const err = await p.$eval('#error', (n) => n.textContent);
  check('pressing Sign with nothing drawn or ticked is refused on the page', err.length > 0, err);
  await draw(p);
  await p.click('[data-k="sign-consent"]');
  await p.click('[data-act="sign-submit"]');
  await p.waitForSelector('.stamp', { timeout: 60000 });
}

async function main() {
  const puppeteer = (await import(PUPPETEER)).default;
  const stamp = Date.now();
  const down = mkdtempSync(join(tmpdir(), 'sign-click-'));
  const browser = await puppeteer.launch({ executablePath: CHROME, headless: 'new', args: ['--no-sandbox'] });
  let d = null, g = null;
  try {
    d = await j(await post('/submit', { track: 'full', contact: { email: 'sign-click+' + stamp + '@example.com', phone: '904 555 0100', street: '1 Beach Rd', city: 'Jacksonville Beach', state: 'FL', zip: '32250' },
      org: '', why: 'click', assistance: false, together: false, people: [person('Ana', 'Silva'), person('Bo', 'Silva', true), person('Cy', 'Silva'), person('Eve', 'Silva')] }));
    if (!d.rid) throw new Error('submit failed: ' + JSON.stringify(d));
    await post('/reg/' + d.rid + '/sign?t=' + d.token); await sleep(1500);
    await post('/reg/' + d.rid + '/pay?t=' + d.token); await sleep(1500);
    const w = await j(await fetch(API + '/reg/' + d.rid + '/waivers?t=' + d.token));
    check('the party is complete and the manage token shows the sign link', w.status === 'complete' && /#sign\//.test(w.link || ''), JSON.stringify(w));
    const link = PAGE + '#sign/' + d.rid + '/' + w.link.split('/').pop();
    // Gus, alone and never signing: the volunteer checks him in without
    // a waiver, then the paper table records his paper
    g = await j(await post('/submit', { track: 'full', contact: { email: 'sign-click-gus+' + stamp + '@example.com', phone: '904 555 0100', street: '1 Beach Rd', city: 'Jacksonville Beach', state: 'FL', zip: '32250' },
      org: '', why: 'click', assistance: false, together: false, people: [person('Gus', 'Silva')] }));
    await post('/reg/' + g.rid + '/sign?t=' + g.token); await sleep(1500);
    await post('/reg/' + g.rid + '/pay?t=' + g.token); await sleep(1500);

    const p = await browser.newPage();
    await p.setViewport({ width: 390, height: 844, isMobile: true, hasTouch: true, deviceScaleFactor: 2 });
    p.on('pageerror', (e) => { console.log('  PAGE ERROR ' + e.message); fails++; });

    // ---- the list, from the manage page and the forwarded link ----
    await p.goto(PAGE + '#manage/' + d.rid + '/' + d.token, { waitUntil: 'networkidle2' });
    await p.waitForFunction(() => /0 of 4/.test((document.getElementById('sign-box') || {}).textContent || ''), { timeout: 60000 });
    check('the manage page says 0 of 4 signed with a button', !!(await p.$('#sign-box a.btn')));
    await p.goto(link, { waitUntil: 'networkidle2' });
    await p.waitForSelector('.sign-row', { timeout: 60000 });
    const rows = await p.$$eval('.sign-row', (ns) => ns.map((n) => n.textContent));
    check('the forwarded link lists the four, each to sign', rows.length === 4 && /Ana Silva/.test(rows[0]) && /Bo Silva/.test(rows[1]), JSON.stringify(rows));
    const wide = await p.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth + 1);
    check('nothing scrolls sideways at phone width', wide);

    // ---- Ana for herself ----
    await signOne(p, link, 0);
    const doneText = await p.$eval('#view', (n) => n.textContent);
    check('Ana sees her signature stamped with her name', /Signed/.test(doneText) && (await p.$eval('.stamp', (n) => n.innerHTML)).includes('Ana Silva'), doneText.slice(0, 200));

    // ---- Bo: Ana, then someone else ----
    await signOne(p, link, 1, 'Ana Silva');
    await p.goto(link, { waitUntil: 'networkidle2' });
    await p.waitForSelector('.sign-row', { timeout: 60000 });
    const bo = await p.$$eval('.sign-row', (ns) => ns[1].textContent);
    check('Bo shows one of two guardians', /1 of 2/.test(bo), bo);
    await p.goto(link + '/1', { waitUntil: 'networkidle2' });
    await p.waitForSelector('#sig-pad', { timeout: 60000 });
    const choices = await p.$$eval('input[name="sign-who"]', (ns) => ns.map((n) => n.value));
    check('the second guardian cannot be Ana again', !choices.includes('Ana Silva') && choices.includes('Cy Silva'), JSON.stringify(choices));
    await signOne(p, link, 1, '');
    const second = await p.$eval('.stamp', (n) => n.innerHTML);
    check('the second guardian lands on the other parent line with the minor named', second.includes('Dee Silva') && second.includes('Bo Silva'), second.slice(0, 300));

    await p.goto(link, { waitUntil: 'networkidle2' });
    await p.waitForSelector('.sign-row', { timeout: 60000 });
    const states = await p.$$eval('.sign-row', (ns) => ns.map((n) => !!n.querySelector('.ok')));
    check('Ana and Bo are signed, Cy and Eve are not', JSON.stringify(states) === '[true,true,false,false]', JSON.stringify(states));

    // ---- the backoffice ----
    const [cn, ...cr] = cookie.split('=');
    const o = await browser.newPage();
    await o.setCookie({ name: cn, value: cr.join('='), domain: new URL(BASE).hostname, path: '/' });
    o.on('pageerror', (e) => { console.log('  PAGE ERROR ' + e.message); fails++; });
    await o.goto(BASE + '/apps/register/admin#reg/' + d.rid, { waitUntil: 'networkidle2' });
    await o.waitForSelector('[data-act="sign-pdf"]', { timeout: 60000 });
    const panel = await o.$$eval('.card', (ns) => (ns.find((n) => /Waivers/.test(n.querySelector('h3') ? n.querySelector('h3').textContent : '')) || {}).textContent || '');
    check('the Waivers panel names who signed and offers paper for Cy', /Cy Silva/.test(panel) && /not signed/.test(panel) && !!(await o.$('[data-act="paper"]')), panel.slice(0, 300));
    check('the panel offers the signing link again while Cy and Eve are unsigned', !!(await o.$('[data-act="sign-resend"]')));
    // the PDF opens in a tab of its own; its bytes are read back
    // through the backoffice, whose blob it is
    const tabP = browser.waitForTarget((t) => t.url().startsWith('blob:'), { timeout: 60000 }).catch(() => null);
    await o.click('[data-act="sign-pdf"]');
    const tabT = await tabP;
    let file = null;
    if (tabT) {
      const b64 = await o.evaluate(async (u) => {
        const a = new Uint8Array(await (await fetch(u)).arrayBuffer());
        let s = '';
        for (let i = 0; i < a.length; i += 8192) s += String.fromCharCode.apply(null, a.subarray(i, i + 8192));
        return btoa(s);
      }, tabT.url());
      file = 'waivers-' + d.rid + '.pdf';
      writeFileSync(join(down, file), Buffer.from(b64, 'base64'));
      const tp = await tabT.page().catch(() => null);
      if (tp) await tp.close();
    }
    check('"View signed waivers (PDF)" opens the PDF in a tab', !!file);
    if (file) {
      const pdf = join(down, file);
      const info = execFileSync('pdfinfo', [pdf]).toString();
      check('two pages for Ana, two for Bo, one of evidence', /Pages:\s+5/.test(info), info);
      const p4 = execFileSync('pdftotext', ['-f', '4', '-l', '4', '-layout', pdf, '-']).toString();
      check('Bo\'s page 2 carries both guardians and the minor', /Ana Silva/.test(p4) && /Dee Silva/.test(p4) && /Bo Silva/.test(p4), p4.slice(-400));
      check('dated the day the signing page showed', p4.includes(w.date), w.date + ' | ' + p4.slice(-300));
      const p5 = execFileSync('pdftotext', ['-f', '5', '-l', '5', pdf, '-']).toString();
      check('the evidence page has three records and the document hash', (p5.match(/^\d\. /mg) || []).length === 3 && /2b961c1b/.test(p5), p5.slice(0, 400));
      console.log('  pdf: ' + pdf);
    }

    // ---- the volunteer: Cy has no waiver, signs paper at the table ----
    const v = await browser.newPage();
    await v.setViewport({ width: 390, height: 844, isMobile: true, hasTouch: true, deviceScaleFactor: 2 });
    v.on('pageerror', (e) => { console.log('  PAGE ERROR ' + e.message); fails++; });
    await v.setCookie({ name: cn, value: cr.join('='), domain: new URL(BASE).hostname, path: '/' });
    await v.goto(BASE + '/apps/register/checkin', { waitUntil: 'networkidle2' });
    await v.waitForSelector('.party', { timeout: 60000 });
    await v.click('#actor');
    await v.waitForSelector('#actor-name', { visible: true });
    await v.evaluate(() => { document.getElementById('actor-name').value = ''; });
    await v.type('#actor-name', 'Click');
    await v.click('#actor-save');
    await sleep(300);
    await v.type('#q', 'sign-click+' + stamp);
    await sleep(500);
    const card = await v.$eval('.party', (n) => n.textContent);
    check('the volunteer sees Waiver \u2713 and No waiver per person', /Waiver \u2713/.test(card) && /No waiver/.test(card), card.slice(0, 300));
    const cyTap = '[data-tap="' + d.rid + ':2"]';
    check('Cy\'s button says no waiver', /no waiver/.test(await v.$eval(cyTap, (n) => n.textContent)));
    await v.click(cyTap);
    await v.waitForSelector('[data-paper="' + d.rid + ':2"]', { timeout: 30000 });
    check('a tap on Cy asks for a paper waiver', /No signed waiver/.test(await v.$eval('.paper', (n) => n.textContent)));
    check('and offers to check Cy in with the waiver still to sign', !!(await v.$('[data-anyway="' + d.rid + ':2"]')));
    await v.click('[data-paper="' + d.rid + ':2"]');
    await v.waitForFunction(() => document.getElementById('sync').textContent === 'Synced', { timeout: 30000 });
    await sleep(1500);
    let a = await j(await fetch(API + '/admin/reg/' + d.rid, { headers: hdr }));
    const cyPaper = (a.sigs || []).filter((x) => x.role === 'paper' && x.first === 'Cy');
    const cyIn = Object.keys(((a.people || [])[2] || {}).checkins || {});
    check('one paper record for Cy by the volunteer, and Cy checked in',
      cyPaper.length === 1 && cyPaper[0].by === 'admin:Click' && cyIn.length === 1, JSON.stringify([cyPaper, (a.people || [])[2]]));

    // ---- the volunteer: Gus checks in with no waiver, paper comes later ----
    await v.evaluate(() => { document.getElementById('q').value = ''; });
    await v.type('#q', 'sign-click-gus+' + stamp);
    await sleep(500);
    await v.click('[data-tap="' + g.rid + ':0"]');
    await v.waitForSelector('[data-anyway="' + g.rid + ':0"]', { timeout: 30000 });
    await v.click('[data-anyway="' + g.rid + ':0"]');
    await v.waitForFunction(() => document.getElementById('sync').textContent === 'Synced', { timeout: 30000 });
    await sleep(1500);
    let ga = await j(await fetch(API + '/admin/reg/' + g.rid, { headers: hdr }));
    const gusIn = (((ga.people || [])[0] || {}).checkins) || {};
    const gusDay = Object.keys(gusIn)[0];
    check('Check in, waiver still to sign: Gus is in and no paper is recorded',
      !!gusDay && !(ga.sigs || []).length && !(ga.waivers || [])[0].signed, JSON.stringify([gusIn, ga.sigs]));
    await v.waitForSelector('[data-paperask="' + g.rid + ':0"]', { timeout: 30000 });
    await v.click('[data-paperask="' + g.rid + ':0"]');
    await v.waitForSelector('.paper [data-paper="' + g.rid + ':0"]', { timeout: 30000 });
    check('Paper signed under a checked-in person asks first', /Record a signed paper waiver for Gus Silva/.test(await v.$eval('.paper', (n) => n.textContent)));
    await v.click('.paper [data-paper="' + g.rid + ':0"]');
    await v.waitForFunction(() => document.getElementById('sync').textContent === 'Synced', { timeout: 30000 });
    await sleep(1500);
    ga = await j(await fetch(API + '/admin/reg/' + g.rid, { headers: hdr }));
    const gusPaper = (ga.sigs || []).filter((x) => x.role === 'paper');
    check('then records one paper record and keeps the check-in as it was',
      gusPaper.length === 1 && gusPaper[0].by === 'admin:Click' && (ga.waivers || [])[0].signed &&
      JSON.stringify(((ga.people || [])[0] || {}).checkins) === JSON.stringify(gusIn), JSON.stringify([gusPaper, ga.people && ga.people[0].checkins, gusIn]));

    // ---- the organizer: Eve's paper form, from the Waivers panel ----
    await o.bringToFront();
    o.on('dialog', (dl) => dl.accept());
    await o.goto(BASE + '/apps/register/admin#roster', { waitUntil: 'networkidle2' });
    await o.goto(BASE + '/apps/register/admin#reg/' + d.rid, { waitUntil: 'networkidle2' });
    await o.waitForSelector('[data-act="paper"][data-i="3"]', { timeout: 60000 });
    check('after a reload only Eve is offered paper', (await o.$$('[data-act="paper"]')).length === 1);
    await o.click('#actor');
    await o.waitForSelector('#actor-name', { visible: true });
    await o.evaluate(() => { document.getElementById('actor-name').value = ''; });
    await o.type('#actor-name', 'Organizer');
    await o.click('#actor-save');
    await sleep(300);
    // the link again, by hand: it counts as sent, so the press that
    // sends them all leaves this party alone
    await o.click('[data-act="sign-resend"]');
    await sleep(3000);
    a = await j(await fetch(API + '/admin/reg/' + d.rid, { headers: hdr }));
    check('Send the signing link again goes out and is noted as sent', (a.history || []).some((h) => h.what === 'email.sign'),
      JSON.stringify((a.history || []).slice(-3)));
    await o.goto(BASE + '/apps/register/admin#reg/' + d.rid, { waitUntil: 'networkidle2' });
    await o.waitForSelector('[data-act="paper"][data-i="3"]', { timeout: 60000 });
    await o.click('[data-act="paper"][data-i="3"]');
    await sleep(3000);
    a = await j(await fetch(API + '/admin/reg/' + d.rid, { headers: hdr }));
    const evePaper = (a.sigs || []).filter((x) => x.role === 'paper' && x.first === 'Eve');
    check('Paper signed records Eve by the organizer and everyone is signed',
      evePaper.length === 1 && evePaper[0].by === 'admin:Organizer' && (a.waivers || []).every((x) => x.signed), JSON.stringify([evePaper, a.waivers]));

    check('with everyone signed the panel no longer offers the link', !(await o.$('[data-act="sign-resend"]')));
    // ---- the Emails page: the sign email, its button, the check-in line ----
    await o.goto(BASE + '/apps/register/admin#emails', { waitUntil: 'networkidle2' });
    await o.waitForSelector('textarea[data-copy="email.sign.body"]', { timeout: 60000 });
    check('the sign email is on the Emails page with Send signing links', !!(await o.$('.card [data-act="sign-mail"]')));
    check('the check-in email\'s waiver line is editable there', !!(await o.$('textarea[data-copy="email.checkin.sign_line"]')));
    await o.evaluate(() => {
      const t = document.querySelector('[data-copy="email.sign.subject"]');
      t.value = t.value + ' x'; t.dispatchEvent(new Event('input', { bubbles: true }));
    });
    await o.click('[data-act="sign-mail"]');
    await sleep(500);
    check('unsaved words in the sign email hold the send', /Save the sign email first/.test(await o.evaluate(() => document.body.textContent)));

    // ---- Reports ----
    await o.goto(BASE + '/apps/register/admin#reports', { waitUntil: 'networkidle2' });
    await o.waitForSelector('[data-act="sign-mail"]', { timeout: 60000 });
    const said = await o.$$eval('.card', (ns) => (ns.find((n) => (n.querySelector('h3') || {}).textContent === 'Waivers') || {}).textContent || '');
    check('Reports counts people signed', /\d+ of \d+ people signed/.test(said), said.slice(0, 200));
    await o.click('[data-act="to-seg"]');
    await o.waitForSelector('#f-seg', { timeout: 60000 });
    check('waivers missing opens the roster on that segment', (await o.$eval('#f-seg', (n) => n.value)) === 'nowaiver');
  } finally {
    if (d && d.rid) await post('/reg/' + d.rid + '/cancel?t=' + d.token);
    if (g && g.rid) await post('/reg/' + g.rid + '/cancel?t=' + g.token);
    await browser.close();
  }
  console.log(fails ? fails + ' FAILED' : 'ALL OK');
  process.exit(fails ? 1 : 0);
}
main().catch((e) => { console.error(e); process.exit(1); });
