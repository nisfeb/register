# Register: every pilgrim signs the waiver

sneagan, 2026-11-30: "our lawyer has said that we need to have actual signatures from everyone in the party, not just a checkbox on the registration. let's design a way for users to sign in the browser a PDF of the waiver attached to their party and have each person in the party sign."

The document is CaminoWaiver2026.pdf: two pages, Letter, sha-256 `2b961c1b08301900b009c108350335f26f6e4499ad06433dd66e4665b8dcaeef`. Its wording matches the `waiver.text` production serves today, word for word apart from curly quotes and the signature block. So this changes who signs and how, not the terms.

## Where things stand

- Production (v21, ~hadmyn) holds 579 registrations, 249 of them complete. Its `/api/status` on 30 Nov counted 342 on the full track and 27 on Bambino, so about 370 people need a signature. Mode is live and registration closed on 30 Oct. In every complete party the registrant "adopted" the waiver once, for everyone (`waiver [%adopt <text hash> %completed]`). The lawyer says that is not enough.
- A person has a name and `child=?`, with no id and no email. The party has one email. Check-ins follow a person by first and last name, case aside (`+name-is`, `+person-at`). Signatures do the same.
- The wristband is decided per party: complete, and the waiver `%completed` or `%paper` (`+wristband`).
- Freeze from Wed 2 Dec. Dress rehearsal and fresh volunteer logins on Thu 3 Dec. The event runs Fri 4 to Sun 6 Dec.

## Decisions (sneagan, 2026-11-30)

1. Check-in goes per person, with paper as the fallback. A volunteer sees "no waiver" next to each person who has none. That person signs on their own phone in line, or signs paper and the volunteer ticks it. No wristband for that person until one is in.
2. A child needs two parent or guardian signatures, as the form says. One guardian signs for the child and a second signs too, either from the party or through the forwarded link.
3. Every complete party gets an email with its signing link before Friday, sent from a new organizer button. The morning check-in mail repeats the link for anyone still missing. sneagan reads the email text before the first press.

## The cut line

v22 ships by Tue 1 Dec night, by the release recipe, before the freeze. It comes in two tiers, so the check-in change cannot hold back the rest.

Tier 1 touches nothing on the check-in path, and ships if it is green:

- the signing page, the signature store, and its backup and restore
- the signing-link email button, and the link in the morning mail
- the backoffice waiver panel for each party, with that party's signed PDF, and the "waivers missing" segment

Tier 2 ships only if it is green as well, including every check-in test from the 24 Nov plan:

- check-in: the per-person waiver state, the paper tick, and the waiver state on the self check-in page

If tier 2 is not green, check-in stays as v21 has it. Organizers print the "waivers missing" list each morning, and a paper table before the start line works through it.

After the event: one export of every signed waiver as PDFs for the lawyer, made off the ship from a backup.

Not built: voiding a wrong signature, such as someone signing as the wrong person. An organizer writes a note and the person signs paper. Add a void if it happens more than a handful of times.

If tier 1 is not green by Wednesday morning either, nothing ships and the weekend runs on paper. Each person signs a printed waiver at the check-in table, the forms go in a box, and the check-in app stays as v21 has it. Print about 400 copies either way.

For the lawyer, before the email goes out:

- the consent sentence, and one signed PDF from the test ship
- what a sole parent or guardian does, since the form asks for both. Until the lawyer answers, the page tells them to bring the paper form to check-in and speak to an organizer, and the child shows as unsigned.

## What a signature is

Each party gets one file, `/sigs/<rid>`. It is JSON, written only by the writer, and only ever appended to. It never touches the reg, so there is no new reg shape. Each record holds:

