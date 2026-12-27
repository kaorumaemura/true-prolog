# 計算の乱数テスト: 答えを Python で計算してくらべる（ほかの Prolog にはたよらない）
import random,subprocess,os,sys
from fractions import Fraction
random.seed(int(sys.argv[1]) if len(sys.argv)>1 else 1)
T=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','tpl')
def tdiv(a,b): q=abs(a)//abs(b); return q if (a<0)==(b<0) else -q
import math
ops={'+':lambda a,b:a+b,'-':lambda a,b:a-b,'*':lambda a,b:a*b,'//':tdiv,'rem':lambda a,b:a-b*tdiv(a,b),'mod':lambda a,b:a%b,'div':lambda a,b:a//b,
 '/\\':lambda a,b:a&b,'\\/':lambda a,b:a|b,'xor':lambda a,b:a^b,'<<':lambda a,b:a<<b,'>>':lambda a,b:a>>b,'^':lambda a,b:a**b,
 'gcd':math.gcd,'max':max,'min':min,'cmp':lambda a,b:(a>b)-(a<b),'fcmp':None,'f':None}
def num():
    k=random.choice([2,20,59,60,61,62,63,64,65,128,200]); v=random.choice([random.getrandbits(k),1<<k]); v+=random.choice([0,0,-1,1]); return random.choice([v,-v])
q=[];w=[]
for _ in range(6000):
    o=random.choice(list(ops)); a,b=num(),num()
    if o in('<<','>>'): b=random.randrange(140)
    if o=='^': b=random.randrange(9)
    if o in('//','rem','mod','div') and b==0: b=3
    if o in('gcd','max','min'): e=f'{o}({a},{b})'
    elif o=='cmp': q.append(f'(({a})<({b})->X is -1;({a})=:=({b})->X=0;X=1)'); w.append(str(ops[o](a,b))); continue
    elif o in('fcmp','f'):
        m=random.getrandbits(53)*random.choice([1,-1]); f=math.ldexp(m,random.randrange(-60,150)); n=random.choice([a,int(f),int(f)+1,int(f)-1])
        if o=='f': q.append(f'X is {f!r}' if '.' in repr(f) else 'X is 1.5'); w.append(('F',f if '.' in repr(f) else 1.5)); continue
        q.append(f'(({n})<({f:.1f})->X is -1;({n})=:=({f:.1f})->X=0;X=1)' ); d=Fraction(n)-Fraction(float(f'{f:.1f}')); w.append(str((d>0)-(d<0))); continue
    else: e=f'({a}) {o} ({b})'
    q.append('X is '+e); w.append(str(ops[o](a,b)))
src=''.join(f'{g}, write(X), nl, fail.\n' for g in q)
r=subprocess.run([T,'-q'],input=src,capture_output=True,text=True).stdout.split('\n')
r=[x for x in r if x!='false.' and x]
bad=[(g,x,y) for g,x,y in zip(q,w,r) if (float(y)!=x[1] if isinstance(x,tuple) else x!=y)]
print(len(q),'問、返事',len(r),'、ちがい',len(bad)+abs(len(q)-len(r)))
for b in bad[:10]: print(b)
