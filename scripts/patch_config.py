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
def unset(sym):
    global lines
    out=[]
    for l in lines:
        if re.match(r'^CONFIG_%s=' % sym, l):
            out.append('# CONFIG_%s is not set' % sym)
        else: out.append(l)
    lines = out
# 精确匹配出厂版本串
setv('LOCALVERSION', '"-qgki-gcc3ec22f5061"')
unset('LOCALVERSION_AUTO')
# 集成 SukiSU（manual su），关闭 KPM 动态代码热补丁以排除稳定性风险
setv('KSU','y'); setv('KSU_MANUAL_SU','y')
unset('KPM'); unset('KSU_DEBUG')
# 不改动 DEBUG_INFO / LTO / CFI / MODVERSIONS，完全保留原厂值
open(p,'w').write('\n'.join(lines)+'\n')
print('patched v6')
