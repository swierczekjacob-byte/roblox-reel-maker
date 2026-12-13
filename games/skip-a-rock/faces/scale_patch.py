import re
p='/tmp/faces/02_faces.lua'
L=open(p).read().split('\n')
K=1.22
def sc(line, idxs):
    nums=list(re.finditer(r'(?<![\w.])\d+\.\d+|(?<![\w.])\d+(?![\w.])', line))
    out=line
    for i in sorted(idxs, reverse=True):
        m=nums[i]; v=float(m.group())*K
        out=out[:m.start()]+('%.3f'%v).rstrip('0').rstrip('.')+out[m.end():]
    return out
spec={130:[0,1],132:[0,1,2],133:[0,1],135:[0,1],137:[0,1],139:[0],140:[0,1],142:[0,1],143:[0],144:[0,1],
146:[0,1],147:[0],148:[0,1],150:[0,1],151:[1],152:[0,1],154:[0,1],155:[1],156:[0,1],158:[0,1],159:[0],160:[0,1],161:[0,1],
163:[0],165:[1],173:[1],183:[0,1],185:[0,1,2],186:[0,1]}
for ln,ids in spec.items():
    L[ln-1]=sc(L[ln-1],ids)
open(p,'w').write('\n'.join(L))
