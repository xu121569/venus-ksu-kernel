import sys, re
p = sys.argv[1]
lines = open(p).read().splitlines()
def setv(sym, val):
    global lines
    out=[]; found=False
    for l in lines:
        if re.match(r'^(#\s*)?CONFIG_%s[= ]' % sym, l):
            out.append('CONFIG_%s=%s' % (sym, val)); found=True
        else: out.append(l)
    if not found: out.append('CONFIG_%s=%s' % (sym, val))
    lines = out
# 精确匹配出厂版本串
setv('LOCALVERSION', '"-qgki-gcc3ec22f5061"')
setv('LOCALVERSION_AUTO', 'n')
# 集成 SukiSU（manual su），显式写 CONFIG_KPM=n 防止 default y 覆盖
setv('KSU','y'); setv('KSU_MANUAL_SU','y')
setv('KPM','n'); setv('KSU_DEBUG','n')
open(p,'w').write('\n'.join(lines)+'\n')
print('patched v6.1')