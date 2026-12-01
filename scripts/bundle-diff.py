#!/usr/bin/env python3
"""The release check: two bundle.json exports, one taken before a
release and one after, compared record by record.

usage: scripts/bundle-diff.py PRE.json POST.json

Every registration and intention must be in both and identical, and
settings, counts and signatures must be identical. Allowed: the bundle
version moving, starter copy keys a release adds, and signatures going
from absent (a bundle from before them) to empty. Prints counts only,
never a record, since the bundles hold attendee data. Ends ALL OK or
FAIL; exit status 1 on FAIL.
"""
import json
import sys

pre, post = (json.load(open(p, encoding='utf-8')) for p in sys.argv[1:3])
fails = []


def say(line, ok=True):
    print(('  ok   ' if ok else '  FAIL ') + line)
    if not ok:
        fails.append(line)


def by_id(rows):
    return {r['id']: r for r in rows or []}


for name in ('regs', 'intents'):
    a, b = by_id(pre.get(name)), by_id(post.get(name))
    missing = [k for k in a if k not in b]
    added = [k for k in b if k not in a]
    changed = [k for k in a if k in b and a[k] != b[k]]
    say(f'{name}: {len(a)} before, {len(b)} after, {len(missing)} missing, {len(added)} added, {len(changed)} changed',
        not (missing or added or changed))

for name in ('settings', 'counts'):
    say(f'{name}: identical', pre.get(name) == post.get(name))

ca, cb = pre.get('copy') or {}, post.get('copy') or {}
gone = [k for k in ca if k not in cb]
moved = [k for k in ca if k in cb and ca[k] != cb[k]]
new = sorted(k for k in cb if k not in ca)
say(f'copy: {len(ca)} keys before, {len(gone)} gone, {len(moved)} changed, {len(new)} added', not (gone or moved))
if new:
    print('       added: ' + ', '.join(new))

sa, sb = pre.get('sigs'), post.get('sigs')
if sa is None:
    say(f'sigs: absent before, {len(sb or {})} parties after', not sb)
else:
    say(f'sigs: {len(sa)} parties, identical', sa == sb)

print(f'  version {pre.get("version")} -> {post.get("version")}')
print()
print('ALL OK' if not fails else 'FAIL')
sys.exit(1 if fails else 0)
