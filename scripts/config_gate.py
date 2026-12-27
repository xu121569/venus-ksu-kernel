#!/usr/bin/env python3
import sys, re
cfg_path, stock_path = sys.argv[1], sys.argv[2]
WL = {'LOCALVERSION','LOCALVERSION_AUTO','KSU','KSU_MANUAL_SU','DEBUG_INFO','DEBUG_INFO_DWARF4','DEBUG_INFO_REDUCED'}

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
bad=[]; new=[]
for k,v in stock.items():
    if k in WL or k.startswith('DEBUG_INFO'): continue
    cv=cfg.get(k, 'MISSING')
    if cv!=v:
        bad.append((k, v, cv))
for k in cfg:
    if k not in stock and k not in WL and not k.startswith(('KSU','KSU_','DEBUG_INFO')):
        new.append(k)

print("=== CONFIG GATE ===")
print("stock symbols:", len(stock), "cfg symbols:", len(cfg))
print("changed/missing vs stock (non-whitelist):", len(bad))
for k,v,cv in bad[:60]:
    print(f"  DIFF {k}: stock={v} now={cv}")
print("new symbols (info only):", len(new), new[:20])
if bad:
    print("CONFIG GATE FAILED - aborting before build")
    sys.exit(1)
print("CONFIG GATE PASSED")
