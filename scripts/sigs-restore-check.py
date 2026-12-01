#!/usr/bin/env python3
"""Signatures through a backup and a restore, on a TEST ship.

usage: scripts/sigs-restore-check.py BASE JAR

A party of two, one signed, is backed up; then the other signs and a
new party signs. A restore without wipe must give each party the union
of its records and the bundle's, once each, however often it is applied
and from the jam or the JSON bundle alike. A bundle from before the
signatures must leave them alone. A restore with wipe must make the
signatures exactly the backup's. Ends ALL OK or FAIL.
"""
import base64, hashlib, json, subprocess, sys, time, urllib.request

BASE, JAR = sys.argv[1:3]
API = BASE + '/apps/register/api'
STAMP = str(int(time.time()))[-6:]
fails = []


def curl(m, path, body=None, admin=True):
    cmd = ['curl', '-s', '-m', '300', '-X', m, '-w', '\n%{http_code}', API + ('/admin' if admin else '') + path]
    if admin:
        cmd += ['-b', JAR, '-H', 'x-actor: restore']
    if body is not None:
        cmd += ['-H', 'content-type: application/json', '--data-binary', '@-']
    out = subprocess.run(cmd, input=None if body is None else json.dumps(body), capture_output=True, text=True).stdout
    txt, _, code = out.rpartition('\n')
    return int(code or 0), (json.loads(txt) if txt.strip() else None)


def check(label, ok, detail=''):
    print(('  ok   ' if ok else '  FAIL ') + label + ('' if ok else '   ' + str(detail)[:300]))
    if not ok:
        fails.append(label)


def person(first, last):
    return {'first': first, 'last': last, 'child': False, 'days': {'fri': True, 'sat': True, 'sun': True}, 'sun_ten': True,
            'social_fri': False, 'social_sat': False, 'mass_fri': False, 'mass_sat': False, 'mass_sun': False,
            'holy_hour': False, 'bus': False, 'trolley': False, 'first_bsc': True, 'knight_dame': False, 'volunteer': False}


DOC = hashlib.sha256(urllib.request.urlopen(BASE + '/apps/register/waiver.pdf', timeout=60).read()).hexdigest()


def party(mail, names):
    code, d = curl('POST', '/submit', {'track': 'full', 'contact': {'email': mail, 'phone': '904-555-0100', 'street': '1 Beach Rd',
                   'city': 'Jacksonville Beach', 'state': 'FL', 'zip': '32250'}, 'org': '', 'why': 'restore check',
                   'assistance': False, 'together': False, 'people': [person(f, l) for f, l in names]}, admin=False)
    assert code == 200, (code, d)
    time.sleep(2); curl('POST', f'/reg/{d["rid"]}/sign?t={d["token"]}', {}, admin=False)
    time.sleep(2); curl('POST', f'/reg/{d["rid"]}/pay?t={d["token"]}', {}, admin=False)
    time.sleep(2)
    return d['rid'], d['token']


def sign(rid, tok, first, last):
    code, d = curl('POST', f'/reg/{rid}/sign-person?t={tok}',
                   {'first': first, 'last': last, 'role': 'self', 'mark': 'M1 1L9 9', 'doc': DOC, 'consent': True}, admin=False)
    assert code == 200, (code, d)
    time.sleep(3)


def sigs():
    return curl('GET', '/export/bundle.json')[1].get('sigs') or {}


def restore(body, wipe):
    code, dry = curl('POST', '/import?dry=1', body)
    code, d = curl('POST', f'/import?wipe={wipe}&confirm={(dry or {}).get("confirm")}', body)
    assert code == 200, (code, d)
    time.sleep(15)


def once(recs):
    return len({json.dumps(x, sort_keys=True) for x in recs}) == len(recs)


last = 'Restore' + STAMP
a, atok = party(f'restore-a{STAMP}@example.com', [('Sam', last), ('Tess', last)])
sign(a, atok, 'Sam', last)
_, bundle = curl('GET', '/export/bundle.json')
jam = base64.b64encode(subprocess.run(['curl', '-s', '-m', '180', '-b', JAR, API + '/admin/export/bundle.jam'],
                                      capture_output=True).stdout).decode()
pre = bundle.get('sigs') or {}
check('the backup carries the one signature', len(pre.get(a, [])) == 1, pre.get(a))

# after the backup: Tess signs, and a new party signs
sign(a, atok, 'Tess', last)
x, xtok = party(f'restore-x{STAMP}@example.com', [('Xia', last)])
sign(x, xtok, 'Xia', last)
now = sigs()
check('two records on the party and one on the new one', len(now.get(a, [])) == 2 and len(now.get(x, [])) == 1, now.get(a))

for shape, body in (('jam', {'jam': jam}), ('JSON bundle', {'bundle': bundle})):
    for n in (1, 2):
        restore(body, 0)
        s = sigs()
        check(f'{shape} without wipe, applied {n}x: the union, each record once',
              s.get(a) == now.get(a) and once(s.get(a, [])) and s.get(x) == now.get(x), (s.get(a), s.get(x)))

old = dict(bundle); old.pop('sigs', None)
restore({'bundle': old}, 0)
check('a bundle from before the signatures leaves them alone', sigs() == now, '')

restore({'jam': jam}, 1)
s = sigs()
check('with wipe the signatures are exactly the backup\'s', s == pre, (s.get(a), s.get(x)))
check('and the party made since the backup is gone', curl('GET', '/reg/' + x)[0] == 404, '')
curl('POST', '/reg/' + a, {'op': 'cancel', 'note': 'restore check cleanup'})

print()
print('ALL OK' if not fails else f'{len(fails)} FAILED')
sys.exit(1 if fails else 0)
