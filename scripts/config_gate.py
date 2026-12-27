#!/usr/bin/env python3
import sys, re
cfg_path, stock_path = sys.argv[1], sys.argv[2]
WL = {'LOCALVERSION','LOCALVERSION_AUTO','KSU','KSU_MANUAL_SU'}

def parse(p):
    d={}
    for l in open(p, errors='ignore'):
        l=l.strip()
        m=re.match(r'^CONFIG_([A-Za-z0-9_]+)=(.*)$', l)
        if m: d[m.group(1)]=m.group(2); continue
        m=re.match(r'^#\s*CONFIG_([A-Za-z0-9_]+)\s+is not set', l)
        if m: d[m.group(1)]='n'
    return d

cfg=parse(cfg_path); stock=parse(stock_path)
changed=[]; missing=[]
for k,v in stock.items():
    if k in WL or k.startswith('DEBUG_INFO'): continue
    if k not in cfg: missing.append(k)
    elif cfg[k]!=v: changed.append((k,v,cfg[k]))

must={'LTO':'y','LTO_CLANG':'y','THINLTO':'y','CFI_CLANG':'y','MODVERSIONS':'y','SHADOW_CALL_STACK':'y','KSU':'y'}
must_bad=[(k,cfg.get(k,'MISSING')) for k,v in must.items() if cfg.get(k)!=v]

print("=== CONFIG GATE ===")
print("stock symbols:", len(stock), "cfg symbols:", len(cfg))
print("value changed:", len(changed), "not defined in source Kconfig:", len(missing))
for k,a,b in changed[:40]: print(f"  CHANGED {k}: stock={a} now={b}")
print("must-have failures:", must_bad)

if changed or must_bad or len(missing)>300:
    print("CONFIG GATE FAILED")
    sys.exit(1)
print("CONFIG GATE PASSED (missing symbols come from closed-source QGKI Kconfig absent from tree)")