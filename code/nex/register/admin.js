// register's backoffice: the roster, one registration with every
// organizer action, manual adds, reports, the counts, the copy and the
// settings editors, and the backup box. Owner only; the ship checks.
// The strings here are the organizers' own, not copy.json, which holds
// only what a pilgrim reads.
(function () {
  'use strict';
  var API = '/apps/register/api';
  var ADMIN = API + '/admin';
  var KEEP = '/grubbery/api/keep/apps/shell/desks/register.desk/desk/data/register.register_app/beacon/rev';
  var SHRINE = 350;   // the Sunday capacity at the Shrine, reported not enforced
  var TEMPLATES = ['confirmation', 'manage', 'waitlist', 'promoted', 'assistance_approved',
    'assistance_declined', 'reminder', 'cancelled', 'checkin', 'sign'];
  var DAYS = [['fri', 'Friday'], ['sat', 'Saturday'], ['sun', 'Sunday']];
  var ACTS = [['walk', 'Walk'], ['mass', 'Mass'], ['holy_hour', 'Holy Hour'],
    ['social', 'Social'], ['bus', 'Bus'], ['trolley', 'Trolley']];
  var SUN_ACTS = [['sun_ten', '10 mile start'], ['sun_short', '2.5 mile start']];
  var SEGMENTS = [['active', 'registrations'], ['all', 'everything'], ['complete', 'complete'], ['pending', 'pending'],
    ['waiver', 'stopped at the waiver'], ['payment', 'stopped at payment'],
    ['waitlist', 'wait list'], ['assistance', 'financial assistance'], ['unpaid', 'unpaid'],
    ['unsigned', 'unsigned'], ['nowaiver', 'waivers missing'], ['draft', 'drafts'], ['cancelled', 'cancelled'],
    ['bambino', 'Bambino only'], ['nonwalker', 'non-walkers'],
    ['first', 'with first-timers'],
    ['malta', 'NE Florida Order of Malta and volunteers'], ['exempt', 'exempt'],
    ['admin', 'admin adds']];

  // ---- pure helpers (node tests them) ----
  function esc(s) {
    return String(s === undefined || s === null ? '' : s).replace(/[<>&"']/g, function (c) {
      return { '<': '&lt;', '>': '&gt;', '&': '&amp;', '"': '&quot;', "'": '&#39;' }[c];
    });
  }
  function money(cents) {
    var n = Number(cents) || 0;
    return '$' + (n % 100 ? (n / 100).toFixed(2) : String(n / 100));
  }
  // the {{placeholders}} a template holds, each one once
  function varsOf(s) {
    var seen = {}, out = [];
    (String(s === undefined || s === null ? '' : s).match(/\{\{[a-zA-Z0-9_]+\}\}/g) || []).forEach(function (v) {
      if (seen[v]) return;
      seen[v] = true;
      out.push(v);
    });
    return out;
  }
  // the placeholders an edit dropped. The ship fills those by name, so
  // a template that loses one sends an email with a hole in it.
  function missingVars(orig, next) {
    var have = varsOf(next);
    return varsOf(orig).filter(function (v) { return have.indexOf(v) < 0; });
  }
  // the email templates a copy document holds, each with the keys of
  // its subject and its body
  function mailGroups(doc) {
    var by = {};
    Object.keys(doc || {}).forEach(function (k) {
      var hit = /^email\.([a-z0-9_]+)\.(subject|body|sign_line)$/.exec(k);
      if (!hit) return;
      by[hit[1]] = by[hit[1]] || {};
      by[hit[1]][hit[2]] = k;
    });
    return by;
  }
  // how old the roster on screen is, in words
  function ageText(then, now) {
    var ms = Number(now) - Number(then);
    if (!(ms >= 0)) return '';
    var mins = Math.round(ms / 60000);
    if (mins < 1) return 'a moment old';
    if (mins < 60) return mins + (mins === 1 ? ' minute old' : ' minutes old');
    var hrs = Math.round(mins / 60);
    return hrs + (hrs === 1 ? ' hour old' : ' hours old');
  }
  // ---- what an action does before the ship has said so ----
  // the registration an op leaves behind, as the ship would leave it.
  // The page paints this at once and the read that follows confirms
  // it. `pending` marks it as painted and not yet confirmed.
  function patchReg(r, body, by, at) {
    var op = (body || {}).op;
    var out = JSON.parse(JSON.stringify(r || {}));
    var what = '';
    if (op === 'promote') {
      out.status = 'waiver';
      out.position = 0;
      out.promoted = true;
      what = 'promoted from the wait list';
    } else if (op === 'assist') {
      // approving a party whose fee was set by hand lowers it rather
      // than waiving it, so they land at the payment step owing it
      var waive = body.approve && !body.lower;
      out.status = waive ? 'complete' : 'payment';
      if (waive) {
        out.payment = Object.assign({}, out.payment, { method: 'assistance', amount: 0, gift: 0, at: at, refunded: false });
      }
      what = body.approve
        ? (body.lower ? 'assistance approved: the fee set by hand is due' : 'assistance approved: the fee is waived')
        : 'assistance declined';
    } else if (op === 'pay') {
      out.payment = { method: body.method, amount: body.amount, gift: body.gift,
        ref: body.ref, note: body.note, at: at, refunded: false };
      out.status = 'complete';
      what = 'payment recorded';
    } else if (op === 'fee-due') {
      out.status = 'payment';
      out.payment = Object.assign({}, out.payment, { method: 'none', amount: 0, gift: 0, at: null });
      what = 'the waived fee is due after all';
    } else if (op === 'owed') {
      // the fee is what the ship computes unless an organizer says
      // otherwise, so the painted row carries the figure straight away
      if (!body.clear) out.fees = body.amount;
      what = body.clear ? 'fee put back to the computed one' : 'fee set by hand';
    } else if (op === 'waiver-paper') {
      out.waiver = Object.assign({}, out.waiver, { method: 'paper', status: 'completed', at: at });
      // the ship counts the mark as everyone's signature
      (out.waivers || []).forEach(function (w) { w.signed = true; });
      what = 'waiver signed on paper';
    } else if (op === 'paper') {
      var pw = (out.waivers || [])[body.i];
      if (!pw) return null;
      pw.signed = true;
      what = 'paper: ' + pw.first + ' ' + pw.last;
    } else if (op === 'refund') {
      out.payment = Object.assign({}, out.payment, { refunded: true });
      what = 'payment refunded';
    } else if (op === 'exempt') {
      out.exempt = !!body.on;
      what = body.on ? 'exempted from the caps' : 'no longer exempt';
    } else if (op === 'reinstate') {
      out.status = out.prior || 'waiver';
      out.prior = '';
      what = 'reinstated';
    } else if (op === 'cancel') {
      out.prior = out.status;
      out.status = 'cancelled';
      out.position = 0;
      what = 'cancelled';
    } else if (op === 'note') {
      out.notes = String(body.notes === undefined ? '' : body.notes);
      what = 'notes changed';
    } else if (op === 'edit') {
      var inp = body.input || {};
      out.track = inp.track;
      out.contact = inp.contact;
      out.org = inp.org;
      out.why = inp.why;
      out.assistance = !!inp.assistance;
      out.together = !!inp.together;
      // an edit replaces the people and keeps each position's check-ins,
      // which is what the ship does with it
      out.people = (inp.people || []).map(function (q, i) {
        var had = ((r || {}).people || [])[i] || {};
        return Object.assign({}, q, { checkins: had.checkins });
      });
      what = 'edited';
    } else if (op === 'resend') {
      what = 'resent ' + String(body.template || '');
    } else {
      return null;
    }
    out.history = ((r || {}).history || []).concat([{ at: at, by: by, what: what }]);
    out.pending = true;
    return out;
  }
  // has the copy the ship answered caught up with what was painted?
  function settled(r, body) {
    var op = (body || {}).op;
    if (!r) return false;
    if (op === 'promote') return r.status === 'waiver';
    if (op === 'assist') return r.status === (body.approve && !body.lower ? 'complete' : 'payment');
    if (op === 'pay') return (r.payment || {}).method === body.method;
    if (op === 'waiver-paper') return (r.waiver || {}).method === 'paper';
    if (op === 'refund') return !!(r.payment || {}).refunded;
    if (op === 'paper') return !!((r.waivers || [])[body.i] || {}).signed;
    if (op === 'exempt') return !!r.exempt === !!body.on;
    if (op === 'reinstate') return r.status !== 'cancelled';
    if (op === 'cancel') return r.status === 'cancelled';
    if (op === 'note') return String(r.notes || '') === String(body.notes || '');
    // a cleared fee goes back to the computed one, which this page does
    // not know, so the read is taken as settled either way
    if (op === 'fee-due') return r.status === 'payment' && (r.payment || {}).method !== 'assistance';
    if (op === 'owed') return body.clear ? true : Number(r.fees) === Number(body.amount);
    return true;
  }
  // how long a painted action may wait for the ship to show it. The
  // writer answers in well under a second, so a patch still unconfirmed
  // after this was refused and is never coming back.
  var HOLD = 15000;
  // what to do with the action this page painted, given the copy the
  // ship just answered: it shows the change ('settled'), it has not
  // shown it yet ('waiting'), or the deadline passed and the local
  // patch must go ('stale').
  function verdict(waiting, got, now) {
    if (!waiting) return 'settled';
    if (settled(got, waiting.body)) return 'settled';
    if (Number(now) - Number(waiting.at) >= HOLD) return 'stale';
    return 'waiting';
  }
  // the roster row a registration makes, keeping what the row holds and
  // the registration does not
  function patchRow(row, r) {
    var out = Object.assign({}, row || {});
    var pay = r.payment || {};
    out.status = r.status;
    if (r.status !== 'waitlist') out.position = 0;
    out.paid = pay.method || 'none';
    out.amount = Number(pay.amount) || 0;
    out.gift = Number(pay.gift) || 0;
    out.refunded = !!pay.refunded;
    out.waiver = (r.waiver || {}).status || 'none';
    out.exempt = !!r.exempt;
    out.assistance = !!r.assistance;
    out.track = r.track || out.track;
    if (r.contact) {
      out.email = r.contact.email;
      out.phone = r.contact.phone;
      out.state = r.contact.state;
    }
    if (r.org !== undefined) out.org = r.org;
    if (r.people) {
      out.people = r.people.length;
      out.names = r.people.map(function (q) { return q.last + ', ' + q.first; });
    }
    out.pending = !!r.pending;
    return out;
  }

  // what a manual add landed as, in the words an organizer uses. The
  // bare status name reads as jargon in a sentence, and it is the one
  // line that tells them whether there is anything left to do.
  function addedText(status) {
    var said = { waitlist: 'Added and wait-listed',
      waiver: 'Added, waiting on the waiver',
      payment: 'Added, waiting on payment',
      assistance: 'Added, waiting on the assistance decision',
      complete: 'Added and complete',
      draft: 'Added, not finished yet' };
    return said[String(status)] || ('Added. It is ' + String(status) + ' now.');
  }

  // the addresses of a set of rows, each once, for a mail client's To
  // line. Lowercased so a pilgrim who typed their address twice with
  // different capitals is one person, and blanks (a phone-only draft)
  // are left out.
  function emailsOf(rows) {
    var seen = {}, out = [];
    (rows || []).forEach(function (r) {
      var e = String(r.email || '').trim().toLowerCase();
      if (!e || seen[e]) return;
      seen[e] = true;
      out.push(e);
    });
    return out;
  }
  // every word typed must be somewhere in the row: "Mary Smith" finds
  // "Smith, Mary", a phone typed with dashes finds one stored bare, and
  // a trailing space matches nothing extra
  function matches(r, q) {
    var words = String(q || '').toLowerCase().split(/\s+/).filter(Boolean);
    if (!words.length) return true;
    var digits = String(r.phone || '').replace(/\D/g, '');
    var hay = [r.email, r.phone, digits, r.org, r.id].concat(r.names || []).join(' ').toLowerCase();
    // the same text with its punctuation dropped, so a phone with
    // dashes and an O'Brien are found either way they are typed
    hay += ' ' + hay.replace(/[^a-z0-9@. ]/g, '');
    return words.every(function (w) {
      var bare = w.replace(/[^a-z0-9@.]/g, '');
      return hay.indexOf(w) >= 0 || (bare && hay.indexOf(bare) >= 0);
    });
  }
  // the emails of every row that is neither a draft nor cancelled: a
  // draft with one of these addresses was finished under another row
  function liveEmails(regs) {
    var out = {};
    (regs || []).forEach(function (r) {
      if (r.status === 'draft' || r.status === 'cancelled') return;
      var e = String(r.email || '').trim().toLowerCase();
      if (e) out[e] = true;
    });
    return out;
  }
  function superseded(r, live) {
    return r.status === 'draft' && !!live[String(r.email || '').trim().toLowerCase()];
  }

  // What a Save on the settings screen sends the ship.
  //
  // The screen shows the fees in dollars while the document holds cents,
  // and it used to convert the document's own cents as if they were the
  // dollars on screen. A save that left the fee boxes alone therefore
  // multiplied both fees by a hundred, and two saves reached $75,000.
  // So a typed dollar amount lands in `fees_dollars` and nothing but a
  // typed one is ever converted.
  //
  // The same rule for the plain numbers: an empty box means the person
  // cleared it or never touched it, and neither is a request to set a
  // cap, a hold or a time zone to zero.
  var MONEY = ['full', 'bambino'];
  var WHOLE = ['caps.full', 'caps.bambino', 'caps.social_fri', 'caps.social_sat',
    'caps.late_adds', 'caps.sunday', 'hold_hours'];
  function blank(v) { return v === '' || v === undefined || v === null; }
  function settingsBody(doc, was, toIso) {
    var iso = toIso || fromLocal;
    var old = was || doc || {};
    var out = JSON.parse(JSON.stringify(doc || {}));
    var typed = out.fees_dollars || {};
    delete out.fees_dollars;
    MONEY.forEach(function (k) {
      if (blank(typed[k])) return;
      setPath(out, 'fees.' + k, Math.round((Number(typed[k]) || 0) * 100));
    });
    WHOLE.forEach(function (k) {
      var v = getPath(doc, k);
      setPath(out, k, blank(v) ? (Number(getPath(old, k)) || 0) : (Number(v) || 0));
    });
    var off = getPath(doc, 'event.utc_offset_hours');
    var oldOff = getPath(old, 'event.utc_offset_hours');
    setPath(out, 'event.utc_offset_hours',
      blank(off) ? (blank(oldOff) ? -5 : Math.round(Number(oldOff) || 0)) : Math.round(Number(off) || 0));
    ['window.open', 'window.close', 'window.change_cutoff'].forEach(function (k) {
      var v = getPath(doc, k);
      setPath(out, k, blank(v) ? (getPath(old, k) || '') : iso(v));
    });
    var days = getPath(doc, 'event.days');
    setPath(out, 'event.days', (typeof days === 'string' ? days.split('\n') : days || [])
      .map(function (x) { return String(x).trim(); }).filter(Boolean));
    out.orgs = (typeof doc.orgs === 'string' ? doc.orgs.split('\n') : doc.orgs || [])
      .map(function (x) { return String(x).trim(); }).filter(Boolean);
    return out;
  }

  // ---- the pilgrims in spirit, pure ----
  // which intentions a filter keeps: the flag first (visible means not
  // hidden and not spam), then a tag, then words in the text, the
  // address, the tags or the note
  function intentMatches(i, f) {
    var flag = i.flag || 'none';
    var show = f.show || 'visible';
    if (show === 'visible' && flag !== 'none') return false;
    if (show === 'hidden' && flag !== 'hidden') return false;
    if (show === 'spam' && flag !== 'spam') return false;
    var tags = i.tags || [];
    if (f.tag === '-' && tags.length) return false;
    if (f.tag && f.tag !== '-' && !tags.some(function (t) { return t.toLowerCase() === f.tag.toLowerCase(); })) return false;
    var q = String(f.q || '').trim().toLowerCase();
    if (!q) return true;
    return [i.text, i.email, i.notes, tags.join(' ')].join('\n').toLowerCase().indexOf(q) >= 0;
  }
  // every tag in use, with how many carry it, most used first. Two
  // spellings of one tag count as one, under the first spelling seen.
  function tagCounts(list) {
    var by = {}, order = [];
    (list || []).forEach(function (i) {
      (i.tags || []).forEach(function (t) {
        var k = String(t).toLowerCase();
        if (!by[k]) { by[k] = { tag: t, n: 0 }; order.push(k); }
        by[k].n++;
      });
    });
    return order.map(function (k) { return by[k]; })
      .sort(function (a, b) { return b.n - a.n || a.tag.localeCompare(b.tag); });
  }
  // a tag added to a list that may already hold it in another case
  function withTag(tags, t) {
    var v = String(t || '').trim();
    if (!v) return (tags || []).slice();
    var has = (tags || []).some(function (x) { return x.toLowerCase() === v.toLowerCase(); });
    return has ? tags.slice() : (tags || []).concat([v]);
  }
  function withoutTag(tags, t) {
    return (tags || []).filter(function (x) { return x.toLowerCase() !== String(t).toLowerCase(); });
  }

  // the ship's list with this page's own writes laid over it: one the
  // ship already shows is settled and dropped, one past its deadline is
  // dropped as refused, and the rest stand in for the ship's copy
  function sameIntent(a, b) {
    return !!a && !!b && a.flag === b.flag && a.notes === b.notes &&
      JSON.stringify(a.tags || []) === JSON.stringify(b.tags || []);
  }
  function settleIntents(doc, pending, now) {
    var list = (doc && doc.intents) || [];
    Object.keys(pending).forEach(function (id) {
      var ship = list.filter(function (i) { return i.id === id; })[0];
      if (!ship || sameIntent(ship, pending[id].want) || now > pending[id].until) delete pending[id];
    });
    if (doc) doc.intents = list.map(function (i) { return pending[i.id] ? pending[i.id].want : i; });
    return doc;
  }

  // Helvetica in pdf-lib uses WinAnsi: keep printable ASCII and Latin-1,
  // straighten smart punctuation, strip unsupported diacritics, and fall
  // back to '?' so an unexpected character never breaks PDF generation.
  function pdfText(s) {
    var t = String(s === undefined || s === null ? '' : s)
      .replace(/[\u2018\u2019]/g, "'").replace(/[\u201c\u201d]/g, '"').replace(/[\u2013\u2014]/g, '-');
    var out = '';
    for (var i = 0; i < t.length; i++) {
      var ch = t[i], cp = ch.charCodeAt(0);
      if ((cp >= 0x20 && cp <= 0x7e) || (cp >= 0xa0 && cp <= 0xff)) {
        out += ch;
      } else {
        var n = ch;
        try { n = ch.normalize('NFD').replace(/[\u0300-\u036f]/g, ''); } catch (e) { }
        n = n.replace(/[^\x20-\x7e\xa0-\xff]/g, '?');
        out += n || '?';
      }
    }
    return out;
  }
  // pair each person in the party with their own drawn signature records,
  // claiming records in order so two people of the same name and age do
  // not both stamp the first person's signature
  function pdfPairs(waivers, sigs) {
    var used = [], out = [];
    (waivers || []).forEach(function (w) {
      var mine = [];
      (sigs || []).forEach(function (x, idx) {
        if (used[idx] || x.role === 'paper' || !!x.child !== !!w.child) return;
        if (String(x.first).toLowerCase() !== String(w.first).toLowerCase()) return;
        if (String(x.last).toLowerCase() !== String(w.last).toLowerCase()) return;
        mine.push({ s: x, idx: idx });
      });
      if (!mine.length) return;
      var picked = [mine[0]];
      if (w.child) {
        var firstSigner = String(mine[0].s.signer || '').trim().toLowerCase();
        var second = mine.slice(1).filter(function (m) {
          return String(m.s.signer || '').trim().toLowerCase() !== firstSigner;
        })[0];
        if (second) picked.push(second);
      }
      picked.forEach(function (m) { used[m.idx] = true; });
      out.push({ w: w, sigs: picked.map(function (m) { return m.s; }) });
    });
    return out;
  }

  // each person's own records, for the party page. A person takes what
  // their signature needs, an adult one record and a child a paper one
  // or two guardians who differ, claimed in party order so two people
  // of one name do not both show the first one's
  function whoSigned(waivers, sigs) {
    var used = [];
    var low = function (s) { return String(s || '').trim().toLowerCase(); };
    return (waivers || []).map(function (w) {
      var mine = [];
      (sigs || []).forEach(function (x, k) {
        if (used[k] || !!x.child !== !!w.child || low(x.first) !== low(w.first) || low(x.last) !== low(w.last)) return;
        mine.push(k);
      });
      var paper = mine.filter(function (k) { return sigs[k].role === 'paper'; });
      var picked = mine.slice(0, 1);
      if (w.child && paper.length) picked = paper.slice(0, 1);
      else if (w.child) {
        var g = mine.filter(function (k) { return sigs[k].role === 'guardian'; });
        var two = g.filter(function (k) { return low(sigs[k].signer) !== low(sigs[g[0]].signer); })[0];
        picked = g.slice(0, 1).concat(two === undefined ? [] : [two]);
      }
      picked.forEach(function (k) { used[k] = true; });
      return picked.map(function (k) { return sigs[k]; });
    });
  }

  var pure = {
    whoSigned: whoSigned,
    settleIntents: settleIntents,
    intentMatches: intentMatches, tagCounts: tagCounts, withTag: withTag, withoutTag: withoutTag,
    setPath: setPath, getPath: getPath,
    esc: esc, money: money, varsOf: varsOf, missingVars: missingVars, mailGroups: mailGroups,
    ageText: ageText, patchReg: patchReg, settled: settled, patchRow: patchRow,
    verdict: verdict, addedText: addedText, HOLD: HOLD,
    emailsOf: emailsOf, matches: matches, liveEmails: liveEmails, superseded: superseded,
    settingsBody: settingsBody, pdfText: pdfText, pdfPairs: pdfPairs,
  };
  if (typeof module !== 'undefined' && module.exports) { module.exports = pure; }
  if (typeof document === 'undefined') { return; }

  var view = document.getElementById('view');
  var sayEl = document.getElementById('say');
  var liveEl = document.getElementById('live');
  var actorEl = document.getElementById('actor');
  var promptEl = document.getElementById('prompt');
  var busyEl = document.getElementById('busy');

  var roster = null, pub = null, detail = null;
  var dayDoc = null, dayFilters = { seg: 'missing', q: '', again: false, force: false }, mailing = null;
  var signMailing = false, signSaid = '';
  var SIGN_WHO = 'Goes to the contact email of each complete registration with someone still to sign, once each. ' +
    'Nobody on the wait list, cancelled, or not yet paid. Press it again later to reach parties that completed since.';
  var model = null, before = null;
  var settingsDoc = null, copyDoc = null, countsDoc = null;
  // the counts fields typed on this screen since it was read, path to
  // value. Only these go up: the ship merges them into what it holds,
  // so figures a volunteer saved meanwhile are never sent back over.
  var countsEdits = {};
  var intentsDoc = null;      // GET /intents: the signup mode and every intention
  var spFilters = { q: '', tag: '', show: 'visible' };
  var noteDrafts = {};        // an organizer's note typed and not yet saved, by id
  // what this page wrote and the ship has not shown back yet, by id. The
  // ship answers before its writer applies, so a read in between would
  // paint the old copy; this one outranks it until it shows up, or
  // until the deadline says the writer refused it.
  var intentPending = {};
  var dry = null, fileBody = null, fileName = '';
  var sortBy = { col: 'created', up: false };
  var filters = { seg: 'active', q: '', track: 'all' };
  var dirty = false;          // something typed on this view and not yet saved
  var lastHash = location.hash, restoring = false;
  var routeGen = 0, lastRev = null, refreshTimer = null;
  // the HTML now on screen, and which view it was painted for
  var painted = null, paintedAt = '';
  var copyWas = null;         // the email templates as the ship last gave them
  var settingsWas = null;     // the settings as the ship last gave them, for the boxes left blank
  var waitingOn = null;       // the op the page painted and the ship has not confirmed
  var rosterAge = '';         // how old the roster on screen is, when it came from this browser
  var busy = 0;               // how many fetches are in flight
  var RKEY = 'register.admin.roster';

  // ---- helpers ----
  function cents(dollars) { return Math.round((Number(dollars) || 0) * 100); }
  function day(t) { return t ? String(t).slice(0, 10) : ''; }
  function when(t) { return t ? String(t).replace('T', ' ').replace('Z', '') : ''; }
  function say(msg, good) {
    sayEl.hidden = !msg;
    sayEl.className = 'say' + (good ? ' ok' : '');
    sayEl.textContent = msg || '';
  }
  // the writer would not take what the page painted. The ship's own copy
  // goes back on screen and this line says why, for a few seconds, which
  // is why the read that follows leaves the line alone.
  var noticeUntil = 0, noticeTimer = null;
  function refused() {
    noticeUntil = Date.now() + 5000;
    say('The ship would not take that change.');
    clearTimeout(noticeTimer);
    noticeTimer = setTimeout(function () { noticeUntil = 0; say(''); }, 5000);
  }
  // the bar at the top counts fetches, not one flag: two calls in
  // flight must not have the first one to answer clear the bar
  function track(p) {
    busy += 1;
    busyEl.hidden = false;
    function done() { busy -= 1; if (busy < 1) { busy = 0; busyEl.hidden = true; } }
    return p.then(function (d) { done(); return d; }, function (e) { done(); throw e; });
  }
  // a button that started a fetch: disabled with a spinner until the
  // ship answers. A button a re-render replaces takes its spinner with
  // it, which is what should happen.
  function spin(el) {
    if (!el || el.disabled) return function () { };
    el.disabled = true;
    var tag = document.createElement('span');
    tag.className = 'spin';
    el.appendChild(tag);
    return function () {
      el.disabled = false;
      if (tag.parentNode) tag.parentNode.removeChild(tag);
    };
  }
  function loading() { return '<div class="loading"><span class="spin"></span>Loading</div>'; }
  function api(url, opts) {
    return track(fetch(url, opts || {}).then(function (r) {
      return r.text().then(function (txt) {
        var d = {};
        try { d = txt ? JSON.parse(txt) : {}; } catch (e) { d = {}; }
        if (!r.ok) {
          var err = new Error(d.error || ('http ' + r.status));
          err.status = r.status; err.code = d.code;
          throw err;
        }
        return d;
      });
    }));
  }
  function read(path) { return api(ADMIN + path); }
  // every mutating call names the organizer; the ship refuses one that
  // does not, and that refusal reopens the prompt
  // the name as an HTTP header can carry it (see the check-in app): a
  // name with letters past Latin-1 made every write fail in fetch
  function headerName(a) {
    var t = String(a || '');
    try { t = t.normalize('NFD'); } catch (e) { }
    t = t.replace(/[\u0300-\u036f]/g, '').replace(/[^\x20-\x7e]/g, '').trim();
    return t || 'organizer';
  }
  function write(path, body, method) {
    return api(ADMIN + path, {
      method: method || 'POST',
      headers: { 'content-type': 'application/json', 'x-actor': headerName(actor) },
      body: JSON.stringify(body === undefined ? {} : body)
    }).catch(function (e) {
      if (e.status === 400 && /actor/.test(String(e.message))) askActor();
      throw e;
    });
  }
  // the check-in route is the volunteers' own, not under /admin, so it
  // needs its own call. It names the organizer the same way.
  function writeApi(path, body) {
    return api(API + path, {
      method: 'POST',
      headers: { 'content-type': 'application/json', 'x-actor': headerName(actor) },
      body: JSON.stringify(body === undefined ? {} : body)
    }).catch(function (e) {
      if (e.status === 400 && /actor/.test(String(e.message))) askActor();
      throw e;
    });
  }
  // the clipboard API needs https or localhost; on a plain http ship the
  // old selection trick still works
  function copyText(text) {
    if (navigator.clipboard && window.isSecureContext) return navigator.clipboard.writeText(text);
    return new Promise(function (resolve, reject) {
      var ta = document.createElement('textarea');
      ta.value = text;
      ta.setAttribute('readonly', '');
      ta.style.position = 'fixed'; ta.style.top = '-1000px';
      document.body.appendChild(ta);
      ta.select();
      var ok = false;
      try { ok = document.execCommand('copy'); } catch (e) { ok = false; }
      document.body.removeChild(ta);
      if (ok) resolve(); else reject(new Error('copy refused'));
    });
  }
  // the party's check-ins for a day, as ticks
  function ticks(r) {
    var got = r.checked || {};
    var out = DAYS.map(function (d) {
      var n = Number(got[d[0]]) || 0;
      if (!n) return '';
      return '<span class="tag">' + esc(d[1].slice(0, 3)) + (n === Number(r.people) ? '' : ' ' + n) + '</span>';
    }).join('');
    return out || '<span class="muted">-</span>';
  }
  function toLocal(iso) {
    if (!iso) return '';
    var d = new Date(iso);
    if (isNaN(d.getTime())) return '';
    var p = function (n) { return (n < 10 ? '0' : '') + n; };
    return d.getFullYear() + '-' + p(d.getMonth() + 1) + '-' + p(d.getDate()) +
      'T' + p(d.getHours()) + ':' + p(d.getMinutes());
  }
  function fromLocal(v) {
    if (!v) return '';
    var d = new Date(v);
    if (isNaN(d.getTime())) return '';
    return d.toISOString().replace(/\.\d+Z$/, 'Z');
  }
  function getPath(obj, path) {
    var ks = String(path).split('.'), o = obj;
    for (var i = 0; i < ks.length; i++) { if (o === undefined || o === null) return undefined; o = o[ks[i]]; }
    return o;
  }
  function setPath(obj, path, val) {
    var ks = String(path).split('.'), o = obj;
    for (var i = 0; i < ks.length - 1; i++) {
      // A non-object on the way down is replaced, not walked into. It
      // used to be walked into when it was truthy, and assigning a
      // property to a primitive is a silent no-op outside strict mode:
      // the edit vanished and the Save wrote the old value straight
      // back. `at_capacity` was stored as a bare boolean for a day, so
      // ticking at_capacity.full on top of it did nothing at all and
      // the box came back unticked.
      if (!o[ks[i]] || typeof o[ks[i]] !== 'object') o[ks[i]] = {};
      o = o[ks[i]];
    }
    o[ks[ks.length - 1]] = val;
  }

  // ---- the organizer's name ----
  var actor = '';
  try { actor = localStorage.getItem('register.actor') || ''; } catch (e) { }
  var queued = null;
  function drawActor() {
    actorEl.textContent = actor ? 'Acting as ' + actor : 'Set your name';
  }
  function askActor() {
    promptEl.hidden = false;
    var f = document.getElementById('actor-name');
    f.value = actor;
    f.focus();
  }
  function saveActor() {
    var v = String(document.getElementById('actor-name').value || '').trim();
    if (!v) return;
    actor = v.slice(0, 64);
    try { localStorage.setItem('register.actor', actor); } catch (e) { }
    promptEl.hidden = true;
    drawActor();
    var q = queued; queued = null;
    if (q) q();
  }
  // a mutating click with no name yet opens the prompt and goes on after
  function act(fn) {
    if (actor) return fn();
    queued = fn;
    askActor();
  }
  actorEl.addEventListener('click', askActor);
  document.getElementById('actor-save').addEventListener('click', saveActor);
  document.getElementById('actor-cancel').addEventListener('click', function () {
    queued = null; promptEl.hidden = true;
  });
  document.getElementById('actor-name').addEventListener('keydown', function (ev) {
    if (ev.key === 'Enter') { ev.preventDefault(); saveActor(); }
  });

  // ---- the party form, the public form's field list ----
  function blankPerson() {
    return {
      first: '', last: '', child: false, days: { fri: false, sat: false, sun: false }, sun_ten: false,
      social_fri: false, social_sat: false,
      mass_fri: false, mass_sat: false, mass_sun: false,
      holy_hour: false, bus: false, trolley: false,
      first_bsc: false, knight_dame: false, volunteer: false
    };
  }
  function blankParty(track) {
    return {
      track: track || 'full',
      contact: { email: '', phone: '', street: '', city: '', state: '', zip: '' },
      org: '', why: '', assistance: false, together: false, notes: '', exempt: false,
      people: [blankPerson()]
    };
  }
  function fromReg(r) {
    var keys = Object.keys(blankPerson());
    return {
      track: r.track, contact: r.contact, org: r.org, why: r.why,
      assistance: !!r.assistance, together: !!r.together, notes: r.notes || '',
      exempt: !!r.exempt,
      people: (r.people || []).map(function (p) {
        var q = {};
        keys.forEach(function (k) { q[k] = k === 'days' ? { fri: !!p.days.fri, sat: !!p.days.sat, sun: !!p.days.sun } : p[k]; });
        return q;
      })
    };
  }
  function partyInput(m) {
    return {
      track: m.track, contact: m.contact, org: m.org, why: m.why,
      assistance: !!m.assistance, together: !!m.together,
      people: m.people.map(function (p) {
        var q = JSON.parse(JSON.stringify(p));
        delete q.checkins;
        return q;
      })
    };
  }

  // the states, matching the pilgrim's own form: the two-letter code is
  // stored, the whole name is read. A record taken before the list
  // existed keeps whatever it holds as its own first option.
  var STATES = [
    ['AL', 'Alabama'], ['AK', 'Alaska'], ['AZ', 'Arizona'], ['AR', 'Arkansas'],
    ['CA', 'California'], ['CO', 'Colorado'], ['CT', 'Connecticut'], ['DE', 'Delaware'],
    ['DC', 'District of Columbia'], ['FL', 'Florida'], ['GA', 'Georgia'], ['HI', 'Hawaii'],
    ['ID', 'Idaho'], ['IL', 'Illinois'], ['IN', 'Indiana'], ['IA', 'Iowa'],
    ['KS', 'Kansas'], ['KY', 'Kentucky'], ['LA', 'Louisiana'], ['ME', 'Maine'],
    ['MD', 'Maryland'], ['MA', 'Massachusetts'], ['MI', 'Michigan'], ['MN', 'Minnesota'],
    ['MS', 'Mississippi'], ['MO', 'Missouri'], ['MT', 'Montana'], ['NE', 'Nebraska'],
    ['NV', 'Nevada'], ['NH', 'New Hampshire'], ['NJ', 'New Jersey'], ['NM', 'New Mexico'],
    ['NY', 'New York'], ['NC', 'North Carolina'], ['ND', 'North Dakota'], ['OH', 'Ohio'],
    ['OK', 'Oklahoma'], ['OR', 'Oregon'], ['PA', 'Pennsylvania'], ['RI', 'Rhode Island'],
    ['SC', 'South Carolina'], ['SD', 'South Dakota'], ['TN', 'Tennessee'], ['TX', 'Texas'],
    ['UT', 'Utah'], ['VT', 'Vermont'], ['VA', 'Virginia'], ['WA', 'Washington'],
    ['WV', 'West Virginia'], ['WI', 'Wisconsin'], ['WY', 'Wyoming'],
    ['AS', 'American Samoa'], ['GU', 'Guam'], ['MP', 'Northern Mariana Islands'],
    ['PR', 'Puerto Rico'], ['VI', 'U.S. Virgin Islands'],
    ['AA', 'Armed Forces Americas'], ['AE', 'Armed Forces Europe'], ['AP', 'Armed Forces Pacific'],
  ];
  function stateField(k, label, value) {
    var v = String(value === undefined || value === null ? '' : value);
    var known = STATES.some(function (s) { return s[0] === v; });
    return '<label>' + esc(label) + '<select data-k="' + k + '">' +
      '<option value=""' + (v ? '' : ' selected') + '></option>' +
      (v && !known ? '<option value="' + esc(v) + '" selected>' + esc(v) + '</option>' : '') +
      STATES.map(function (s) {
        return '<option value="' + s[0] + '"' + (s[0] === v ? ' selected' : '') + '>' +
          esc(s[1]) + '</option>';
      }).join('') + '</select></label>';
  }

  function field(k, label, value, type, extra) {
    return '<label>' + esc(label) + '<input type="' + esc(type || 'text') +
      '" data-k="' + esc(k) + '" value="' + esc(value === undefined || value === null ? '' : value) + '"' + (extra || '') + '></label>';
  }
  function box(k, label, on) {
    return '<label class="check"><input type="checkbox" data-k="' + esc(k) + '"' + (on ? ' checked' : '') +
      '><span>' + esc(label) + '</span></label>';
  }
  function personCard(p, i, m) {
    var k = 'people.' + i + '.';
    var out = '<div class="card"><h3>Person ' + (i + 1) +
      (m.people.length > 1 ? ' <button type="button" class="btn quiet small" data-act="remove-person" data-i="' + i + '">Remove</button>' : '') + '</h3>';
    out += '<div class="row">' + field(k + 'first', 'First name', p.first) + field(k + 'last', 'Last name', p.last) + '</div>';
    out += box(k + 'child', 'Under 18', p.child);
    if (i === 0 || !m.together) {
      out += '<h3>Walking days</h3>';
      if (m.track === 'full') {
        out += box(k + 'days.fri', 'Friday', p.days.fri) + box(k + 'days.sat', 'Saturday', p.days.sat) +
          box(k + 'days.sun', 'Sunday', p.days.sun) + box(k + 'sun_ten', 'Sunday: the 10 miles, not the last 2.5', p.sun_ten);
      } else {
        out += box(k + 'days.sun', 'Sunday', p.days.sun);
      }
      out += box(k + 'social_fri', 'Friday social', p.social_fri) + box(k + 'social_sat', 'Saturday social', p.social_sat) +
        box(k + 'mass_fri', 'Friday Mass', p.mass_fri) + box(k + 'mass_sat', 'Saturday Mass', p.mass_sat) +
        box(k + 'mass_sun', 'Sunday Mass', p.mass_sun) + box(k + 'holy_hour', 'Holy Hour', p.holy_hour) +
        box(k + 'bus', 'Bus', p.bus) + box(k + 'trolley', 'Sunday trolley (Shrine to the Cathedral and back)', p.trolley);
    }
    out += box(k + 'first_bsc', 'First Baby Steps Camino', p.first_bsc) +
      box(k + 'knight_dame', 'Knight or Dame', p.knight_dame) + box(k + 'volunteer', 'Volunteering', p.volunteer);
    if (p.checkins && Object.keys(p.checkins).length) {
      out += '<p class="help">Checked in on: ' + esc(Object.keys(p.checkins).join(', ')) + '</p>';
    }
    return out + '</div>';
  }
  function partyForm(m) {
    var c = m.contact;
    var out = '<div class="card"><h3>Contact</h3>';
    out += '<label>Track<select data-k="track">' +
      ['full', 'bambino'].map(function (t) {
        return '<option value="' + t + '"' + (m.track === t ? ' selected' : '') + '>' + t + '</option>';
      }).join('') + '</select></label>';
    out += '<div class="row">' + field('contact.email', 'Email', c.email, 'email') + field('contact.phone', 'Phone', c.phone, 'tel') + '</div>';
    if (!m.isAdd && c.email) out += '<p class="help"><a href="mailto:' + esc(c.email) + '">Write to ' + esc(c.email) + '</a></p>';
    out += field('contact.street', 'Street', c.street);
    out += '<div class="row3">' + field('contact.city', 'City', c.city) +
      stateField('contact.state', 'State', c.state) + field('contact.zip', 'ZIP', c.zip) + '</div>';
    out += field('org', 'Organization', m.org);
    out += '<label>Why they are walking<textarea data-k="why">' + esc(m.why) + '</textarea></label>';
    out += box('assistance', 'Requests financial assistance', m.assistance);
    out += box('exempt', 'Exempt from the track caps', m.exempt);
    // a manual add has no notes route yet, so the field waits for the detail
    if (!m.isAdd) out += '<label>Organizers’ notes<textarea data-k="notes">' + esc(m.notes) + '</textarea></label>';
    out += '</div>';
    if (m.people.length > 1) out += '<div class="card soft">' + box('together', 'Copy the first person\'s choices to everyone else', m.together) + '</div>';
    m.people.forEach(function (p, i) { out += personCard(p, i, m); });
    var cap = (roster && roster.caps ? roster.caps.party : 12) || 12;
    if (m.people.length < cap) out += '<p><button type="button" class="btn quiet small" data-act="add-person">Add a person</button></p>';
    return out;
  }

  // ---- the roster ----
  function inSegment(r, seg, liveMail) {
    var live = r.status !== 'draft' && r.status !== 'cancelled';
    if (seg === 'all') return true;
    if (seg === 'active') return live;
    if (seg === 'complete') return r.status === 'complete';
    if (seg === 'pending') return r.status === 'waiver' || r.status === 'payment' || r.status === 'assistance';
    // filled in the form and stopped before finishing. A party promoted
    // off the wait list is also at the waiver step, but it is waiting
    // on the links it was sent, so it stays out of this one.
    if (seg === 'waiver') return r.status === 'waiver' && !r.promoted;
    if (seg === 'payment') return r.status === 'payment';
    if (seg === 'waitlist') return r.status === 'waitlist';
    if (seg === 'assistance') return r.status === 'assistance' || r.assistance;
    if (seg === 'unpaid') return live && r.paid === 'none';
    if (seg === 'unsigned') return live && r.waiver !== 'completed';
    // a complete party with anyone whose own waiver is not in
    if (seg === 'nowaiver') return r.status === 'complete' && Number(r.unsigned) > 0;
    if (seg === 'draft') return r.status === 'draft' && !superseded(r, liveMail || {});
    if (seg === 'cancelled') return r.status === 'cancelled';
    if (seg === 'bambino') return r.track === 'bambino';
    if (seg === 'nonwalker') return !!r.nonwalker;
    // any first-timer in the party puts it in this one
    if (seg === 'first') return !!r.first_bsc;
    if (seg === 'malta') return (r.knight_dame || r.volunteer) && String(r.state || '').trim().toUpperCase() === 'FL';
    if (seg === 'exempt') return !!r.exempt;
    if (seg === 'admin') return r.source === 'admin';
    return true;
  }
  function sortKey(r, col) {
    if (col === 'name') return String((r.names || [])[0] || '').toLowerCase();
    if (col === 'state') return String(r.state || '').toUpperCase();
    if (col === 'fees') return Number(r.fees) || 0;
    return String(r[col] || '');
  }
  function rows() {
    var liveMail = liveEmails(roster.regs);
    var out = (roster.regs || []).filter(function (r) {
      return inSegment(r, filters.seg, liveMail) && matches(r, filters.q) &&
        (filters.track === 'all' || r.track === filters.track);
    });
    out.sort(function (a, b) {
      var x = sortKey(a, sortBy.col), y = sortKey(b, sortBy.col);
      if (x === y) return String(a.id) < String(b.id) ? -1 : 1;
      return (x < y ? -1 : 1) * (sortBy.up ? 1 : -1);
    });
    return out;
  }
  function head(col, label, extra) {
    var arrow = sortBy.col === col ? (sortBy.up ? ' ↑' : ' ↓') : '';
    return '<th class="sortable' + (extra || '') + '" data-sort="' + col + '">' + esc(label) + arrow + '</th>';
  }
  function rosterView() {
    var all = roster.regs || [];
    var liveMail = liveEmails(all);
    var drafts = all.filter(function (r) { return r.status === 'draft' && !superseded(r, liveMail); }).length;
    var out = '<h1>Roster</h1>';
    out += '<div class="bar">';
    out += '<div><label>Segment</label><select id="f-seg">' + SEGMENTS.map(function (s) {
      return '<option value="' + s[0] + '"' + (filters.seg === s[0] ? ' selected' : '') + '>' + esc(s[1]) + '</option>';
    }).join('') + '</select></div>';
    out += '<div><label>Search</label><input type="text" id="f-q" placeholder="Name, email, phone or group" value="' + esc(filters.q) + '"></div>';
    out += '<div><label>Track</label><select id="f-track">' + ['all', 'full', 'bambino'].map(function (t) {
      return '<option value="' + t + '"' + (filters.track === t ? ' selected' : '') + '>' + t + '</option>';
    }).join('') + '</select></div>';
    out += '<div><label>&nbsp;</label><a class="btn quiet small" href="#add">Add a registration</a></div>';
    var list = rows();
    var mails = emailsOf(list);
    out += '<div><label>&nbsp;</label><button type="button" class="btn quiet small" data-act="copy-emails"' +
      (mails.length ? '' : ' disabled') + ' title="The addresses of the rows shown, for a mail client">Copy ' +
      esc(mails.length) + (mails.length === 1 ? ' email' : ' emails') + '</button></div>';
    out += '</div>';
    out += '<p class="muted">' + esc(roster.counts.full + ' of ' + roster.caps.full + ' pilgrims, ' +
      roster.counts.bambino + ' of ' + roster.caps.bambino + ' Bambino, ' +
      roster.counts.waitlist + ' on the wait list, ' + drafts + ' drafts') +
      (rosterAge ? ' <span class="stale">kept in this browser, ' + esc(rosterAge) + '</span>' : '') + '</p>';
    out += '<table><thead><tr>' +
      head('name', 'Party') + head('state', 'State') + head('status', 'Status') + head('track', 'Track') +
      '<th class="num">People</th><th class="num">Walkers</th>' +
      head('created', 'Created') + head('fees', 'Fees', ' num') +
      '<th>Paid</th><th>Waiver</th><th>Check-ins</th><th>Flags</th></tr></thead><tbody>';
    list.forEach(function (r) {
      var names = (r.names || []).join('; ');
      var flags = '';
      if (r.exempt) flags += '<span class="tag">exempt</span>';
      if (r.assistance) flags += '<span class="tag">assist</span>';
      if (r.source === 'admin') flags += '<span class="tag">admin</span>';
      if (r.nonwalker) flags += '<span class="tag">non-walker</span>';
      if (r.first_bsc) flags += '<span class="tag">1st</span>';
      if (r.knight_dame) flags += '<span class="tag">K/D</span>';
      if (r.volunteer) flags += '<span class="tag">vol</span>';
      if (r.refunded) flags += '<span class="tag">refunded</span>';
      out += '<tr' + (r.pending ? ' class="pending"' : '') + '><td><a href="#reg/' + esc(r.id) + '">' + esc(names || r.email || r.id) + '</a>' +
        '<div class="muted">' + (r.email ? '<a href="mailto:' + esc(r.email) + '">' + esc(r.email) + '</a>' : '') +
        (r.org ? ' &middot; ' + esc(r.org) : '') + '</div></td>' +
        '<td>' + esc(r.state) + '</td>' +
        '<td><span class="badge ' + esc(r.status) + '">' + esc(r.status) + '</span>' +
        (r.position ? ' <span class="muted">#' + esc(r.position) + '</span>' : '') + '</td>' +
        '<td>' + esc(r.track) + '</td>' +
        '<td class="num">' + esc(r.people) + '</td><td class="num">' + esc(r.walkers) + '</td>' +
        '<td>' + esc(day(r.created)) + '</td>' +
        '<td class="num">' + esc(money(r.fees)) + '</td>' +
        '<td>' + esc(r.paid === 'none' ? '' : r.paid) + '</td>' +
        '<td>' + esc(r.waiver === 'none' ? '' : r.waiver) + '</td>' +
        '<td>' + ticks(r) + '</td>' +
        '<td>' + flags + '</td></tr>';
    });
    out += '</tbody></table>';
    if (!list.length) {
      out += '<p class="muted">' +
        (all.length ? 'No registrations match this filter.' : 'No registrations yet.') + '</p>';
    }
    return out;
  }

  // ---- one registration ----
  function paymentCard(r) {
    var p = r.payment || {};
    var out = '<div class="card"><h3>Payment</h3><dl class="kv">' +
      '<dt>Method</dt><dd>' + esc(p.method) + '</dd>' +
      '<dt>Amount</dt><dd>' + esc(money(p.amount)) + '</dd>' +
      '<dt>Gift</dt><dd>' + esc(money(p.gift)) + '</dd>' +
      '<dt>Paid at</dt><dd>' + esc(when(p.at)) + '</dd>' +
      '<dt>Reference</dt><dd>' + esc(p.ref) + '</dd>' +
      '<dt>Refunded</dt><dd>' + (p.refunded ? 'yes' : 'no') + '</dd>' +
      '<dt>Note</dt><dd>' + esc(p.note) + '</dd></dl>';
    if (r.status === 'payment' || r.status === 'assistance') {
      out += '<h3>Record a payment</h3>' +
        '<label>Method<select id="pay-method"><option value="check">check</option>' +
        '<option value="cash">cash</option><option value="other">other</option></select></label>' +
        '<div class="row">' +
        '<label>Amount<input type="number" id="pay-amount" step="0.01" min="0" value="' + esc((Number(r.fees) / 100).toFixed(2)) + '"></label>' +
        '<label>Gift above the fee<input type="number" id="pay-gift" step="0.01" min="0" value="0.00"></label></div>' +
        '<label>Reference<input type="text" id="pay-ref"></label>' +
        '<label>Note<input type="text" id="pay-note"></label>' +
        '<p><button type="button" class="btn" data-act="pay">Record this payment</button></p>';
    }
    if (p.method && p.method !== 'none' && !p.refunded) {
      out += '<p><button type="button" class="btn danger small" data-act="refund">Mark this payment refunded</button></p>';
    }
    return out + '</div>';
  }
  // what one record says: who signed, how, and when
  function sigLine(x) {
    var who = String(x.by || '').replace(/^admin:/, '');
    if (x.role === 'paper') return 'Paper form, recorded ' + when(x.at) + (who ? ' by ' + who : '');
    if (x.role === 'guardian') return x.signer + ' signed online as parent or guardian, ' + when(x.at);
    return 'Signed online as ' + x.signer + ', ' + when(x.at);
  }
  // every waiver fact about the party in one card: each person's state
  // as the ship counts it, with who signed what beside it, then the
  // party-level mark from before v22, the raw records, and the actions
  function waiversCard(r) {
    var live = r.status !== 'draft' && r.status !== 'cancelled';
    var ws = r.waivers || [], sigs = r.sigs || [], pw = r.waiver || {};
    var mine = whoSigned(ws, sigs);
    var partyPaper = pw.method === 'paper';
    var marked = (r.history || []).filter(function (h) { return h.what === 'waiver signed on paper'; }).pop();
    var markLine = 'Whole party marked signed on paper, ' + when(pw.at) +
      (marked && marked.by ? ' by ' + String(marked.by).replace(/^admin:/, '') : '');
    var n = ws.filter(function (w) { return w.signed; }).length;
    var out = '<div class="card"><h3>Waivers</h3><p class="muted">' + esc(n) + ' of ' + esc(ws.length) + ' signed</p><table><tbody>';
    ws.forEach(function (w, k) {
      // the state is the ship's; the lines only say who and when
      var state = w.signed ? 'signed' : (w.child && w.guardians.length ? w.guardians.length + ' of 2 guardians' : 'not signed');
      var lines = mine[k].map(sigLine);
      if (w.signed && !lines.length) lines.push(partyPaper ? 'From the whole-party paper mark below' : (r.pending ? 'saving' : ''));
      out += '<tr><td>' + esc(w.first + ' ' + w.last) + (w.child ? ' <span class="tag">child</span>' : '') + '</td>' +
        '<td><span class="' + (w.signed ? 'good' : 'bad') + '">' + esc(state) + '</span>' +
        lines.filter(Boolean).map(function (l) { return '<div class="help">' + esc(l) + '</div>'; }).join('') + '</td><td>' +
        (!w.signed && live ? '<button type="button" class="btn small quiet" data-act="paper" data-i="' + w.i + '">Paper signed</button>' : '') +
        '</td></tr>';
    });
    out += '</tbody></table>';
    // the registrant's one tick for the whole party, from before v22
    if (partyPaper) {
      out += '<p class="help">' + esc(markLine) + '. The ship counts this as everyone\'s signature.</p>';
    } else if (pw.status === 'completed') {
      out += '<p class="help">At registration, ' + esc(when(pw.at)) + ', the registrant ticked the waiver box for the party. ' +
        'That is not anyone\'s signature.</p>';
    } else if (r.status === 'waiver') {
      out += '<p class="help">The registrant has not ticked the waiver box yet, so the registration waits at the waiver step.</p>';
    }
    if (sigs.length || pw.envelope) {
      out += '<details><summary>' + sigs.length + (sigs.length === 1 ? ' record' : ' records') + '</summary><table><thead><tr>' +
        '<th>For</th><th>Role</th><th>Signer</th><th>At</th><th>By</th><th>From</th></tr></thead><tbody>' +
        sigs.map(function (x) {
          return '<tr><td>' + esc(x.first + ' ' + x.last) + '</td><td>' + esc(x.role) + '</td><td>' + esc(x.signer) +
            '</td><td>' + esc(when(x.at)) + '</td><td>' + esc(String(x.by || '').replace(/^admin:/, '')) + '</td><td>' + esc(x.ip) + '</td></tr>';
        }).join('') + '</tbody></table>' +
        (pw.envelope ? '<p class="help">Registration box wording fingerprint: <span class="hash">' + esc(pw.envelope) + '</span></p>' : '') +
        '</details>';
    }
    var owed = r.status === 'complete' && ws.some(function (w) { return !w.signed; });
    out += '<div class="actions">' +
      (sigs.length ? '<button type="button" class="btn small" data-act="sign-pdf">View signed waivers (PDF)</button>' : '') +
      (owed ? '<button type="button" class="btn small quiet" data-act="sign-resend">Send the signing link again</button>' : '') +
      (live && !partyPaper ? '<button type="button" class="btn small quiet" data-act="waiver-paper">Whole party signed on paper</button>' : '') +
      '</div>';
    if (live && !partyPaper) {
      out += '<p class="help">' + (r.status === 'waiver' ? 'Whole party signed on paper moves the registration on to payment and counts as everyone\'s signature. '
        : 'Whole party signed on paper counts as everyone\'s signature. ') +
        'For one person\'s paper form, use Paper signed beside their name.</p>';
    }
    return out + '</div>';
  }
  // the signed PDF: for each person with a drawn signature, the two
  // pages with it stamped on page 2, then a page of evidence. Paper
  // records are on the evidence page only: the paper is the signature.
  // The numbers are page 2's lines in PDF points, the same ones the
  // signing page lays over its image.
  var SLOTS = {
    main: { x: 142, base: 278, h: 30, nx: 192, ny: 250, dx: 398, dy: 250 },
    other: { x: 280, base: 194, h: 20, nx: 329, ny: 180, dx: 119, dy: 167 }
  };
  var pdfLib = null;
  function loadPdfLib() {
    if (window.PDFLib) return Promise.resolve(window.PDFLib);
    if (pdfLib) return pdfLib;
    pdfLib = new Promise(function (res, rej) {
      var sc = document.createElement('script');
      sc.src = '/apps/register/pdf-lib.min.js';
      sc.onload = function () { res(window.PDFLib); };
      sc.onerror = function () { pdfLib = null; rej(new Error('could not load pdf-lib')); };
      document.head.appendChild(sc);
    });
    return pdfLib;
  }
  // the date the signer saw: the event's local day at the moment of signing
  function dateOf(at, off) {
    var t = Date.parse(at);
    return isNaN(t) ? '' : new Date(t + off * 3600000).toISOString().slice(0, 10);
  }
  function signedPdf(r) {
    return Promise.all([loadPdfLib(), fetch('/apps/register/waiver.pdf').then(function (x) { return x.arrayBuffer(); }), needSettings()]).then(function (got) {
      var L = got[0], src = got[1];
      var off = getPath(got[2] || {}, 'event.utc_offset_hours');
      off = off === undefined || off === null || off === '' ? -5 : Number(off) || 0;
      return Promise.all([L.PDFDocument.create(), L.PDFDocument.load(src)]).then(function (docs) {
        var out = docs[0], orig = docs[1];
        return out.embedFont(L.StandardFonts.Helvetica).then(function (font) {
          var ink = L.rgb(0.1, 0.16, 0.35);
          var sigs = r.sigs || [];
          function stamp(page, slot, s) {
            var S = SLOTS[slot];
            page.drawSvgPath(s.mark, { x: S.x, y: S.base + S.h * 0.8, scale: S.h / 150, borderColor: ink, borderWidth: 4 });
            page.drawText(pdfText(s.signer), { x: S.nx, y: S.ny + 2, size: 10, font: font, color: ink });
            page.drawText(pdfText(dateOf(s.at, off)), { x: S.dx, y: S.dy + 2, size: 10, font: font, color: ink });
          }
          var chain = Promise.resolve();
          pdfPairs(r.waivers, sigs).forEach(function (pair) {
            var w = pair.w, mine = pair.sigs;
            chain = chain.then(function () {
              return out.copyPages(orig, [0, 1]).then(function (pp) {
                out.addPage(pp[0]); out.addPage(pp[1]);
                stamp(pp[1], 'main', mine[0]);
                if (w.child) {
                  pp[1].drawText(pdfText(w.first + ' ' + w.last), { x: 238, y: 210, size: 10, font: font, color: ink });
                  if (mine[1]) stamp(pp[1], 'other', mine[1]);
                }
              });
            });
          });
          return chain.then(function () {
            var page = out.addPage([612, 792]), y = 750;
            // evidence is never cut short: a long line wraps at a space
            function ln(t, size) {
              var rest = pdfText(t), first = true;
              while (first || rest) {
                var cut = rest.length <= 105 ? rest.length : (rest.lastIndexOf(' ', 105) > 20 ? rest.lastIndexOf(' ', 105) : 105);
                if (y < 50) { page = out.addPage([612, 792]); y = 750; }
                page.drawText((first ? '' : '      ') + rest.slice(0, cut), { x: 50, y: y, size: size || 9, font: font });
                y -= (size || 9) + 5;
                rest = rest.slice(cut).replace(/^ /, '');
                first = false;
              }
            }
            ln('Signature records for registration ' + r.id, 13);
            ln('Document SHA-256: ' + (r.doc || ''));
            ln('Built ' + new Date().toISOString() + ' from the ship\'s records.');
            y -= 8;
            sigs.forEach(function (x, k) {
              ln((k + 1) + '. ' + x.first + ' ' + x.last + (x.child ? ' (minor)' : '') + ': ' + x.role + ', signed by ' + x.signer, 10);
              ln('   at ' + x.at + ', by ' + x.by + (x.ip ? ', from ' + x.ip : ''));
              if (x.ua) ln('   ' + x.ua);
              if (x.doc) ln('   document ' + x.doc);
              if (x.consent) ln('   consent: ' + x.consent);
              y -= 4;
            });
            return out.save();
          });
        });
      });
    });
  }
  // has an organizer set this party's fee themselves? The roster payload
  // carries the ones that have, so the figure can be shown as a decision
  // rather than a sum.
  function byHand(rid) {
    var o = (roster || {}).fee_overrides || {};
    return Object.prototype.hasOwnProperty.call(o, String(rid));
  }
  // Setting the fee by hand, offered where the decision gets made: a
  // part scholarship for somebody on the financial aid list, or a figure
  // agreed with somebody on the wait list. It is the fee for the whole
  // party, in dollars, and it stands until it is put back.
  function feeByHand(r) {
    if (r.status !== 'waitlist' && r.status !== 'assistance') return '';
    var set = byHand(r.id);
    return '<h3>The fee for this party</h3>' +
      '<label>Fee in dollars<input type="number" id="owed-amount" step="0.01" min="0" value="' +
      esc((Number(r.fees) / 100).toFixed(2)) + '"></label>' +
      '<p class="actions"><button type="button" class="btn small" data-act="owed-set">Set this fee</button>' +
      (set ? '<button type="button" class="btn quiet small" data-act="owed-clear">Put the computed fee back</button>' : '') +
      '</p><p class="help">' +
      (set ? 'This fee was set by hand. The computed one comes back if you put it back.'
           : 'The fee is worked out from the party and the track. Setting it here overrides that.') +
      ' It covers the whole party and does not move when the party does, so adding somebody later ' +
      'will not undo it. Zero is a real answer: it means they owe nothing.</p>';
  }
  // what Approve and Decline will do to this party, in figures
  function assistWords(r) {
    var set = byHand(r.id);
    var fee = Number(r.fees) || 0;
    var approve = !set
      ? '<b>Approve</b> will <b>waive</b> their whole fee of ' + esc(money(fee)) +
        '. They will owe nothing. To grant a reduced rate instead, set the fee under ' +
        '<b>The fee for this party</b> above, then press Approve.'
      : (fee === 0
        ? '<b>Approve</b> will <b>waive</b> their fee: you have set it to nothing, so they will owe nothing.'
        : '<b>Approve</b> will <b>lower</b> their fee to ' + esc(money(fee)) +
          ', which you set by hand. They go to the payment step and pay that.');
    return '<p class="help">' + approve + '<br>' +
      '<b>Decline</b> sends them to the payment step owing ' + esc(money(fee)) +
      (set ? ', the figure you set.' : '.') + '</p>';
  }
  // which caps a promotion would take past their limit, in figures.
  // Nothing refuses it; this only makes sure it is a decision.
  function promoteOver(r) {
    var c = (roster || {}).counts || {}, k = (roster || {}).caps || {};
    var ppl = r.people || [];
    var walk = ppl.filter(function (p) {
      var d = p.days || {};
      return r.track === 'bambino' ? !!d.sun : !!(d.fri || d.sat || d.sun);
    }).length;
    var sf = ppl.filter(function (p) { return p.social_fri; }).length;
    var ss = ppl.filter(function (p) { return p.social_sat; }).length;
    var out = [];
    function look(label, have, cap, add) {
      if (!cap || !add) return;
      if ((Number(have) || 0) + add > Number(cap)) {
        out.push('  ' + label + ': ' + ((Number(have) || 0) + add) + ' of ' + cap +
          ' (adding ' + add + ')');
      }
    }
    look(r.track === 'bambino' ? 'Bambino' : 'the full Camino', c[r.track === 'bambino' ? 'bambino' : 'full'],
         k[r.track === 'bambino' ? 'bambino' : 'full'], walk);
    look('the Friday social', c.social_fri, k.social_fri, sf);
    look('the Saturday social', c.social_sat, k.social_sat, ss);
    return out;
  }
  // the four templates that assert where somebody stands, against the
  // status that would make each one true. manage and reminder are true
  // in any state; the assistance pair is a judgement an organizer may
  // want to repeat.
  function templatesFor(r) {
    var s = r.status;
    return TEMPLATES.filter(function (t) {
      if (t === 'promoted') return ['waiver', 'payment', 'assistance', 'complete'].indexOf(s) >= 0;
      if (t === 'waitlist') return s === 'waitlist';
      if (t === 'confirmation') return s === 'complete';
      if (t === 'cancelled') return s === 'cancelled';
      if (t === 'sign') return s === 'complete';
      return true;
    });
  }
  function actionsCard(r) {
    var out = '<div class="card"><h3>Actions</h3><div class="actions">';
    if (r.status === 'waitlist') out += '<button type="button" class="btn small" data-act="promote">Offer them a spot</button>';
    if (r.status === 'assistance') {
      out += '<button type="button" class="btn small" data-act="assist-yes">Approve assistance</button>' +
        '<button type="button" class="btn quiet small" data-act="assist-no">Decline assistance</button>';
    }
    // Spell out what each button will do to THIS party, rather than
    // leaving the organizer to work it out. Four live records were
    // waived for $360 by somebody reasonably reading "approve" as
    // "grant the reduced rate we agreed".
    if (r.status === 'assistance') {
      out += '</div>' + assistWords(r) + '<div class="actions">';
    }
    // and the way back, when a fee was waived that should not have been
    if (r.status === 'complete' && (r.payment || {}).method === 'assistance') {
      out += '<button type="button" class="btn small" data-act="fee-due">The waived fee is due after all</button>';
    }
    if (r.status !== 'draft' && r.status !== 'cancelled') {
      out += '<button type="button" class="btn danger small" data-act="cancel">Cancel this registration</button>';
    }
    if (r.status === 'cancelled' && r.prior) out += '<button type="button" class="btn small" data-act="reinstate">Put it back</button>';
    out += '</div>';
    if (r.status !== 'draft' && r.status !== 'cancelled') {
      out += '<label>Cancellation note<input type="text" id="cancel-note"></label>';
    }
    return out + '</div>';
  }
  // the name organizers know a template by, here and on the Emails page.
  // `sign` is the waiver's, and they look for it by that word
  function tplName(n) { return n === 'sign' ? 'waiver signing' : String(n).replace(/_/g, ' '); }
  // its own card near the top: inside Actions, under Cancel, sneagan
  // could not find it (2 Dec). Only the templates that would be TRUE of
  // this registration. The ship refuses the others too; this is so
  // nobody has to know the rule. "A spot opened for you" went to a
  // wait-listed pilgrim three times because the list offered it.
  function emailCard(r) {
    var tpls = templatesFor(r);
    var out = '<div class="card"><h3>Send an email</h3><div class="actions">' +
      '<select id="tpl">' + tpls.map(function (t) { return '<option value="' + t + '">' + esc(tplName(t)) + '</option>'; }).join('') + '</select>' +
      '<button type="button" class="btn small" data-act="resend">Send</button></div>' +
      '<p class="help">It goes to ' + esc((r.contact || {}).email || 'the party\'s email') + ', worded as on the Emails page.</p>';
    var hidden = TEMPLATES.filter(function (t) { return tpls.indexOf(t) < 0; });
    if (hidden.length) {
      out += '<p class="help">Not offered here, because it would not be true of this ' +
        'registration as it stands: ' + esc(hidden.map(tplName).join(', ')) + '.</p>';
    }
    return out + '</div>';
  }
  // +en-person carries each person's check-ins, so the organizer sees
  // who was there, when, and who tapped, and can take one back
  function checkinCard(r) {
    var out = '<div class="card"><h3>Check-ins</h3>';
    var any = false;
    (r.people || []).forEach(function (p, i) {
      var got = p.checkins || {};
      var mine = DAYS.filter(function (d) { return got[d[0]]; });
      if (mine.length) any = true;
      out += '<p><strong>' + esc(p.first + ' ' + p.last) + '</strong>';
      if (!mine.length) { out += ' <span class="muted">not checked in</span></p>'; return; }
      out += '</p><ul class="hist">';
      mine.forEach(function (d) {
        var c = got[d[0]];
        out += '<li><span class="when">' + esc(when(c.at)) + '</span> ' + esc(d[1]) +
          ', by ' + esc(c.by) +
          ' <button type="button" class="btn quiet small" data-act="undo-checkin" data-day="' +
          esc(d[0]) + '" data-i="' + i + '">Undo</button></li>';
      });
      out += '</ul>';
    });
    if (!any) out += '<p class="muted">Nobody in this party has been checked in yet.</p>';
    return out + '</div>';
  }
  function historyCard(r) {
    var h = (r.history || []).slice().reverse();
    var out = '<div class="card"><h3>History</h3><ul class="hist">';
    h.forEach(function (s) {
      out += '<li><span class="when">' + esc(when(s.at)) + '</span> ' + esc(s.by) + ' &middot; ' + esc(s.what) + '</li>';
    });
    if (!h.length) out += '<li class="muted">Nothing has happened to this registration yet.</li>';
    return out + '</ul></div>';
  }
  function detailView() {
    var r = detail;
    var out = '<h1>' + esc((r.people || []).map(function (p) { return p.first + ' ' + p.last; }).join(', ') || r.id) + '</h1>';
    out += '<p><a href="#roster">Back to the roster</a> &middot; <span class="muted">' + esc(r.id) + '</span></p>';
    var live = r.status !== 'draft' && r.status !== 'cancelled';
    out += '<div class="two"><div>' + partyForm(model) +
      (live ? '<div class="actions"><button type="button" class="btn" data-act="save">Save changes</button></div>'
            : '<p class="help">A ' + esc(r.status) + ' registration cannot be edited here.</p>') + '</div><div>';
    out += '<div class="card' + (r.pending ? ' pending' : '') + '"><h3>Status</h3><p><span class="badge ' + esc(r.status) + '">' + esc(r.status) + '</span>' +
      (r.position ? ' <span class="muted">wait list #' + esc(r.position) + '</span>' : '') +
      (r.pending ? ' <span class="tag">saving</span>' : '') + '</p>' +
      '<dl class="kv"><dt>Track</dt><dd>' + esc(r.track) + '</dd>' +
      '<dt>Came from</dt><dd>' + esc(r.source) + '</dd>' +
      '<dt>Fees</dt><dd>' + esc(money(r.fees)) +
        (byHand(r.id) ? ' <span class="tag">set by hand</span>' : '') + '</dd>' +
      '<dt>Created</dt><dd>' + esc(when(r.created)) + '</dd>' +
      '<dt>Last changed</dt><dd>' + esc(when(r.updated)) + '</dd>' +
      '<dt>Exempt from the caps</dt><dd>' + (r.exempt ? 'yes' : 'no') + '</dd>' +
      (r.prior ? '<dt>Was</dt><dd>' + esc(r.prior) + '</dd>' : '') + '</dl>' + feeByHand(r) + '</div>';
    out += emailCard(r) + paymentCard(r) + waiversCard(r) + actionsCard(r) + checkinCard(r) + historyCard(r);
    return out + '</div></div>';
  }
  function addView() {
    var out = '<h1>Add a registration</h1><p class="muted">The registration window and the track caps do not apply here. This one draws on the late-add pool.</p>';
    out += '<div class="two"><div>' + partyForm(model) + '</div><div>';
    var onPaper = !!model.waiver_paper;
    out += '<div class="card"><h3>What you took from them</h3>' +
      box('waiver_paper', 'Waiver signed on paper', model.waiver_paper) +
      '<label>Paid by<select data-k="pay_method"' + (onPaper ? '' : ' disabled') + '><option value="">none</option>' +
      ['check', 'cash', 'other'].map(function (t) {
        return '<option value="' + t + '"' + (model.pay_method === t ? ' selected' : '') + '>' + t + '</option>';
      }).join('') + '</select></label>';
    if (onPaper && model.pay_method) {
      out += '<div class="row"><label>Amount<input type="number" step="0.01" min="0" data-k="pay_amount" value="' + esc(model.pay_amount) + '"></label>' +
        '<label>Gift<input type="number" step="0.01" min="0" data-k="pay_gift" value="' + esc(model.pay_gift) + '"></label></div>' +
        '<label>Reference<input type="text" data-k="pay_ref" value="' + esc(model.pay_ref) + '"></label>';
    }
    out += '<p class="help">Payment follows the waiver, so tick the paper waiver first. ' +
      'The ship refuses a payment without it rather than dropping it.</p>';
    out += '<p><button type="button" class="btn" data-act="submit-add">Add this registration</button></p></div>';
    return out + '</div></div>';
  }

  // ---- reports ----
  function planned(list) {
    var keys = ['fri', 'sat', 'sun', 'sun_ten', 'social_fri', 'social_sat',
      'mass_fri', 'mass_sat', 'mass_sun', 'holy_hour', 'bus', 'trolley',
      'first_bsc', 'children', 'knight_dame', 'volunteer'];
    var sum = { people: 0, walkers: 0 };
    keys.forEach(function (k) { sum[k] = 0; });
    list.forEach(function (r) {
      sum.people += Number(r.people) || 0;
      sum.walkers += Number(r.walkers) || 0;
      keys.forEach(function (k) { sum[k] += Number((r.plan || {})[k]) || 0; });
    });
    return sum;
  }
  function meter(n, cap) {
    var pct = cap ? Math.min(100, Math.round(100 * n / cap)) : 0;
    return '<div class="meter"><i class="' + (n > cap ? 'over' : '') + '" style="width:' + pct + '%"></i></div>';
  }
  function line(label, n, cap) {
    return '<p>' + esc(label) + ': <strong>' + esc(n) + '</strong> of ' + esc(cap) + '</p>' + meter(n, cap);
  }
  function tally(list, key) {
    var by = {};
    list.forEach(function (r) { var k = r[key] || ''; by[k] = (by[k] || 0) + 1; });
    return by;
  }
  function barlist(pairs, total) {
    var out = '<div class="barlist">';
    pairs.forEach(function (p) {
      var pct = total ? Math.round(100 * p[1] / total) : 0;
      out += '<div><span>' + esc(p[0] || '(none)') + '</span><span class="b" style="width:' + pct + '%"></span><span>' +
        esc(p[1]) + (total ? ' (' + pct + '%)' : '') + '</span></div>';
    });
    return out + '</div>';
  }
  function reportsView() {
    var all = roster.regs || [];
    var live = all.filter(function (r) {
      return r.status === 'complete' || r.status === 'assistance' || r.status === 'waiver' || r.status === 'payment';
    });
    var plan = planned(live);
    var caps = roster.caps || {};
    var sunCap = Number(getPath(settingsDoc || {}, 'caps.sunday')) || SHRINE;
    var out = '<h1>Reports</h1>';
    out += '<p class="actions"><a class="btn quiet small" href="' + ADMIN + '/export/people.csv">people.csv</a>' +
      '<a class="btn quiet small" href="' + ADMIN + '/export/regs.csv">regs.csv</a></p>';
    out += '<div class="grid3">';
    out += '<div class="card"><h3>Against the caps</h3>' +
      line('Full track', roster.counts.full, caps.full) +
      line('Bambino', roster.counts.bambino, caps.bambino) +
      line('Friday social', roster.counts.social_fri, caps.social_fri) +
      line('Saturday social', roster.counts.social_sat, caps.social_sat) +
      line('Late adds', roster.counts.late, caps.late_adds) +
      '<p>Wait list: <strong>' + esc(roster.counts.waitlist) + '</strong></p></div>';
    var byStatus = tally(all, 'status');
    var byTrack = tally(all, 'track');
    out += '<div class="card"><h3>By status</h3><table><tbody>';
    Object.keys(byStatus).sort().forEach(function (k) {
      out += '<tr><td>' + esc(k) + '</td><td class="num">' + esc(byStatus[k]) + '</td></tr>';
    });
    out += '</tbody></table><h3>By track</h3><table><tbody>';
    Object.keys(byTrack).sort().forEach(function (k) {
      out += '<tr><td>' + esc(k) + '</td><td class="num">' + esc(byTrack[k]) + '</td></tr>';
    });
    out += '</tbody></table></div>';
    var pay = {};
    all.forEach(function (r) {
      var k = r.paid || 'none';
      if (k === 'none') return;
      pay[k] = pay[k] || { amount: 0, gift: 0, n: 0 };
      pay[k].amount += Number(r.amount) || 0;
      pay[k].gift += Number(r.gift) || 0;
      pay[k].n += 1;
    });
    out += '<div class="card"><h3>Payments</h3><table><thead><tr><th>Method</th><th class="num">How many</th>' +
      '<th class="num">Amount</th><th class="num">Gift</th></tr></thead><tbody>';
    Object.keys(pay).sort().forEach(function (k) {
      out += '<tr><td>' + esc(k) + '</td><td class="num">' + esc(pay[k].n) + '</td><td class="num">' +
        esc(money(pay[k].amount)) + '</td><td class="num">' + esc(money(pay[k].gift)) + '</td></tr>';
    });
    if (!Object.keys(pay).length) out += '<tr><td class="muted" colspan="4">No payments recorded yet.</td></tr>';
    out += '</tbody></table></div>';
    // what is owed is the fee less what was taken, registration by
    // registration: one that grew after it was paid owes the difference
    // and would be invisible in a count of the wholly unpaid
    function shortfall(r) {
      // a granted assistance is not a debt: the fee was waived, so the
      // record shows the whole fee and nothing taken on purpose
      if (r.paid === 'assistance') return 0;
      return Math.max(0, (Number(r.fees) || 0) - (Number(r.amount) || 0));
    }
    var unpaid = live.filter(function (r) { return shortfall(r) > 0; });
    var owed = unpaid.reduce(function (n, r) { return n + shortfall(r); }, 0);
    var part = unpaid.filter(function (r) { return (Number(r.amount) || 0) > 0; });
    var unsigned = live.filter(function (r) { return r.waiver !== 'completed'; });
    var heads = unpaid.reduce(function (n, r) { return n + (Number(r.people) || 0); }, 0);
    out += '<div class="card"><h3>Still owing</h3><dl class="kv">' +
      '<dt>Unpaid</dt><dd>' + esc(unpaid.length) + ' registrations, ' + esc(heads) + ' people, ' +
      esc(money(owed)) + ' in fees' +
      (part.length ? ' (' + esc(part.length) + ' part paid: ' +
        esc(part.map(function (r) { return (r.names && r.names[0]) || r.id; }).join(', ')) + ')' : '') +
      '</dd>' +
      '<dt>Unsigned</dt><dd>' + esc(unsigned.length) + ' registrations without a completed waiver</dd>' +
      '</dl><p class="help">Live registrations only, so a draft or a cancelled one is left out.</p></div>';
    // every walker's own signature, over complete parties
    var done = all.filter(function (r) { return r.status === 'complete'; });
    var heads2 = done.reduce(function (n, r) { return n + (Number(r.people) || 0); }, 0);
    var missing = done.reduce(function (n, r) { return n + (Number(r.unsigned) || 0); }, 0);
    var parties = done.filter(function (r) { return Number(r.unsigned) > 0; }).length;
    out += '<div class="card"><h3>Waivers</h3><p><strong>' + esc(heads2 - missing) + '</strong> of ' + esc(heads2) +
      ' people signed, in complete registrations. ' + esc(parties) + (parties === 1 ? ' party has' : ' parties have') +
      ' someone still to sign: <a href="#roster" data-act="to-seg" data-seg="nowaiver">waivers missing</a>.</p>' +
      '<div class="actions"><button type="button" class="btn small" data-act="sign-mail"' + (signMailing ? ' disabled' : '') +
      '>Send signing links</button></div><p class="help" id="sign-said">' + esc(signSaid || SIGN_WHO) + '</p></div>';
    out += '</div>';

    // planned per day per activity, against the actual counts when they
    // exist. The checked-in figure counts the rows the volunteers' app
    // works from, which is every row but a draft, so it agrees with the
    // planned block that app shows.
    var counted = all.filter(function (r) { return r.status !== 'draft'; });
    var cd = countsDoc || {};
    var plans = {
      fri: { walk: plan.fri, mass: plan.mass_fri, holy_hour: plan.holy_hour, social: plan.social_fri, bus: plan.bus, trolley: 0 },
      sat: { walk: plan.sat, mass: plan.mass_sat, holy_hour: 0, social: plan.social_sat, bus: plan.bus, trolley: 0 },
      sun: { walk: plan.sun, mass: plan.mass_sun, holy_hour: 0, social: 0, bus: plan.bus, trolley: plan.trolley }
    };
    out += '<h2>Planned and actual, per day</h2><table><thead><tr><th>Day</th>' +
      ACTS.map(function (a) { return '<th class="num">' + esc(a[1]) + '</th>'; }).join('') +
      '<th class="num">Checked in</th></tr></thead><tbody>';
    DAYS.forEach(function (d) {
      out += '<tr><td>' + esc(d[1]) + '</td>';
      ACTS.forEach(function (a) {
        var want = plans[d[0]][a[0]] || 0;
        var got = getPath(cd, d[0] + '.' + a[0] + '.count');
        out += '<td class="num">' + esc(want) + (got === undefined || got === null || got === '' ? '' : ' / ' + esc(got)) + '</td>';
      });
      var seen = counted.reduce(function (n, r) { return n + (Number((r.checked || {})[d[0]]) || 0); }, 0);
      var self = counted.reduce(function (n, r) { return n + (Number((r.self || {})[d[0]]) || 0); }, 0);
      out += '<td class="num">' + esc(seen) + (seen ? ' <span class="muted">(' + esc(self) + ' themselves)</span>' : '') + '</td></tr>';
    });
    out += '</tbody></table><p class="help">Planned from the registrations, actual from the counts screen, ' +
      'checked in from the volunteers\' app. ' +
      'Mass and the Holy Hour are Friday choices and the bus is a party need, so those figures repeat rather than split by day.</p>';
    out += '<p>Sunday at the Shrine: <strong>' + esc(plan.sun) + '</strong> of ' + esc(sunCap) + ' across both tracks</p>' + meter(plan.sun, sunCap);
    out += '<p class="muted">' + esc(plan.people + ' people planned, ' + plan.walkers + ' walking, ' +
      plan.children + ' children, ' + plan.first_bsc + ' first time, ' + plan.sun_ten + ' walking the full Sunday') + '</p>';

    out += '<div class="grid3">';
    var states = {};
    live.forEach(function (r) { var k = String(r.state || '').toUpperCase(); states[k] = (states[k] || 0) + (Number(r.people) || 0); });
    var topStates = Object.keys(states).map(function (k) { return [k, states[k]]; })
      .sort(function (a, b) { return b[1] - a[1]; }).slice(0, 10);
    out += '<div class="card"><h3>By state, top 10</h3>' + barlist(topStates, plan.people) + '</div>';
    var orgs = {};
    live.forEach(function (r) { var k = String(r.org || ''); orgs[k] = (orgs[k] || 0) + (Number(r.people) || 0); });
    var topOrgs = Object.keys(orgs).map(function (k) { return [k, orgs[k]]; })
      .sort(function (a, b) { return b[1] - a[1]; }).slice(0, 12);
    out += '<div class="card"><h3>By organization</h3>' + barlist(topOrgs, plan.people) + '</div>';
    var perDay = {};
    all.forEach(function (r) { var k = day(r.created); if (k) perDay[k] = (perDay[k] || 0) + 1; });
    var days = Object.keys(perDay).sort();
    if (days.length) {
      // a day nobody registered is a real zero, so the run has no gaps
      var last = day(roster.now) > days[days.length - 1] ? day(roster.now) : days[days.length - 1];
      var walk = Date.parse(days[0] + 'T00:00:00Z');
      var stop = Date.parse(last + 'T00:00:00Z');
      days = [];
      while (walk <= stop && days.length < 400) {
        var k2 = new Date(walk).toISOString().slice(0, 10);
        if (perDay[k2] === undefined) perDay[k2] = 0;
        days.push(k2);
        walk += 86400000;
      }
    }
    var most = days.reduce(function (m, k) { return Math.max(m, perDay[k]); }, 0);
    out += '<div class="card"><h3>Registrations per day</h3>' +
      barlist(days.map(function (k) { return [k, perDay[k]]; }), most) + '</div>';
    return out + '</div>';
  }

  // ---- counts, copy, settings, backup ----
  // the day's activities: the two Sunday walk starts are counted beside
  // the rest, the same grid the volunteers' app shows
  function actsFor(d) {
    return d === 'sun' ? ACTS.concat(SUN_ACTS) : ACTS;
  }
  // ---- the day: who is here ----
  // the event's day today, from the browser's local date the way the
  // volunteers' app picks it; Friday outside the event
  function todayEvent() {
    var days = getPath(settingsDoc || {}, 'event.days') || [];
    if (typeof days === 'string') days = days.split('\n').map(function (x) { return x.trim(); }).filter(Boolean);
    var d = new Date(), p = function (n) { return (n < 10 ? '0' : '') + n; };
    var today = d.getFullYear() + '-' + p(d.getMonth() + 1) + '-' + p(d.getDate());
    var i = days.indexOf(today);
    return i >= 0 && i < DAYS.length ? DAYS[i][0] : '';
  }
  function todayKey() { return todayEvent() || 'fri'; }
  // a party is expected that day when someone in it walks it or has
  // its social, the same rule the ship's expected count uses
  function expectedToday(r) {
    return (r.people || []).some(function (p) { return p.walks || p.social; });
  }
  function dayRows() {
    var rows = (dayDoc && dayDoc.rows) || [];
    return rows.filter(function (r) {
      var people = r.people || [];
      var here = people.filter(function (p) { return p.checked; }).length;
      // "checked in" is everyone a volunteer let in today, whatever the
      // party's status or the days it signed up for
      if (dayFilters.seg === 'in') {
        if (!here) return false;
      } else {
        if (r.status !== 'complete') return false;
        // the day's own segments show parties expected today; a family
        // that walks only Sunday is under "everyone" on Friday
        if (dayFilters.seg !== 'all' && !expectedToday(r)) return false;
      }
      if (dayFilters.seg === 'missing' && here >= people.length) return false;
      if (dayFilters.seg === 'absent' && here) return false;
      if (dayFilters.seg === 'here' && here < people.length) return false;
      return matches({ email: r.email, id: r.rid, names: people.map(function (p) { return p.last + ', ' + p.first; }) }, dayFilters.q);
    });
  }
  function byWords(by) {
    if (by === 'pilgrim') return 'themselves';
    return String(by || '').replace(/^admin:/, '') || 'a volunteer';
  }
  function dayView() {
    var d = dayDoc || {};
    var day = d.day || 'fri';
    var label = (DAYS.filter(function (x) { return x[0] === day; })[0] || DAYS[0])[1];
    var expected = Number(d.expected) || 0, done = Number(d.done) || 0;
    var pct = expected ? Math.round(100 * done / expected) : 0;
    var complete = (d.rows || []).filter(function (r) { return r.status === 'complete'; });
    var absent = complete.filter(function (r) { return expectedToday(r) && !(r.people || []).some(function (p) { return p.checked; }); }).length;
    var today = todayEvent();
    var isToday = today === day;
    var out = '<h1>' + esc(label) + '</h1>';
    out += '<p class="actions">' + DAYS.map(function (x) {
      return '<a class="btn small' + (x[0] === day ? '' : ' quiet') + '" href="#day/' + x[0] + '">' + esc(x[1]) + '</a>';
    }).join('') + '</p>';
    out += '<div class="count"><strong>' + esc(done) + '</strong> of ' + esc(expected) + ' expected ' + esc(label) +
      ' checked in, <strong>' + esc(pct) + '%</strong>' + meter(done, expected) + '<span class="muted">' + esc(absent) +
      (absent === 1 ? ' party' : ' parties') + ' not here yet</span></div>';
    // the morning's links. They go out on their day: another day's tab
    // needs the organizer to say so
    var running = !!(mailing && mailing.running);
    var canSend = !running && (isToday || dayFilters.force);
    out += '<div class="card mailbox"><div class="actions">' +
      '<button type="button" class="btn small" data-act="checkin-mail"' + (canSend ? '' : ' disabled') + '>Email ' + esc(label) + '\'s check-in links</button>' +
      '<label class="check"><input type="checkbox" id="d-again"' + (dayFilters.again ? ' checked' : '') + '><span>Send again to everyone who already got one</span></label>' +
      (isToday ? '' : '<label class="check"><input type="checkbox" id="d-force"' + (dayFilters.force ? ' checked' : '') + '><span>It is not ' + esc(label) + ' yet. Send anyway</span></label>') +
      '</div><p class="help" id="mail-said">' + esc(mailSaid(label)) + '</p></div>';
    out += '<div class="bar">';
    out += '<div><label>Show</label><select id="d-seg">' + [['missing', 'someone missing'], ['absent', 'nobody here yet'], ['here', 'everyone here'], ['in', 'checked in'], ['all', 'everyone, any day']].map(function (s2) {
      return '<option value="' + s2[0] + '"' + (dayFilters.seg === s2[0] ? ' selected' : '') + '>' + esc(s2[1]) + '</option>';
    }).join('') + '</select></div>';
    out += '<div><label>Search</label><input type="text" id="d-q" placeholder="Name or email" value="' + esc(dayFilters.q) + '"></div>';
    out += '</div>';
    var list = dayRows();
    out += '<table><thead><tr><th>Party</th><th>Wristband</th><th>Check in</th></tr></thead><tbody>';
    list.forEach(function (r) {
      var people = r.people || [];
      var left = people.filter(function (p) { return !p.checked; });
      out += '<tr' + (r.pending ? ' class="pending"' : '') + '><td>';
      people.forEach(function (p) {
        out += '<div>' + (p.checked ? '<span class="tick">&#10003;</span> ' : '<span class="notick">&#9675;</span> ') +
          '<a href="#reg/' + esc(r.rid) + '">' + esc(p.first + ' ' + p.last) + '</a> ' +
          // the same two things the volunteers' cards say. The bus is one
          // answer for the weekend, so it shows on every day they come
          (p.signed ? '<span class="badge complete">waiver signed</span> ' : '<span class="badge cancelled">no waiver</span> ') +
          (p.bus ? '<span class="tag">bus</span>' : '') +
          (p.checked ? '<span class="muted"> ' + esc(byWords(p.by)) + ', ' + esc(clock(p.at)) + '</span>' : '') + '</div>';
      });
      out += '<div class="muted">' + esc(r.email) + '</div></td>';
      out += '<td>' + (r.wristband && r.wristband.ok ? '<span class="badge complete">wristband</span>' :
        '<span class="badge cancelled">' + esc((r.wristband || {}).why || 'no') + '</span>') + '</td>';
      out += '<td>';
      if (left.length > 1) {
        out += '<button type="button" class="btn small" data-act="day-checkin" data-rid="' + esc(r.rid) + '" data-all="1">Check in everyone</button> ';
      }
      left.forEach(function (p) {
        out += '<button type="button" class="btn quiet small" data-act="day-checkin" data-rid="' + esc(r.rid) + '" data-i="' + p.i + '">' +
          esc(people.length > 1 ? p.first : 'Check in') + '</button> ';
      });
      out += '</td></tr>';
    });
    out += '</tbody></table>';
    if (!list.length) {
      out += '<p class="muted">' + (!complete.length ? 'No complete registrations yet.' :
        dayFilters.q ? 'Nobody matches.' :
        dayFilters.seg === 'in' ? 'Nobody checked in ' + esc(label) + ' yet.' :
        dayFilters.seg === 'missing' || dayFilters.seg === 'absent' ? 'Everyone expected ' + esc(label) + ' is here.' :
        'Nobody yet.') + '</p>';
    }
    return out;
  }
  function clock(iso) {
    if (!iso) return '';
    var d = new Date(iso);
    if (isNaN(d.getTime())) return '';
    var h = d.getHours(), m = d.getMinutes();
    return ((h % 12) || 12) + ':' + (m < 10 ? '0' : '') + m + (h < 12 ? 'am' : 'pm');
  }
  function mailSaid(label) {
    var m = mailing;
    var stub = pub && pub.mode === 'stub' ? 'Rehearsal: no email leaves the ship. ' : '';
    if (!m) return stub + 'Sends the link to every complete party expected ' + (label || 'today') + ', not yet checked in, that has not had one.';
    if (m.running) return stub + 'Sent ' + m.sent + ', ' + m.remaining + ' to go';
    if (m.error) return stub + m.error;
    var failed = m.failed ? ' ' + m.failed + (m.failed === 1 ? ' link' : ' links') +
      ' could not be sent: the mail service refused. Press the button again to retry them.' : '';
    if (!m.sent && m.failed) return stub + 'No links went out.' + failed;
    if (!m.sent) return stub + 'Sent 0 links: everyone had one already, or is checked in.';
    return stub + 'Sent ' + m.sent + (m.sent === 1 ? ' link.' : ' links.') + failed;
  }
  // the day's check-in, painted at once: the tick shows and the read
  // after the write confirms it
  function dayCheckin(rid, idxs, el) {
    var row = ((dayDoc || {}).rows || []).filter(function (r) { return r.rid === rid; })[0];
    if (!row) return;
    var at = new Date().toISOString();
    var was = JSON.parse(JSON.stringify(row));
    var wasDone = dayDoc.done;
    var added = 0;
    row.people.forEach(function (p) {
      if (idxs.indexOf(p.i) >= 0 && !p.checked) { p.checked = true; p.at = at; p.by = 'admin:' + actor; added += 1; }
    });
    if (expectedToday(row)) dayDoc.done = (Number(dayDoc.done) || 0) + added;
    row.pending = true;
    var paint = function () { if (route().name === 'day') render(dayView()); };
    paint();
    var free = spin(el);
    var back = function () { Object.assign(row, was); dayDoc.done = wasDone; row.pending = false; };
    writeApi('/checkin', { day: dayDoc.day, checkins: idxs.map(function (i) {
      // the name goes with the index: the ship finds the person by it
      // if an edit moved people since this screen was painted
      var who = (row.people || []).filter(function (x) { return x.i === i; })[0] || {};
      return { rid: rid, i: i, first: who.first || '', last: who.last || '' };
    }) }).then(function (d) {
      free();
      // the ship answers 200 and names what it would not take
      if ((d.rejected || []).length) { back(); paint(); return say(d.rejected[0].why || 'The ship did not take that check-in.'); }
      row.pending = false;
      paint();
      setTimeout(function () { if (route().name === 'day') refresh(); }, 1200);
    }).catch(function (e) {
      free();
      back();
      paint();
      say(e.message);
    });
  }
  // press the route until nothing remains, saying how far it is
  var resendSince = {};
  // the signing links: the ship answers how many are due, an organizer
  // confirms, then it presses until none remain, as the check-in mail
  function sendSignMail() {
    function paint() {
      var n = document.getElementById('sign-said');
      if (n) n.textContent = signSaid;
      var b = document.querySelector('[data-act="sign-mail"]');
      if (b) b.disabled = signMailing;
    }
    return write('/sign-mail', { dry: true }).then(function (d) {
      var due = Number(d.due) || 0;
      if (!due) { signSaid = 'Nobody is due a signing link.'; return paint(); }
      if (!window.confirm('Email the signing link to ' + due + (due === 1 ? ' party?' : ' parties?'))) return;
      signMailing = true;
      var sent = 0;
      function once() {
        return write('/sign-mail', {}).then(function (r) {
          sent += Number(r.sent) || 0;
          signSaid = 'Sent ' + sent + ' of ' + due + (r.failed ? ', ' + r.failed + ' failed' : '') + '.';
          paint();
          if ((Number(r.sent) || 0) > 0 && Number(r.remaining) > 0) {
            return new Promise(function (ok) { setTimeout(ok, 1500); }).then(once);
          }
        });
      }
      paint();
      return once();
    }).then(function () { signMailing = false; paint(); }, function (e) {
      signMailing = false; signSaid = e.message; paint();
    });
  }
  function sendCheckinMail(day, again) {
    var mine = { running: true, sent: 0, failed: 0, remaining: 0 };
    mailing = mine;
    var paint = function () { if (route().name === 'day') render(dayView()); };
    paint();
    // a resend keeps `again` on every press and sends back the moment
    // the ship started it, so each press moves on to parties not yet
    // resent; turning `again` off after the first press stopped a
    // resend at the first hundred. The moment is kept per day across
    // presses of the button, so a resend cut off by an error and
    // pressed again picks up where it stopped instead of starting over.
    var since = again ? (resendSince[day] || null) : null;
    function once() {
      var body = { day: day, again: again };
      if (again && since !== null) body.since = since;
      return write('/checkin-mail', body).then(function (d) {
        var sentNow = Number(d.sent) || 0, failedNow = Number(d.failed) || 0;
        mine.sent += sentNow;
        mine.failed = failedNow;
        mine.remaining = Number(d.remaining) || 0;
        if (again && since === null) { since = d.since; resendSince[day] = since; }
        var said = document.getElementById('mail-said');
        if (said) said.textContent = mailSaid();
        // the writer takes a moment to land the last party's line, so
        // the next press waits for it rather than sending it twice
        // on while sends are going out: more remain, or some failed and
        // the service is still taking others. A press that sent nothing
        // stops, and the failures are shown.
        if (sentNow > 0 && (mine.remaining > 0 || failedNow > 0)) {
          return new Promise(function (r) { setTimeout(r, 1500); }).then(once);
        }
        if (again && !mine.remaining && !failedNow) delete resendSince[day];
        mine.running = false;
        dayFilters.again = false; dayFilters.force = false;
        paint();
      });
    }
    return once().catch(function (e) {
      mailing = { running: false, sent: mine.sent, remaining: 0, error: e.message };
      paint();
    });
  }
  function countsView() {
    var cd = countsDoc || {};
    var out = '<h1>Counts</h1><p class="muted">What actually happened, per day and per activity.</p>';
    DAYS.forEach(function (d) {
      out += '<h2>' + esc(d[1]) + '</h2><div class="grid3">';
      actsFor(d[0]).forEach(function (a) {
        var base = d[0] + '.' + a[0];
        out += '<div class="card"><h3>' + esc(a[1]) + '</h3>' +
          field(base + '.count', 'Count', getPath(cd, base + '.count'), 'number') +
          field(base + '.time', 'Time', getPath(cd, base + '.time')) +
          field(base + '.note', 'Note', getPath(cd, base + '.note')) + '</div>';
      });
      out += '</div>';
    });
    return out + '<div class="actions"><button type="button" class="btn" data-act="save-counts">Save the counts</button></div>';
  }
  // the email templates, and only those. An email is on no page an
  // organizer can open, so it cannot be edited in place; every other
  // string is edited on the public page with Edit text.
  // Every word in curly brackets the ship knows how to fill. This list
  // is +send-mail's own: if a variable is added there it belongs here.
  var MAIL_VARS = [
    ['first', 'The first name of whoever signed up.', 'Margaret'],
    ['link', 'Their own private link. Which page it opens depends on the email: the check-in email opens check-in, the ones that want money open the next step, the rest open their registration.', 'https://…/#manage/a1b2c3d4e5/…'],
    ['total', 'The registration fee for the whole party.', '$150.00'],
    ['track', 'Which walk they are on.', 'full Camino'],
    ['people', 'How many people are on the registration.', '3'],
    ['position', 'Their number on the wait list. 0 if they are not on it.', '4'],
    ['day', 'Which day of the walk. Only the check-in email has one; anywhere else it comes out empty.', 'Saturday'],
    ['email', 'The address the email is going to.', 'm.alvarez@example.com'],
    ['site', 'The address of the public sign-up page.', 'https://…/apps/register/'],
    ['event', 'What the event is called, from Settings.', 'Baby Steps Camino 2026'],
    ['sign_link', 'The link that opens only the waiver signing page for their party. It can be forwarded.', 'https://…/#sign/a1b2c3d4e5/…'],
    ['missing', 'Who in the party is still to sign the waiver, by name. Empty when everyone has signed.', 'Bo Silva, Cy Silva'],
  ];
  function mailLegend() {
    return '<div class="card"><h3>Words the ship fills in</h3>' +
      '<p class="help">Anything in double curly brackets is replaced when the email is sent. ' +
      'You may move one, put words around it, or use it twice. You may not lose one that is ' +
      'already in a template: the save is refused and tells you which.</p>' +
      '<table class="legend"><thead><tr><th>Write this</th><th>What it becomes</th><th>For example</th></tr></thead><tbody>' +
      MAIL_VARS.map(function (v) {
        return '<tr><td><code>{{' + v[0] + '}}</code></td><td>' + esc(v[1]) +
          '</td><td class="eg">' + esc(v[2]) + '</td></tr>';
      }).join('') + '</tbody></table></div>';
  }
  var SHOWS = [['visible', 'showing'], ['hidden', 'hidden'], ['spam', 'spam'], ['all', 'everything']];
  function shownIntents() {
    return ((intentsDoc || {}).intents || []).filter(function (i) { return intentMatches(i, spFilters); });
  }
  function intentCard(i) {
    var flag = i.flag || 'none';
    var tags = (i.tags || []).map(function (t) {
      return '<span class="tag">' + esc(t) + ' <button type="button" class="x" data-act="intent-untag" data-id="' +
        esc(i.id) + '" data-tag="' + esc(t) + '" title="Take this tag off" aria-label="Remove tag ' + esc(t) + '">×</button></span>';
    }).join(' ');
    var note = Object.prototype.hasOwnProperty.call(noteDrafts, i.id) ? noteDrafts[i.id] : (i.notes || '');
    var out = '<div class="card intent' + (flag !== 'none' ? ' flagged' : '') + '" data-intent="' + esc(i.id) + '">';
    out += '<p class="muted">' + esc(when(i.created)) + ' · <a href="mailto:' + esc(i.email) + '">' + esc(i.email) + '</a>' +
      (flag !== 'none' ? ' · <b>' + esc(flag) + '</b>' : '') + '</p>';
    out += '<div class="said">' + esc(i.text) + '</div>';
    out += '<div class="tags">' + (tags || '<span class="muted">No tags</span>') +
      ' <input type="text" class="tagin" list="intent-tags" data-tag-add="' + esc(i.id) + '" placeholder="Add a tag, then Enter" maxlength="40"></div>';
    out += '<label>Note for the organizers<textarea data-note="' + esc(i.id) + '" rows="2">' + esc(note) + '</textarea></label>';
    out += '<p class="actions">' +
      '<button type="button" class="btn quiet small" data-act="intent-note" data-id="' + esc(i.id) + '">Save the note</button>';
    if (flag !== 'hidden') out += '<button type="button" class="btn quiet small" data-act="intent-flag" data-flag="hidden" data-id="' + esc(i.id) + '">Hide</button>';
    if (flag !== 'spam') out += '<button type="button" class="btn quiet small" data-act="intent-flag" data-flag="spam" data-id="' + esc(i.id) + '">Spam</button>';
    if (flag !== 'none') out += '<button type="button" class="btn quiet small" data-act="intent-flag" data-flag="none" data-id="' + esc(i.id) + '">Show again</button>';
    return out + '</p></div>';
  }
  function spiritAdminView() {
    var all = (intentsDoc || {}).intents || [];
    var counts = tagCounts(all);
    var list = shownIntents();
    var out = '<h1>Pilgrims in spirit</h1>';
    if ((intentsDoc || {}).signup !== 'spirit') {
      out += '<p class="say">The public page is taking registrations, not intentions. ' +
        'Switch it in <a href="#settings">Settings</a>, under Sign-up.</p>';
    }
    out += '<div class="bar">';
    out += '<div><label>Show</label><select id="f-sshow">' + SHOWS.map(function (s) {
      return '<option value="' + s[0] + '"' + (spFilters.show === s[0] ? ' selected' : '') + '>' + esc(s[1]) + '</option>';
    }).join('') + '</select></div>';
    out += '<div><label>Tag</label><select id="f-stag"><option value="">any</option>' +
      '<option value="-"' + (spFilters.tag === '-' ? ' selected' : '') + '>no tags yet</option>' +
      counts.map(function (c) {
        return '<option value="' + esc(c.tag) + '"' + (spFilters.tag.toLowerCase() === c.tag.toLowerCase() ? ' selected' : '') + '>' +
          esc(c.tag) + ' (' + c.n + ')</option>';
      }).join('') + '</select></div>';
    out += '<div><label>Search</label><input type="text" id="f-sq" placeholder="Words, email, tag or note" value="' + esc(spFilters.q) + '"></div>';
    var mails = emailsOf(list.map(function (i) { return { email: i.email }; }));
    out += '<div><label>&nbsp;</label><button type="button" class="btn quiet small" data-act="intent-copy-emails"' +
      (mails.length ? '' : ' disabled') + '>Copy ' + esc(mails.length) + (mails.length === 1 ? ' email' : ' emails') + '</button></div>';
    out += '<div><label>&nbsp;</label><a class="btn quiet small" href="' + ADMIN + '/export/intents.csv">intentions.csv</a></div>';
    out += '</div>';
    out += '<datalist id="intent-tags">' + counts.map(function (c) { return '<option value="' + esc(c.tag) + '">'; }).join('') + '</datalist>';
    out += '<p class="muted">' + esc(list.length + ' of ' + all.length + (all.length === 1 ? ' intention' : ' intentions')) + '</p>';
    if (list.length) {
      out += '<p class="actions"><input type="text" id="f-sbulk" list="intent-tags" maxlength="40" placeholder="A tag for all ' +
        list.length + ' shown"> <button type="button" class="btn quiet small" data-act="intent-bulk-tag">Tag all shown</button></p>';
    }
    if (!all.length) return out + '<p class="muted">No intentions yet.</p>';
    if (!list.length) return out + '<p class="muted">Nothing matches.</p>';
    return out + list.map(intentCard).join('');
  }
  function emailsView() {
    var by = mailGroups(copyDoc);
    var names = Object.keys(by).sort();
    var out = '<h1>Emails</h1><p class="muted">The templates the ship sends. ' +
      'Every other string a pilgrim reads is edited on the public page itself: ' +
      'open it as the owner and press Edit text.</p>' + mailLegend();
    if (!names.length) return out + '<p class="muted">No email templates yet.</p>';
    names.forEach(function (n) {
      var subj = by[n].subject, body = by[n].body;
      out += '<div class="card mail"><h3>' + esc(tplName(n)) + '</h3><div class="two">';
      out += '<div>' + (subj ? '<label>Subject<input type="text" data-copy="' + esc(subj) + '" value="' +
        esc(copyDoc[subj]) + '"></label>' : '<p class="help">This email has no subject stored.</p>') + '</div>';
      out += '<div>';
      if (body) {
        out += '<label>Body<textarea data-copy="' + esc(body) + '">' + esc(copyDoc[body]) + '</textarea></label>' +
          '<p class="help">Placeholders: ' + esc(varsOf(copyWas ? copyWas[body] : copyDoc[body]).join(' ') || 'none') +
          '. The ship fills them by name, so keep every one.</p>';
      } else {
        out += '<p class="help">This email has no body stored.</p>';
      }
      var line = by[n].sign_line;
      if (line) {
        out += '<label>Added to the end for a party with someone still to sign<textarea data-copy="' + esc(line) + '" rows="2">' +
          esc(copyDoc[line]) + '</textarea></label>';
      }
      out += '</div></div><div class="actions"><button type="button" class="btn small" data-act="save-mail" data-mail="' +
        esc(n) + '">Save this email</button>';
      // the signing links go from here as well as from Reports
      if (n === 'sign') {
        out += '<button type="button" class="btn small" data-act="sign-mail"' + (signMailing ? ' disabled' : '') +
          '>Send signing links</button></div><p class="help" id="sign-said">' + esc(signSaid || SIGN_WHO) + '</p></div>';
      } else {
        out += '</div></div>';
      }
    });
    return out;
  }
  function settingsView() {
    var s = settingsDoc || {};
    // the Shrine capacity is reported, not enforced, so the document
    // often arrives without it. Seed it, or the first Save stores 0.
    if (getPath(s, 'caps.sunday') === undefined || getPath(s, 'caps.sunday') === null) {
      setPath(s, 'caps.sunday', SHRINE);
    }
    // at_capacity was one boolean for the whole event before it was per
    // track. A document still holding the boolean means both tracks, so
    // seed that shape or the boxes would read as unticked on a closed
    // event and the next Save would reopen it.
    if (typeof s.at_capacity === 'boolean') {
      s.at_capacity = { full: s.at_capacity, bambino: s.at_capacity };
    }
    var out = '<h1>Settings</h1>';
    var mode = s.signup_mode === 'spirit' ? 'spirit' : 'register';
    out += '<div class="card"><h3>Sign-up</h3>' +
      '<label>The public page takes<select data-k="signup_mode">' +
      [['register', 'registrations'], ['spirit', 'pilgrims in spirit']].map(function (o) {
        return '<option value="' + o[0] + '"' + (mode === o[0] ? ' selected' : '') + '>' + o[1] + '</option>';
      }).join('') + '</select></label>' +
      '<p class="help">With <b>pilgrims in spirit</b>, the landing offers no registration and no wait list. ' +
      'It asks for an intention and an email instead, and they arrive under <a href="#spirit">In spirit</a>. ' +
      'Every registration already made keeps its links: people can still sign, pay, change their weekend and check in.</p></div>';
    out += '<div class="card"><h3>Event</h3>' +
      field('event.name', 'Name', getPath(s, 'event.name')) +
      field('event.utc_offset_hours', 'Hours from UTC', getPath(s, 'event.utc_offset_hours'), 'number', ' step="1" min="-12" max="14"') +
      '<p class="help">-5 in December for Florida. The ship uses it to know which event day it is.</p>' +
      '<label>Days, one per line<textarea data-k="event.days">' + esc((getPath(s, 'event.days') || []).join('\n')) + '</textarea></label>' +
      field('public_url', 'Public URL', s.public_url) + '</div>';
    // the boxes are in dollars and write to fees_dollars; the document
    // keeps the ship's cents until a Save converts what was typed
    var dollars = function (k) {
      var typed = getPath(s, 'fees_dollars.' + k);
      if (!blank(typed)) return typed;
      return ((Number(getPath(s, 'fees.' + k)) || 0) / 100).toFixed(2);
    };
    out += '<div class="card"><h3>Fees, in dollars</h3><div class="row">' +
      field('fees_dollars.full', 'Full track', dollars('full'), 'number', ' step="0.01"') +
      field('fees_dollars.bambino', 'Bambino', dollars('bambino'), 'number', ' step="0.01"') +
      '</div></div>';
    out += '<div class="card"><h3>Caps</h3><div class="row3">' +
      field('caps.full', 'Full track', getPath(s, 'caps.full'), 'number') +
      field('caps.bambino', 'Bambino', getPath(s, 'caps.bambino'), 'number') +
      field('caps.late_adds', 'Late adds', getPath(s, 'caps.late_adds'), 'number') + '</div><div class="row3">' +
      field('caps.social_fri', 'Friday social', getPath(s, 'caps.social_fri'), 'number') +
      field('caps.social_sat', 'Saturday social', getPath(s, 'caps.social_sat'), 'number') +
      field('caps.sunday', 'Sunday at the Shrine', getPath(s, 'caps.sunday'), 'number') +
      '</div><p class="help">The Shrine capacity is reported, not enforced.</p></div>';
    out += '<div class="card"><h3>Window</h3><div class="row3">' +
      field('window.open', 'Opens', toLocal(getPath(s, 'window.open')), 'datetime-local') +
      field('window.close', 'Closes', toLocal(getPath(s, 'window.close')), 'datetime-local') +
      field('window.change_cutoff', 'Changes close', toLocal(getPath(s, 'window.change_cutoff')), 'datetime-local') + '</div>' +
      field('hold_hours', 'Hold hours', s.hold_hours, 'number') +
      box('at_capacity.full', 'The full Camino is at capacity', getPath(s, 'at_capacity.full')) +
      box('at_capacity.bambino', 'The Bambino Camino is at capacity', getPath(s, 'at_capacity.bambino')) +
      '<p class="help">Ticked, every new party on that track joins the wait list however the ' +
      'counts read. Use it when places have been freed by holds that lapsed and you want them ' +
      'to go to the people already waiting rather than to whoever is on the page. Tick only the ' +
      'track with people queued for it: closing one nobody is waiting for turns registrations ' +
      'away to protect nothing. It does not move anybody already part way through, and you can ' +
      'still offer a spot from the wait list.</p></div>';
    out += '<div class="card"><h3>Organizations the form suggests</h3>' +
      '<label>One per line<textarea data-k="orgs">' + esc((s.orgs || []).join('\n')) + '</textarea></label></div>';
    out += '<div class="card"><h3>Providers</h3>' +
      '<label>Mode<select data-k="providers.mode">' + ['stub', 'live'].map(function (t) {
        return '<option value="' + t + '"' + (getPath(s, 'providers.mode') === t ? ' selected' : '') + '>' + t + '</option>';
      }).join('') + '</select></label>' +
      field('mail.from', 'Mail from', getPath(s, 'mail.from')) +
      field('mail.resend_key', 'Resend key', getPath(s, 'mail.resend_key'), 'password') +
      field('stripe.secret_key', 'Stripe secret key', getPath(s, 'stripe.secret_key'), 'password') +
      '<p class="help">A key shown as four stars is stored. Leave it alone to keep it. ' +
      'In <b>stub</b> mode the ship takes registrations but no money and sends no mail; ' +
      'in <b>live</b> mode it charges cards through Stripe and mails through Resend.</p>' +
      '<p class="actions"><button type="button" class="btn quiet small" data-act="stripe-check">Check the Stripe key</button> ' +
      '<span id="stripe-check"></span></p></div>';
    return out + '<div class="actions"><button type="button" class="btn" data-act="save-settings">Save the settings</button></div>';
  }
  var logRows = [];
  var LOG_SHOWN = 80;
  // the writer's own words for what happened, in the organizers'
  var LOG_WHAT = {
    submit: 'signed up', advance: 'moved on', cancel: 'cancelled',
    reinstate: 'put back', promote: 'offered a spot', assist: 'assistance decided',
    'fee-due': 'waived fee asked for', 'set-owed': 'fee set by hand',
    pay: 'payment recorded', refund: 'marked refunded', exempt: 'cap exemption',
    edit: 'changed', add: 'added by an organizer', note: 'note',
    'set-notes': 'note changed', 'set-waiver': 'waiver recorded',
    'set-settings': 'settings saved', 'set-copy': 'wording saved',
    'set-copy-key': 'wording saved', 'set-counts': 'counts saved',
    checkin: 'checked in', 'mail-sent': 'email marked sent',
    restore: 'backup restored', 'resend-link': 'link asked for',
    'intent-add': 'pilgrim in spirit', 'intent-set': 'intention changed',
  };
  var LOG_DAY = { fri: 'Friday', sat: 'Saturday', sun: 'Sunday' };
  function logWhat(op) {
    var k = String(op || '');
    if (LOG_WHAT[k]) return LOG_WHAT[k];
    if (k.indexOf('email.checkin.') === 0) {
      return (LOG_DAY[k.slice(14)] || k.slice(14)) + ' check-in email';
    }
    if (k.indexOf('email.') === 0) return k.slice(6).replace(/_/g, ' ') + ' email';
    return k.replace(/[._-]/g, ' ');
  }
  function logWho(by) {
    var k = String(by || '');
    if (k.indexOf('admin:') === 0) return k.slice(6);
    if (k === 'stub') return 'rehearsal';
    if (k === 'mail') return 'the mail service';
    if (k === 'pilgrim') return 'the pilgrim';
    return k;
  }
  function backupView() {
    var out = '<h1>Backup</h1>';
    out += '<div class="card"><h3>Download</h3><p class="actions">' +
      '<a class="btn quiet small" href="' + ADMIN + '/export/bundle.json">JSON bundle</a>' +
      '<a class="btn quiet small" href="' + ADMIN + '/export/bundle.jam">jam</a>' +
      '<a class="btn quiet small" href="' + ADMIN + '/export/people.csv">people.csv</a>' +
      '<a class="btn quiet small" href="' + ADMIN + '/export/regs.csv">regs.csv</a>' +
      '<a class="btn quiet small" href="' + ADMIN + '/export/intents.csv">intentions.csv</a></p>' +
      '<p class="help">The jam is the emergency copy. Secrets are masked in both bundles and a restore keeps the stored ones.</p></div>';
    out += '<div class="card"><h3>Import</h3>' +
      '<label>A .json bundle or a .jam<input type="file" id="file" accept=".json,.jam"></label>' +
      '<p class="actions"><button type="button" class="btn small" data-act="inspect"' + (fileBody ? '' : ' disabled') + '>Read the file</button>' +
      '<button type="button" class="btn danger small" data-act="apply"' + (dry ? '' : ' disabled') + '>Restore</button></p>' +
      box2('wipe', 'Delete every registration the file does not name');
    if (dry) {
      out += '<dl class="kv">' +
        '<dt>Registrations</dt><dd>' + esc(dry.regs) + '</dd>' +
        '<dt>Complete</dt><dd>' + esc(dry.complete) + '</dd>' +
        '<dt>On the wait list</dt><dd>' + esc(dry.waitlist) + '</dd>' +
        '<dt>Cancelled</dt><dd>' + esc(dry.cancelled) + '</dd>' +
        '<dt>Earliest</dt><dd>' + esc(when(dry.earliest)) + '</dd>' +
        '<dt>Latest</dt><dd>' + esc(when(dry.latest)) + '</dd>' +
        '<dt>Event days</dt><dd>' + esc((dry.event_days || []).join(', ')) + '</dd>' +
        '<dt>Would overwrite</dt><dd>' + esc(dry.overwrite) + '</dd>' +
        '<dt>Intentions</dt><dd>' + (dry.intents === null || dry.intents === undefined
          ? 'none in this file: the ones here are left alone' : esc(dry.intents)) + '</dd>' +
        '<dt>Signatures</dt><dd>' + (dry.sigs === null || dry.sigs === undefined
          ? 'none in this file: the ones here are left alone' : esc(dry.sigs) + (Number(dry.sigs) === 1 ? ' party' : ' parties')) + '</dd></dl>' +
        '<p class="help">A restore stamps every registration it writes as updated now, ' +
        'so the 48 hour hold starts again for each one.</p>';
    } else if (fileBody) {
      out += '<p class="muted">' + esc(fileName) + ' is ready. Read it before you restore from it.</p>';
    }
    out += '</div>';
    return out + logCard();
  }
  // What the program has been doing, newest first. Its reason for
  // existing is the emails: a send the provider refused is recorded
  // here and nowhere else, so without this card it is invisible.
  function logCard() {
    var out = '<div class="card"><h3>Recent activity</h3>';
    if (logRows === null) return out + '<p class="help">Could not read the log.</p></div>';
    if (!logRows || !logRows.length) return out + '<p class="help">Nothing yet.</p></div>';
    var rows = logRows.slice(-LOG_SHOWN).reverse();
    var bad = rows.filter(function (r) { return r.ok === false; }).length;
    if (bad) {
      out += '<p class="help"><b>' + bad + (bad === 1 ? ' line' : ' lines') +
        '</b> below did not go through. An email refused by the sending ' +
        'service is a setting to fix, not a pilgrim to chase.</p>';
    }
    out += '<table class="log"><thead><tr><th>When</th><th>What</th><th>Who</th>' +
      '<th>Registration</th><th>Outcome</th></tr></thead><tbody>';
    rows.forEach(function (r) {
      var why = String(r.why || '');
      out += '<tr' + (r.ok === false ? ' class="bad"' : '') + '>' +
        '<td class="nowrap">' + esc(when(r.at)) + '</td>' +
        '<td>' + esc(logWhat(r.op)) + '</td>' +
        '<td>' + esc(logWho(r.by)) + '</td>' +
        '<td>' + (r.rid ? '<a href="#reg/' + esc(r.rid) + '">' + esc(r.rid) + '</a>' : '') + '</td>' +
        '<td>' + (r.ok === false ? '<b>refused</b> ' : '') + esc(why) + '</td></tr>';
    });
    out += '</tbody></table>';
    if (logRows.length > LOG_SHOWN) {
      out += '<p class="help">The newest ' + LOG_SHOWN + ' of ' + logRows.length +
        '. The program keeps the last 2,000.</p>';
    }
    return out + '</div>';
  }
  function box2(id, label) {
    return '<label class="check"><input type="checkbox" id="' + id + '"><span>' + esc(label) + '</span></label>';
  }

  // ---- routing ----
  function route() {
    var h = location.hash.replace(/^#\/?/, '') || 'roster';
    var parts = h.split('/');
    // the copy page became the emails page; an old link still lands
    return { name: parts[0] === 'copy' ? 'emails' : parts[0], id: parts[1] || '' };
  }
  // which view is on screen, as one string: a repaint of the same view
  // keeps its scroll, a move to another one does not
  function routeKey() {
    var r = route();
    return r.name + '/' + r.id;
  }
  function markNav() {
    var r = route();
    Array.prototype.forEach.call(document.querySelectorAll('#nav a'), function (a) {
      a.className = a.getAttribute('href') === '#' + r.name ? 'on' : '';
    });
  }
  function needSettings() {
    if (settingsDoc) return Promise.resolve(settingsDoc);
    return read('/settings').then(function (d) {
      settingsDoc = d;
      settingsWas = JSON.parse(JSON.stringify(d));
      return d;
    });
  }
  // the whole roster is one big read, so a view that already has it in
  // memory works from that. The beacon and the minute timer drop it.
  function haveRoster() { return roster ? Promise.resolve(roster) : needRoster(); }
  function needStatus() {
    if (pub) return Promise.resolve(pub);
    return api(API + '/status').then(function (d) { pub = d; return d; });
  }
  function needCounts() {
    if (countsDoc) return Promise.resolve(countsDoc);
    return read('/counts').then(function (d) { countsDoc = d; return d; });
  }
  function needRoster() {
    return read('/regs').then(function (d) {
      roster = d;
      rosterAge = '';
      // the ship's own rows are kept, never the patched ones: a pending
      // row cached here would come back as fact on the next visit
      try { localStorage.setItem(RKEY, JSON.stringify({ at: Date.now(), doc: d })); } catch (e) { }
      keepPainted();
      return d;
    });
  }
  // the roster this browser saw last time, so the table is on screen
  // before the ship answers. Its age is in the line above it.
  function paintKept() {
    if (roster) return true;
    var kept = null;
    try { kept = JSON.parse(localStorage.getItem(RKEY) || 'null'); } catch (e) { kept = null; }
    if (!kept || !kept.doc || !kept.doc.regs) return false;
    roster = kept.doc;
    rosterAge = ageText(kept.at, Date.now());
    return true;
  }
  // a fetched roster does not know about the action this page painted a
  // moment ago, so that row is patched back on top of it
  function keepPainted() {
    if (!waitingOn || !detail || detail.id !== waitingOn.id || !detail.pending) return;
    var row = rowOf(waitingOn.id);
    if (row) putRow(patchRow(row, detail));
  }
  function rowOf(id) {
    return ((roster || {}).regs || []).filter(function (r) { return String(r.id) === String(id); })[0] || null;
  }
  function putRow(row) {
    if (!roster || !roster.regs || !row) return;
    roster.regs = roster.regs.map(function (r) { return String(r.id) === String(row.id) ? row : r; });
  }
  // a re-render replaces the inputs. The filter bar's are rebuilt with
  // their values from `filters`, so the one that had focus gets it back
  // with its caret where it was, and the roster can repaint under a
  // resting cursor.
  function render(html) {
    // The minute timer repaints whether or not the ship said anything
    // new, and view.innerHTML is the only thing that writes this page's
    // DOM, so identical HTML means the DOM is already right: writing it
    // again would only throw away the scroll position and the caret.
    if (html === painted) return;
    var was = painted === null ? null : paintedAt;
    painted = html;
    paintedAt = routeKey();
    var had = document.activeElement, id = had ? had.id : '';
    var pos = had && /^[fd]-/.test(id) && had.setSelectionRange ? had.selectionStart : null;
    // where they had scrolled to, kept across a repaint of the same
    // view. A different view starts at the top, as it always has.
    var top = was === paintedAt ? (window.scrollY || window.pageYOffset || 0) : null;
    view.innerHTML = html;
    markNav();
    if (top) { try { window.scrollTo(0, top); } catch (e) { } }
    // and a move to another view starts at that view's top. The browser
    // used to do this by accident, because the old page collapsed to
    // nothing for an instant; now that a repaint can be skipped
    // entirely, it has to be asked for.
    else if (was !== null) { try { window.scrollTo(0, 0); } catch (e) { } }
    if (/^[fd]-/.test(id)) {
      var again = document.getElementById(id);
      if (again) {
        again.focus();
        if (pos !== null && again.setSelectionRange) {
          var at = Math.min(pos, again.value.length);
          try { again.setSelectionRange(at, at); } catch (e) { }
        }
      }
    }
  }
  function refresh() {
    var r = route();
    var mine = ++routeGen;
    // a read that answers after the organizer has moved on paints
    // nothing: its view is not the one on screen any more
    function paint(html) { if (mine === routeGen) render(html); }
    var p;
    if (r.name === 'reg' && r.id) {
      if (!detail || detail.id !== r.id) paint(loading());
      p = Promise.all([haveRoster(), read('/reg/' + encodeURIComponent(r.id))]).then(function (d) {
        var got = d[1];
        // an action this page painted outranks a copy the ship answered
        // before its writer had applied it, but only until the deadline:
        // a patch the writer refused would otherwise repaint for ever
        var mineToo = waitingOn && waitingOn.id === got.id;
        var verd = mineToo ? verdict(waitingOn, got, Date.now()) : 'settled';
        if (verd === 'waiting') {
          keepPainted();
          return paint(detailView());
        }
        if (mineToo) waitingOn = null;
        if (verd === 'stale') {
          // the writer refused it, so the ship's copy wins, row and all
          var row = rowOf(got.id);
          if (row) putRow(patchRow(row, got));
        }
        detail = got;
        model = fromReg(detail);
        before = JSON.parse(JSON.stringify(model));
        paint(detailView());
        if (verd === 'stale') refused();
      });
    } else if (r.name === 'add') {
      p = haveRoster().then(function () {
        if (!model || !model.isAdd) {
          model = blankParty('full');
          model.isAdd = true;
          model.waiver_paper = false;
          model.pay_method = ''; model.pay_amount = ''; model.pay_gift = '0.00'; model.pay_ref = '';
        }
        paint(addView());
      });
    } else if (r.name === 'reports') {
      // the reports are arithmetic over the roster this page already
      // holds, so opening the tab reads nothing it does not need
      if (!roster) paint(loading());
      p = Promise.all([haveRoster(), needSettings(), needCounts()]).then(function () {
        paint(reportsView());
      });
    } else if (r.name === 'day') {
      // the volunteers' roster route, with the day's two counts on it
      var want = r.id === 'sat' || r.id === 'sun' ? r.id : r.id === 'fri' ? 'fri' : '';
      if (!want) {
        p = needSettings().then(function () { location.hash = '#day/' + todayKey(); });
      } else {
        if (!dayDoc || dayDoc.day !== want) {
          paint(loading());
          if (mailing && !mailing.running) mailing = null;
          dayFilters.force = false;
        }
        p = Promise.all([needSettings(), needStatus(), api(API + '/checkin/roster?day=' + want)]).then(function (got) {
          dayDoc = got[2];
          paint(dayView());
        });
      }
    } else if (r.name === 'spirit') {
      if (!intentsDoc) paint(loading());
      p = read('/intents').then(function (d) { intentsDoc = settleIntents(d, intentPending, Date.now()); paint(spiritAdminView()); });
    } else if (r.name === 'counts') {
      if (!countsDoc) paint(loading());
      p = read('/counts').then(function (d) { countsDoc = d; countsEdits = {}; paint(countsView()); });
    } else if (r.name === 'emails') {
      if (!copyDoc) paint(loading());
      p = read('/copy').then(function (d) {
        copyDoc = d;
        copyWas = JSON.parse(JSON.stringify(d));
        paint(emailsView());
      });
    } else if (r.name === 'settings') {
      if (!settingsDoc) paint(loading());
      p = read('/settings').then(function (d) {
        settingsDoc = d;
        settingsWas = JSON.parse(JSON.stringify(d));
        paint(settingsView());
      });
    } else if (r.name === 'backup') {
      paint(backupView());
      // the log is the only thing on this page the ship has to be asked
      // for, and a page that cannot read it is still a usable Backup page
      p = read('/log').then(function (d) { logRows = d || []; paint(backupView()); },
        function () { logRows = null; paint(backupView()); });
    } else {
      // the rows this browser saw last time go up first, then the ship's
      if (paintKept()) { model = null; paint(rosterView()); } else paint(loading());
      p = needRoster().then(function () { model = null; paint(rosterView()); });
    }
    return p.then(function () {
      if (mine !== routeGen) return;
      // a refusal notice holds the line for its few seconds
      if (Date.now() >= noticeUntil) say('');
    }).catch(function (e) {
      if (mine !== routeGen) return;
      if (e.status === 403 || e.status === 401) {
        paint('<p class="bad">This ship refused the request. Log in as the owner and reload.</p>');
      } else {
        paint('<p class="bad">' + esc(e.message) + '</p>');
      }
    });
  }
  function later() { setTimeout(refresh, 400); }
  // ---- the pilgrims in spirit, written ----
  function intentOf(id) {
    return ((intentsDoc || {}).intents || []).filter(function (i) { return i.id === id; })[0] || null;
  }
  // the ship answers the intention as it will be, so the card takes it
  // at once; the read after the beacon confirms it
  function putIntent(got) {
    if (!intentsDoc || !got || !got.id) return;
    intentPending[got.id] = { want: got, until: Date.now() + 10000 };
    intentsDoc.intents = intentsDoc.intents.map(function (i) { return i.id === got.id ? got : i; });
  }
  function intentWrite(id, body, el) {
    var free = spin(el);
    return write('/intent/' + encodeURIComponent(id), body).then(function (got) {
      free();
      putIntent(got);
      if (body.notes !== undefined) {
        delete noteDrafts[id];
        dirty = Object.keys(noteDrafts).length > 0;
      }
      render(spiritAdminView());
      say(body.flag === 'spam' ? 'Marked as spam.' : body.flag === 'hidden' ? 'Hidden.' :
        body.flag === 'none' ? 'Showing again.' : 'Saved.', true);
    }).catch(function (e) { free(); say(e.message); });
  }
  function intentBulk(list, tag, el) {
    var free = spin(el), done = 0;
    var chain = Promise.resolve();
    list.forEach(function (i) {
      chain = chain.then(function () {
        return write('/intent/' + encodeURIComponent(i.id), { tags: withTag(i.tags, tag) }).then(function (got) {
          putIntent(got); done++;
        });
      });
    });
    return chain.then(function () {
      free(); render(spiritAdminView()); say('Tagged ' + done + '.', true);
    }).catch(function (e) {
      free(); render(spiritAdminView()); say('Tagged ' + done + ' of ' + list.length + ', then: ' + e.message);
    });
  }
  // ---- an action, painted before the ship has taken it ----
  // the registration and its roster row take the change at once, the
  // page renders, and the read that follows says whether it stuck
  function runAll(bodies, el) {
    if (!detail) return;
    var id = detail.id;
    var wasReg = JSON.parse(JSON.stringify(detail));
    var row = rowOf(id);
    var wasRow = row ? JSON.parse(JSON.stringify(row)) : null;
    var at = new Date().toISOString().replace(/\.\d+Z$/, 'Z');
    var by = 'admin:' + actor;
    var painted = detail;
    bodies.forEach(function (b) {
      var next = patchReg(painted, b, by, at);
      if (next) painted = next;
    });
    var free = spin(el);
    // an op the page cannot paint leaves nothing local behind, so there
    // is nothing to reconcile afterwards
    var local = painted !== detail;
    if (local) {
      detail = painted;
      model = fromReg(detail);
      before = JSON.parse(JSON.stringify(model));
      if (row) putRow(patchRow(row, detail));
      waitingOn = { id: id, body: bodies[bodies.length - 1], at: Date.now() };
      render(route().name === 'reg' ? detailView() : rosterView());
    }
    var chain = Promise.resolve();
    bodies.forEach(function (b) {
      chain = chain.then(function () { return write('/reg/' + encodeURIComponent(id), b); });
    });
    return chain.then(function () {
      free();
      say(bodies.some(function (b) { return b.op === 'resend'; }) ? 'Sent.' : 'Saved.', true);
      if (local) setTimeout(reconcile, 1200);
      else later();
    }).catch(function (e) {
      free();
      waitingOn = null;
      detail = wasReg;
      model = fromReg(detail);
      before = JSON.parse(JSON.stringify(model));
      if (wasRow) putRow(wasRow);
      render(route().name === 'reg' ? detailView() : rosterView());
      say(e.message);
    });
  }
  function run(body, el) { return runAll([body], el); }
  // read that one registration again and drop the pending mark once the
  // ship's copy shows the change. One timer, so the beacon and the
  // minute timer asking at once make one chain of reads, not two.
  var reTimer = null;
  function reconcile() {
    if (!waitingOn) return Promise.resolve();
    // typing since the save is not overwritten by the read that
    // confirms it; the read waits for the next Save or the next bump
    if (dirty) {
      clearTimeout(reTimer);
      reTimer = setTimeout(reconcile, 1200);
      return Promise.resolve();
    }
    var mine = waitingOn;
    return read('/reg/' + encodeURIComponent(mine.id)).then(function (d) {
      if (waitingOn !== mine) return;
      // past the deadline an unsettled patch is one the writer refused:
      // the local copy goes and the ship's takes its place
      var verd = verdict(mine, d, Date.now());
      if (verd === 'waiting') {
        clearTimeout(reTimer);
        reTimer = setTimeout(reconcile, 1200);
        return;
      }
      clearTimeout(reTimer);
      waitingOn = null;
      if (detail && detail.id === d.id) {
        detail = d;
        model = fromReg(detail);
        before = JSON.parse(JSON.stringify(model));
      }
      var row = rowOf(mine.id);
      if (row) putRow(patchRow(row, d));
      var name = route().name;
      if (name === 'reg') render(detailView());
      else if (name === 'roster') render(rosterView());
      if (verd === 'stale') refused();
    }).catch(function () { });
  }

  // ---- input ----
  view.addEventListener('input', onChange);
  view.addEventListener('change', onChange);
  function onChange(ev) {
    var el = ev.target;
    // Anything typed into the view puts the DOM ahead of the HTML that
    // was painted, so the two are no longer the same thing and the
    // skip in render() must not fire: a repaint meant to discard what
    // was typed would otherwise do nothing at all.
    painted = null;
    var k = el.getAttribute('data-k');
    if (el.id === 'f-seg') { filters.seg = el.value; return render(rosterView()); }
    if (el.id === 'f-track') { filters.track = el.value; return render(rosterView()); }
    if (el.id === 'f-q') { filters.q = el.value; if (view.querySelector('tbody')) render(rosterView()); return; }
    if (el.id === 'f-sshow') { spFilters.show = el.value; return render(spiritAdminView()); }
    if (el.id === 'f-stag') { spFilters.tag = el.value; return render(spiritAdminView()); }
    if (el.id === 'f-sq') { spFilters.q = el.value; return render(spiritAdminView()); }
    if (el.id === 'f-sbulk') return;
    var noteId = el.getAttribute('data-note');
    if (noteId) { noteDrafts[noteId] = el.value; dirty = true; return; }
    if (el.getAttribute('data-tag-add')) return;
    if (el.id === 'd-seg') { dayFilters.seg = el.value; return render(dayView()); }
    if (el.id === 'd-q') { dayFilters.q = el.value; return render(dayView()); }
    if (el.id === 'd-again') { dayFilters.again = el.checked; return; }
    if (el.id === 'd-force') { dayFilters.force = el.checked; return render(dayView()); }
    if (el.id === 'file') return pickFile(el);
    var copyKey = el.getAttribute('data-copy');
    if (copyKey && copyDoc) { copyDoc[copyKey] = el.value; dirty = true; return; }
    if (!k) return;
    var isBox = el.type === 'checkbox';
    if (ev.type === 'change' && !isBox && el.tagName !== 'SELECT') return;
    if (ev.type === 'input' && isBox) return;
    var val = isBox ? el.checked : el.value;
    var r = route();
    dirty = true;
    if (r.name === 'counts') {
      // a count is a number, and an emptied box is no count, not zero
      if (/\.count$/.test(k)) val = String(val).trim() === '' ? null : Number(val);
      setPath(countsDoc, k, val);
      countsEdits[k] = val;
      return;
    }
    if (r.name === 'settings') { setPath(settingsDoc, k, val); return; }
    if (!model) return;
    setPath(model, k, val);
    // a structural change re-renders; a keystroke does not
    if (k === 'together' || k === 'track' || k === 'pay_method' || k === 'waiver_paper') {
      render(r.name === 'add' ? addView() : detailView());
    }
  }
  function pickFile(el) {
    var f = el.files && el.files[0];
    dry = null; fileBody = null; fileName = '';
    if (!f) return render(backupView());
    fileName = f.name;
    if (/\.jam$/i.test(f.name)) {
      var fr = new FileReader();
      fr.onload = function () {
        var bytes = new Uint8Array(fr.result), s = '';
        for (var i = 0; i < bytes.length; i++) s += String.fromCharCode(bytes[i]);
        fileBody = { jam: btoa(s) };
        render(backupView());
      };
      fr.readAsArrayBuffer(f);
    } else {
      f.text().then(function (txt) {
        try { fileBody = { bundle: JSON.parse(txt) }; }
        catch (e) { say('That file is not JSON.'); return; }
        render(backupView());
      });
    }
  }
  view.addEventListener('keydown', function (ev) {
    var el = ev.target;
    var id = el.getAttribute && el.getAttribute('data-tag-add');
    if (!id || ev.key !== 'Enter') return;
    ev.preventDefault();
    var v = String(el.value || '').trim(), i = intentOf(id);
    if (!v || !i) return;
    act(function () { intentWrite(id, { tags: withTag(i.tags, v) }, el); });
  });
  view.addEventListener('click', function (ev) {
    var th = ev.target.closest('th[data-sort]');
    if (th) {
      var col = th.getAttribute('data-sort');
      if (sortBy.col === col) sortBy.up = !sortBy.up; else { sortBy.col = col; sortBy.up = true; }
      return render(rosterView());
    }
    var el = ev.target.closest('[data-act]');
    if (!el) return;
    var a = el.getAttribute('data-act');
    var rid = detail ? detail.id : '';
    function pick(id) { var n = document.getElementById(id); return n ? n.value : ''; }
    function post(body) { return run(body, el); }
    if (a === 'add-person') { dirty = true; model.people.push(blankPerson()); return render(route().name === 'add' ? addView() : detailView()); }
    if (a === 'remove-person') { dirty = true; model.people.splice(+el.getAttribute('data-i'), 1); return render(route().name === 'add' ? addView() : detailView()); }
    if (a === 'day-checkin') {
      var drid = el.getAttribute('data-rid');
      var drow = ((dayDoc || {}).rows || []).filter(function (r) { return r.rid === drid; })[0];
      if (!drow) return;
      var idxs = el.getAttribute('data-all')
        ? drow.people.filter(function (p) { return !p.checked; }).map(function (p) { return p.i; })
        : [Number(el.getAttribute('data-i'))];
      return act(function () { dayCheckin(drid, idxs, el); });
    }
    if (a === 'checkin-mail') {
      return act(function () { sendCheckinMail((dayDoc || {}).day || 'fri', !!dayFilters.again); });
    }
    if (a === 'intent-flag') {
      var fid = el.getAttribute('data-id');
      return act(function () { intentWrite(fid, { flag: el.getAttribute('data-flag') }, el); });
    }
    if (a === 'intent-untag') {
      var uid = el.getAttribute('data-id'), ui = intentOf(uid);
      if (!ui) return;
      return act(function () { intentWrite(uid, { tags: withoutTag(ui.tags, el.getAttribute('data-tag')) }, el); });
    }
    if (a === 'intent-note') {
      var nid = el.getAttribute('data-id');
      if (!Object.prototype.hasOwnProperty.call(noteDrafts, nid)) return say('Nothing to save.', true);
      return act(function () { intentWrite(nid, { notes: noteDrafts[nid] }, el); });
    }
    if (a === 'intent-bulk-tag') {
      var bulk = String(pick('f-sbulk') || '').trim();
      if (!bulk) return say('Type the tag first.');
      var them = shownIntents().filter(function (i) { return withTag(i.tags, bulk).length !== (i.tags || []).length; });
      if (!them.length) return say('Every one shown already has that tag.', true);
      if (!window.confirm('Add the tag "' + bulk + '" to ' + them.length + (them.length === 1 ? ' intention?' : ' intentions?'))) return;
      return act(function () { intentBulk(them, bulk, el); });
    }
    if (a === 'intent-copy-emails') {
      var iaddrs = emailsOf(shownIntents().map(function (i) { return { email: i.email }; })).join(', ');
      if (!iaddrs) return;
      var freeI = spin(el);
      copyText(iaddrs).then(function () { freeI(); say('Copied. Paste into the To line of an email.', true); },
        function () { freeI(); say('This browser would not copy. The addresses are in the console.'); try { console.log(iaddrs); } catch (e) { } });
      return;
    }
    if (a === 'copy-emails') {
      var addrs = emailsOf(rows()).join(', ');
      if (!addrs) return;
      var freeCopy = spin(el);
      copyText(addrs).then(function () {
        freeCopy();
        say('Copied. Paste into the To line of an email.', true);
      }, function () {
        freeCopy();
        say('This browser would not copy. The addresses are in the console.');
        try { console.log(addrs); } catch (e) { }
      });
      return;
    }
    if (a === 'save') {
      return act(function () {
        // only what changed goes up. The party as an edit only when the
        // party moved: a note alone must not write an "edited" line,
        // restart a lapsed hold, or be refused for a full track.
        var bodies = [];
        if (JSON.stringify(partyInput(model)) !== JSON.stringify(partyInput(before))) bodies.push({ op: 'edit', input: partyInput(model) });
        if (!!model.exempt !== !!before.exempt) bodies.push({ op: 'exempt', on: !!model.exempt });
        if (String(model.notes) !== String(before.notes)) bodies.push({ op: 'note', notes: model.notes });
        if (!bodies.length) { dirty = false; return say('Nothing to save.', true); }
        dirty = false;
        runAll(bodies, el);
      });
    }
    if (a === 'pay') {
      return act(function () {
        post({
          op: 'pay', method: pick('pay-method'), amount: cents(pick('pay-amount')),
          gift: cents(pick('pay-gift')), ref: pick('pay-ref'), note: pick('pay-note')
        });
      });
    }
    if (a === 'refund') {
      if (!window.confirm('Mark this payment as refunded? The registration stays as it is and the roster flags it as refunded.')) return;
      return act(function () { post({ op: 'refund', note: 'refunded by ' + actor }); });
    }
    if (a === 'undo-checkin') {
      var undoDay = el.getAttribute('data-day');
      var undoI = Number(el.getAttribute('data-i'));
      return act(function () {
        var freeUndo = spin(el);
        writeApi('/checkin', { day: undoDay, checkins: [{ rid: rid, i: undoI, undo: true,
          first: ((detail && detail.people || [])[undoI] || {}).first || '',
          last: ((detail && detail.people || [])[undoI] || {}).last || '' }] })
          .then(function (d) {
            freeUndo();
            // the ship answers 200 and names what it would not take
            var no = (d && d.rejected) || [];
            if (no.length) return say('Not undone: ' + (no[0].why || 'the ship refused it') + '. Reload the registration and try again.');
            say('Check-in undone.', true);
            later();
          })
          .catch(function (e) { freeUndo(); say(e.message); });
      });
    }
    if (a === 'waiver-paper') return act(function () { post({ op: 'waiver-paper' }); });
    if (a === 'to-seg') { filters.seg = el.getAttribute('data-seg'); return; }
    if (a === 'paper') {
      var pi = Number(el.getAttribute('data-i')), pw = ((detail || {}).waivers || [])[pi];
      if (!pw || !window.confirm('Record a signed paper waiver for ' + pw.first + ' ' + pw.last + '? Keep the paper form.')) return;
      return act(function () { post({ op: 'paper', i: pi }); });
    }
    if (a === 'sign-pdf') {
      var free = spin(el);
      var tab = window.open('', '_blank');
      return signedPdf(detail).then(function (bytes) {
        free();
        var url = URL.createObjectURL(new Blob([bytes], { type: 'application/pdf' }));
        if (tab) tab.location = url; else location.href = url;
        setTimeout(function () { URL.revokeObjectURL(url); }, 600000);
      }, function (e) { free(); if (tab) tab.close(); say(e.message); });
    }
    if (a === 'sign-mail') {
      var sg = mailGroups(copyDoc || {}).sign || {};
      var unsaved = [sg.subject, sg.body].some(function (k) { return k && copyWas && String(copyDoc[k]) !== String(copyWas[k]); });
      if (unsaved) return say('Save the sign email first, so the links go out with your words.');
      return act(function () { sendSignMail(); });
    }
    if (a === 'sign-resend') {
      return act(function () { post({ op: 'resend', template: 'sign' }); });
    }
    if (a === 'promote') {
      // the ship does not check a cap on a promotion, by design: an
      // organizer may overfill deliberately. But it should never be an
      // accident, so the figures are put in front of them first. The
      // Saturday social reached 202 of 200 this way.
      var over = promoteOver(detail);
      if (over.length && !window.confirm('Offering this party a spot takes you over:\n\n' +
          over.join('\n') + '\n\nGo ahead anyway?')) return;
      return act(function () { post({ op: 'promote' }); });
    }
    if (a === 'owed-set') {
      var amt = cents(pick('owed-amount'));
      if (!window.confirm('Set the fee for this whole party to ' + money(amt) + '? It stands until you put the computed fee back.')) return;
      return act(function () { post({ op: 'owed', amount: amt }); });
    }
    if (a === 'owed-clear') return act(function () { post({ op: 'owed', clear: true }); });
    if (a === 'fee-due') {
      if (!window.confirm('Ask this party for their fee after all? The fee was waived; this puts them back at the payment step owing ' + money(detail.fees) + '. Send them the link afterwards.')) return;
      return act(function () { post({ op: 'fee-due' }); });
    }
    if (a === 'assist-yes') {
      var lower = byHand(detail.id) && Number(detail.fees) > 0;
      if (!window.confirm(lower
        ? 'Approve assistance and LOWER their fee to ' + money(detail.fees) + '? They go to the payment step and pay that.'
        : 'Approve assistance and WAIVE their whole fee of ' + money(detail.fees) + '? They will owe nothing.')) return;
      return act(function () { post({ op: 'assist', approve: true, lower: lower }); });
    }
    if (a === 'assist-no') return act(function () { post({ op: 'assist', approve: false }); });
    if (a === 'cancel') {
      if (!window.confirm('Cancel this registration for everyone in the party? Their spots are released. You can put it back afterwards.')) return;
      return act(function () { post({ op: 'cancel', note: pick('cancel-note') }); });
    }
    if (a === 'reinstate') {
      if (!window.confirm('Put this registration back to ' + detail.prior + '? It takes its spots again.')) return;
      return act(function () { post({ op: 'reinstate' }); });
    }
    if (a === 'resend') return act(function () { post({ op: 'resend', template: pick('tpl') }); });
    if (a === 'submit-add') {
      return act(function () {
        dirty = false;
        var body = { input: partyInput(model), exempt: !!model.exempt, waiver_paper: !!model.waiver_paper };
        if (model.pay_method && model.waiver_paper) {
          body.paid = {
            method: model.pay_method, amount: cents(model.pay_amount),
            gift: cents(model.pay_gift), ref: model.pay_ref, note: 'taken by ' + actor
          };
        }
        var freeAdd = spin(el);
        write('/add', body).then(function (d) {
          freeAdd();
          model = null;
          say(addedText(d.status), true);
          location.hash = '#reg/' + d.rid;
        }).catch(function (e) { freeAdd(); say(e.message); });
      });
    }
    if (a === 'save-counts') {
      return act(function () {
        var keys = Object.keys(countsEdits);
        if (!keys.length) { dirty = false; return say('Nothing to save.', true); }
        var body = {};
        keys.forEach(function (k) { setPath(body, k, countsEdits[k]); });
        var sending = countsEdits;
        countsEdits = {};
        dirty = false;
        var freeCounts = spin(el);
        write('/counts', body, 'PUT').then(function () {
          freeCounts();
          say('Counts saved.', true);
          // what the ship now holds, others' figures included. A reread
          // that fails is not a failed save: it is caught on its own.
          read('/counts').then(function (d) {
            if (route().name === 'counts' && !Object.keys(countsEdits).length) { countsDoc = d; render(countsView()); }
          }).catch(function () { });
        }, function (e) {
          freeCounts();
          // not saved: the edits wait for the next press
          Object.keys(sending).forEach(function (k) { if (!(k in countsEdits)) countsEdits[k] = sending[k]; });
          dirty = true;
          say(e.message);
        });
      });
    }
    if (a === 'save-mail') {
      var name = el.getAttribute('data-mail');
      var group = mailGroups(copyDoc)[name] || {};
      var keys = Object.keys(group).map(function (k) { return group[k]; });
      return act(function () {
        var changed = keys.filter(function (k) { return String(copyDoc[k]) !== String((copyWas || {})[k]); });
        if (!changed.length) return say('Nothing changed in this email.', true);
        dirty = false;
        var gone = [];
        changed.forEach(function (k) {
          missingVars((copyWas || {})[k], copyDoc[k]).forEach(function (v) { if (gone.indexOf(v) < 0) gone.push(v); });
        });
        if (gone.length) {
          changed.forEach(function (k) { copyDoc[k] = (copyWas || {})[k]; });
          render(emailsView());
          return say('Put these back before saving: ' + gone.join(' '));
        }
        var freeMail = spin(el);
        say('Saved.', true);
        // each key is written on its own and settles on its own. One
        // refusal rolls back that key alone; the keys the ship took keep
        // their new string and the line names the ones it would not.
        var bad = [];
        Promise.all(changed.map(function (k) {
          return write('/copy/set', { key: k, value: String(copyDoc[k]) }).then(function () {
            copyWas[k] = copyDoc[k];
          }, function (e) {
            bad.push(k + ': ' + e.message);
            copyDoc[k] = (copyWas || {})[k];
          });
        })).then(function () {
          freeMail();
          if (!bad.length) return;
          render(emailsView());
          say(bad.join('; '));
        });
      });
    }
    if (a === 'stripe-check') {
      return act(function () {
        var out = document.getElementById('stripe-check');
        if (out) out.textContent = 'asking Stripe...';
        var freeChk = spin(el);
        read('/stripe-check').then(function (d) {
          freeChk();
          if (!out) return;
          if (!d.set) { out.textContent = 'No key is stored.'; return; }
          if (!d.ok) { out.textContent = 'Stripe would not answer (status ' + d.status + '). Check the key.'; return; }
          out.textContent = d.livemode
            ? 'This is a LIVE key: real cards will be charged.'
            : 'This is a test key: no real money moves.';
        }).catch(function (e) { freeChk(); if (out) out.textContent = e.message; });
      });
    }
    if (a === 'save-settings') {
      return act(function () {
        dirty = false;
        var doc = settingsBody(settingsDoc, settingsWas);
        var freeSet = spin(el);
        say('Settings saved.', true);
        write('/settings', doc, 'PUT').then(function () {
          freeSet();
          settingsDoc = null;
          later();
        }).catch(function (e) { freeSet(); say(e.message); });
      });
    }
    if (a === 'inspect') {
      if (!fileBody) return;
      return act(function () {
        var freeDry = spin(el);
        write('/import?dry=1', fileBody).then(function (d) { freeDry(); dry = d; say(''); render(backupView()); })
          .catch(function (e) { freeDry(); dry = null; say(e.message); render(backupView()); });
      });
    }
    if (a === 'apply') {
      if (!dry || !fileBody || !dry.confirm) return;
      var wipe = document.getElementById('wipe');
      var on = wipe && wipe.checked;
      return act(function () {
        // the button is disabled before the dialog opens, so the second
        // half of a double click never starts a second restore
        var freeApply = spin(el);
        if (!window.confirm('Restore ' + dry.regs + ' registrations, overwriting ' + dry.overwrite +
          (on ? ', and delete every registration the file does not name' : '') + '. ' +
          'Every restored registration is stamped as changed now, so its 48 hour hold starts again. ' +
          'Go ahead?')) return freeApply();
        write('/import?wipe=' + (on ? '1' : '0') + '&confirm=' + encodeURIComponent(dry.confirm), fileBody).then(function (d) {
          freeApply();
          dry = null; fileBody = null;
          say('Restored ' + d.applied + ' registrations.', true);
          later();
        }).catch(function (e) { freeApply(); say(e.message); });
      });
    }
  });

  // ---- the beacon, read raw the way orrery's page does ----
  function sseEvent(block) {
    var name = '', data = '';
    String(block).split('\n').forEach(function (ln) {
      if (ln.indexOf('event: ') === 0) name = ln.slice(7).trim();
      else if (ln.indexOf('data: ') === 0) data = ln.slice(6).trim();
    });
    return { name: name, data: data };
  }
  // a re-render replaces the inputs, so a bump waits while one has focus
  function editing() {
    var el = document.activeElement;
    if (dirty) return true;
    if (!el) return false;
    if (!promptEl.hidden) return true;
    // the filter bar is not an edit: render() keeps its focus and caret
    if (/^[fd]-/.test(el.id || '')) return false;
    return (el.tagName === 'INPUT' || el.tagName === 'TEXTAREA' || el.tagName === 'SELECT') &&
      (view.contains(el) || promptEl.contains(el));
  }
  // The beacon bumps on every change anywhere on the ship, which during
  // sign-ups is constantly. It used to empty the caches here, and an
  // empty cache makes the view paint "Loading" over the page: on a busy
  // day that is the screen going blank every few seconds under somebody
  // trying to read it. catchUp reads INTO the caches instead, and
  // render() leaves the DOM alone when the answer has not changed.
  // a beacon change reads again, but at most once every fifteen seconds:
  // during check-in every tap moves the beacon, and an organizer's open
  // Today screen read the whole registration list after each one. What
  // this page itself changed it paints at once and does not wait for.
  var CATCHUP_GAP = 15000, caughtAt = 0;
  function bumped() {
    reconcile();
    if (editing()) return;
    if (refreshTimer) return;
    var wait = Math.max(300, caughtAt + CATCHUP_GAP - Date.now());
    refreshTimer = setTimeout(function () { refreshTimer = null; catchUp(); }, wait);
  }
  async function stream() {
    for (;;) {
      if (document.hidden) { await new Promise(function (r) { setTimeout(r, 1000); }); continue; }
      try {
        var resp = await fetch(KEEP, { headers: { Accept: 'text/event-stream' } });
        if (!resp.ok) {
          liveEl.className = 'dot off';
          await new Promise(function (r) { setTimeout(r, 30000); });
          continue;
        }
        liveEl.className = 'dot on';
        var rd = resp.body.getReader();
        var dec = new TextDecoder();
        var buf = '';
        for (;;) {
          var chunk = await rd.read();
          if (chunk.done) break;
          buf += dec.decode(chunk.value, { stream: true });
          var evs = buf.split('\n\n');
          buf = evs.pop();
          evs.forEach(function (ev) {
            if (document.hidden) return;
            var parsed = sseEvent(ev);
            if (!parsed.name || parsed.name.slice(-4) !== '/rev') return;
            if (parsed.name.indexOf('old') === 0) {
              if (lastRev !== null && parsed.data && parsed.data !== lastRev) bumped();
              lastRev = parsed.data;
              return;
            }
            lastRev = parsed.data;
            bumped();
          });
        }
      } catch (e) { /* the stream severed: reconnect below */ }
      liveEl.className = 'dot off';
      await new Promise(function (r) { setTimeout(r, 3000); });
    }
  }

  // a view with unsaved typing is not left by accident: the move is put
  // back unless the organizer says to drop the typing
  window.addEventListener('hashchange', function () {
    if (restoring) { restoring = false; return; }
    if (dirty && !window.confirm('You have changes here that are not saved. Leave and lose them?')) {
      if (location.hash !== lastHash) { restoring = true; location.hash = lastHash; }
      return;
    }
    dirty = false;
    lastHash = location.hash;
    model = null; dry = null; refresh();
  });
  // Read fresh INTO the caches rather than emptying them first. An empty
  // cache makes the views paint "Loading" over a page somebody is
  // reading, and the repaint after it lands at the top of the list.
  // This way the page only changes when the ship's answer does, and
  // render() leaves the DOM alone when it has not.
  function catchUp() {
    if (document.hidden || editing()) return;
    caughtAt = Date.now();
    Promise.all([needRoster(), read('/counts').then(function (d) { countsDoc = d; })])
      .then(refresh, function () { });
  }
  // coming back to a tab left open is the moment the data on screen is
  // most likely to be old, so that reads too rather than just repainting
  document.addEventListener('visibilitychange', catchUp);
  setInterval(catchUp, 60000);
  drawActor();
  refresh();
  stream();
})();