| field | what |
|---|---|
| first, last | the person it is for, as named in the party at signing |
| role | `self` (an adult for themselves), `guardian` (for a child), `paper` (a paper form a volunteer or organizer took) |
| signer | the printed name of whoever signed; for `self`, the person's own |
| mark | the drawn signature as an SVG path in a 600 by 150 box, at most 16 KB |
| at | ship time |
| by | `pilgrim`, or `admin:<name>` for a volunteer or organizer |
| ip, ua | `x-forwarded-for` (else eyre's address) and the user-agent |
| doc | sha-256 of the PDF the page showed |
| consent | the consent sentence the signer ticked, verbatim |

Who counts as signed is decided by `+signed-people` in the lib, which is pure and unit-tested:

- an adult: a `self` or `paper` record under their name
- a child: a `paper` record, or two `guardian` records whose signers differ, case aside
- anyone in a party whose old waiver method is `%paper`, because an organizer took paper for it before this existed. Organizers should confirm those paper forms were per person.
- a rename detaches a signature, as it should, because the signed name has to be the walker's name
- two people of one name in a party (a father and son both called John Smith) each need their own: records are counted per name, so k people of a name need k satisfied sets, paired in order as `+name-claims` pairs check-ins

## The pilgrim

The route is `#sign/<rid>/<sign token>`. The sign token is the first 16 hex digits of sha-256 over the manage token and the word `sign`, recomputed on the ship, so nothing is stored. It opens only the signing page, so forwarding it does not hand out edit or cancel. The manage token also opens the page.

The page lists the party with each person's state: "Signed", "Sign", or for a child "1 of 2 guardians". Under the list is "Send this page to the others in your party", which uses Web Share and falls back to copying the link.

Signing one person:

1. The PDF's two pages show as images (`waiver-1.png`, `waiver-2.png`, made with pdftoppm at 150 dpi and laid like `logo.png`). They run full width with pinch to zoom, with a link to the PDF itself.
2. Under them are the printed name, the child's name for a child, the date, a signature pad, the consent box and a "Sign" button. The printed name is filled with the person's own name for an adult and left for the guardian's name for a child. The date is the event's local date, shown and not editable. The pad uses pointer events and has a Clear button. The consent sentence is the copy key `sign.consent`, default "I agree to sign this agreement electronically, and my drawn signature has the same effect as my handwritten one."
3. For a child the page asks "Who is signing for {{child}}?". The answer is an adult in the party, or "someone else" with a name box. The second guardian must be a different name, and the page says who has signed already.
4. After "Sign", page 2 shows the signature, name and date over its lines, at the same coordinates the PDF uses, and the list moves on.

Entry points:

- The `#next` and `#manage` pages of a complete party show "Waivers: 2 of 4 signed" and a "Sign the waivers" button.
- The self check-in page (`#checkin`) shows each person's waiver state and offers the signing page to anyone unsigned. It does not refuse them. That changed after testing, see "After testing" below.

The `%waiver` status step and its "Adopt and sign" stay as they are. Only a party promoted from the wait list still passes through that step, and it gates payment, which per-person signing does not.

## The volunteer

The roster row gains `signed` for each person, and each person shows "Waiver ✓" or "No waiver". Tapping someone with no waiver asks "No signed waiver. Have them sign on their phone, or hand them a paper one." with "Paper signed, check in" and "Cancel". That one tap queues an item with `paper: true`. `+apply-checkins` sends a `sign` op with role `paper` before the check-in op, so the offline queue and its drain need no second path. The wristband line for that person reads "No wristband: no waiver" until then. The prompt also offers "Check in, waiver still to sign", and a checked-in person with no waiver gets a "Paper signed" button that asks first and keeps the original check-in.

The ship never refuses a volunteer's check-in for a missing waiver. The block lives only in the volunteer's screen. A tap queued offline against an old roster must still land when it drains, so the ship records it and the roster flags the person as checked in without a waiver. The "waivers missing" list in the backoffice shows them.

Someone who signed on their phone a moment ago still shows "No waiver" on a roster that is up to 15 s old. So the prompt first rereads that one party through the existing owner route `GET /api/admin/reg/<rid>`, which gains `signed` per person for the Waivers panel anyway, and checks them in directly if the signature is there. Offline, the prompt offers only paper. A paper tick for someone who had also signed online is an extra record, not an error.

## The organizer

- Each registration gets a Waivers panel: each person and their state, and every record with signer, time, role, by and ip. "Signed waivers (PDF)" builds one PDF for the party in the browser with pdf-lib, vendored and served owner-only. An adult gets the two pages with signature, name and date stamped. A child gets the minor's name, the first guardian on the first lines and the second on the "other parent" lines. A last page carries the evidence: record times, ip, user-agent and the document hash.
- A roster segment "waivers missing" lists complete parties with anyone unsigned. Reports shows "N of M people signed".
- Emails gain a template `sign` with `{{sign_link}}` and `{{missing}}` (the names still to sign). Its words are copy keys, so the organizers own them. The button "Send signing links" mails complete parties that have anyone unsigned and no `email.sign` history line, 25 a press when live. It uses the same machinery as the check-in mail: `+mail-each` takes the template and the mark as arguments. `+mail-vars` gains `sign_link` and `missing`, so the morning check-in body can carry them too.

Stamp positions on page 2, in PDF points with the origin at the bottom left, taken from `pdftotext -bbox`:

| what | x | baseline y |
|---|---|---|
| signature | 142 to 340 | 278 |
| printed name | 192 to 366 | 250 |
| date | 398 to 506 | 250 |
| minor's name | 238 to 442 | 208 |
| other guardian's signature | 280 to 454 | 194 |
| other guardian's name | 329 to 503 | 180 |
| other guardian's date | 119 to 239 | 167 |

The page images use the same numbers, scaled.

## The ship

- `on-load` adds `[%fall %| /sigs empty-dir:loader]` and lays the PDF and its two page images with `%over`. The PDF's sha-256 comes back as `doc` in the signing page's answer below, and every signature must carry it.
- `GET /api/reg/<rid>/waivers?t=` answers the party, who has signed, and the sign link when `t` is the manage token.
- `POST /api/reg/<rid>/sign-person?t=` takes `{first, last, role, signer, mark, doc, consent}`. It refuses:
  - a name not in the party (404)
  - a role that does not fit the person (400)
  - a child who already has two guardian records, or the same guardian twice (409)
  - a `doc` that is not the PDF the ship serves (409, code `stale`)
  - a mark over 16 KB, or with characters outside `MLml0-9 .-` (400)
  - no consent (400)
  - more than 4 records for one person (409)
- The writer op `sign` checks the same things and never crashes.
- The bundle becomes `[%3 regs settings copy counts intents sigs=(list [@ta json])]`. Restore reads %1, %2 and %3, and a %1 or %2 bundle leaves `/sigs` alone. bundle.json gains `sigs`, and the release diff compares sigs too.
- The roster reads every `/sigs/<rid>`, about 580 small reads per load. Measure with checkin-load.py on the production copy. If the roster slows by more than a fifth, the writer keeps a `/sigs-index.json` of rid to signed names and the roster reads that instead.

## Tests

- Unit: `+signed-people` for an adult's own signature, an adult's paper, a child with one guardian, a child with two, the same guardian twice, party paper, a rename detaching, and a father and son of one name where only one has signed. Also the bundle %2 and %3 round trip.
- Check-in: a volunteer tap on an unsigned person is applied, not refused, on the ship.
- api-matrix: every refusal above, a good signature read back, and the sign token unable to edit or cancel.
- Check-in: a paper tap queued offline drains as one paper record and one check-in. A self check-in that includes an unsigned person checks them in, and the page says they have not signed.
- Click-through at phone width: sign an adult, sign a child twice, and open the backoffice PDF with all three signatures in the right places.
- Release recipe: pre and post export, 579 of 579 registrations unchanged, sigs empty before and after.

## Order of work

- Monday: the lib (`+signed-people`, the records, bundle %3) with its tests, the ship routes and the writer op, the page images.
- Tuesday morning: the pilgrim page, the volunteer change, the backoffice panel and PDF, the email button.
- Tuesday afternoon: the full gate on the production copy, then sneagan's go for the release.
- Wednesday: sneagan reads the email, and the organizers press "Send signing links".
- Thursday: the dress rehearsal runs on v22.

## After testing (sneagan, 30 Nov)

sneagan tested the signing page on a test ship and said: "this signing form is approved." Then three changes:

- An editable `sign` email on the Emails page, like the others, with a "Send signing links" button that goes "only to the emails of actual attending pilgrims". Attending is taken as a complete registration: not the wait list, cancelled, unpaid or awaiting assistance. People have no email of their own, so it goes to each party's contact email, once per party. Pressing it again reaches only parties that completed since. A resend from a party page counts as sent. The line the morning check-in mail adds for anyone unsigned (`email.checkin.sign_line`) is editable there too.
- On each party page, "View signed waivers (PDF)" opens the party's PDF in a new tab, and "Send the signing link again" shows while anyone is unsigned.
- Self check-in: "someone who is checked in should have their name on the checked in page even if they are solo ... during check in the users should be offered a chance to sign the waiver if they haven't already. it's not required at this step, but waiver status should also be indicated next to each name on the checked in view so volunteer staff can direct people who have not signed to the paper signing area." So the ship no longer refuses an unsigned person's self check-in (the 409 `unsigned` is gone). The page lists every name with the time and "Waiver signed" or "Waiver not signed", and offers "Sign the waiver now" with a way back. The entrance volunteers reading the phone are the gate.

## Results (1 Dec)

- `scripts/full-regression.sh`, ALL GREEN. Fresh install: deploy, page-smoke, public-form-click, public-edit-click, public-checkin-click, sign-click, weekend-sim, api-matrix. Production copy (prod-copy-v21): deploy, checkin-click, admin-click, checkin-day, hang, login, stale and tabs clicks, counts-race-click, checkin-edit-probe, concurrency, crash at 30 s.
- Nobody on the production copy has a per-person signature, so every volunteer tap stops at the paper prompt, as it will on production until people sign. The regression now records a paper waiver for everyone in a complete party (`paper-all`) before the volunteer suites. The unsigned paths are the fresh half's.
- Release rehearsal on the production copy: export on v21, deploy v22 (no errors), export again, `scripts/bundle-diff.py`: 579 of 579 registrations and 36 of 36 intents unchanged, settings, counts and copy identical, signatures absent before and empty after. The jam is not byte-identical, because the bundle moved from %2 to %3.
- The v21 export restored onto v22, with and without wipe: 579 registrations, and a signature made since the backup survives both.
- `scripts/sigs-restore-check.py`, now in the regression: a restore without wipe gives the union of the ship's and the bundle's signatures, each once, applied twice, from the jam and from the JSON bundle. A bundle from before signatures leaves them alone. With wipe the signatures are exactly the backup's.
- Unit: hoon register 78, checkin-test 237.

Release day: run `scripts/bundle-diff.py` over the pre and post exports in place of a byte compare of the jam.
