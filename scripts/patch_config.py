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
# 集成 SukiSU（manual su）
setv('KSU','y'); setv('KSU_MANUAL_SU','y')
# 仅关闭调试信息以缩短编译，不改变代码生成/符号CRC
unset('DEBUG_INFO'); unset('DEBUG_INFO_DWARF4'); unset('DEBUG_INFO_REDUCED')
open(p,'w').write('\n'.join(lines)+'\n')
print('patched v5')
