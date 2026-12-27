#!/usr/bin/env python3
import sys, re

path = sys.argv[1]
text = open(path).read()
lines = [l for l in text.splitlines()]

want_set = {
    'CONFIG_LOCALVERSION': '"-qgki-gcc3ec22f5061"',
    'CONFIG_KSU': 'y',
    'CONFIG_KSU_MANUAL_SU': 'y',
    'CONFIG_LTO_NONE': 'y',
}
want_unset = [
    'CONFIG_LOCALVERSION_AUTO',
    'CONFIG_DEBUG_INFO',
    'CONFIG_DEBUG_INFO_DWARF4',
    'CONFIG_LTO',
    'CONFIG_LTO_CLANG',
    'CONFIG_THINLTO',
    'CONFIG_CFI_CLANG',
    'CONFIG_CFI_CLANG_SHADOW',
    'CONFIG_SHADOW_CALL_STACK',
    'CONFIG_SHADOW_CALL_STACK_VMAP',
]

out, seen = [], set()
for line in lines:
    m = re.match(r'^(CONFIG_[A-Za-z0-9_]+)=', line)
    if m and m.group(1) in want_set:
        k = m.group(1)
        out.append(f'{k}={want_set[k]}')
        seen.add(k)
        continue
    if m and m.group(1) in want_unset:
        k = m.group(1)
        out.append(f'# {k} is not set')
        seen.add(k)
        continue
    m2 = re.match(r'^# (CONFIG_[A-Za-z0-9_]+) is not set$', line)
    if m2 and m2.group(1) in want_set:
        k = m2.group(1)
        out.append(f'{k}={want_set[k]}')
        seen.add(k)
        continue
    out.append(line)

for k, v in want_set.items():
    if k not in seen:
        out.append(f'{k}={v}')
for k in want_unset:
    if k not in seen:
        out.append(f'# {k} is not set')

open(path, 'w').write('\n'.join(out) + '\n')
print('patched', len(seen), 'symbols')
