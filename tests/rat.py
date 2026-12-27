# 分数の乱数テスト: 答えを Python の Fraction でくらべる
import random,subprocess,os,sys,math
from fractions import Fraction as F
random.seed(int(sys.argv[1]) if len(sys.argv)>1 else 1)
T=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','tpl')
def num():
    k=random.choice([2,4,10,30,61,64,100,200]); n=random.getrandbits(k)*random.choice([1,-1]); d=random.choice([1,random.getrandbits(random.choice([2,4,30,64,130]))+1]); return F(n,d)
def s(x): return str(x.numerator) if x.denominator==1 else f'{x.numerator}r{x.denominator}'
def rnd(x): v=math.floor(abs(x)+F(1,2)); return v if x>=0 else -v
def fl(x):
    try: return x.numerator/x.denominator
    except OverflowError: return None
def fix(x,k): v=rnd(abs(x)*10**k); t=str(v).rjust(k+1,'0'); return ('-' if x<0 else '')+(t[:-k]+'.'+t[-k:] if k else t)
q=[];w=[]
def add(g,x): q.append(g); w.append(x)
for _ in range(6000):
    a,b=num(),num(); A,B=s(a),s(b); o=random.randrange(17)
    if o==0: add(f'X is ({A})+({B})',s(a+b))
    elif o==1: add(f'X is ({A})-({B})',s(a-b))
    elif o==2: add(f'X is ({A})*({B})',s(a*b))
    elif o==3 and b: add(f'X is ({A}) rdiv ({B})',s(a/b))
    elif o==4 and b and b.denominator>1: add(f'X is ({A})/({B})',s(a/b))
    elif o==5 and a: e=random.randrange(-6,7); a=a if a.denominator>1 else a+F(1,3); add(f'X is ({s(a)})^({e})',s(a**e))
    elif o==6: add(f'(({A})<({B})->X is -1;({A})=:=({B})->X=0;X=1)',str((a>b)-(a<b)))
    elif o==7: add(f'(compare(O,{A},{B}),X=O)','<' if a<b else '>' if a>b else '=')
    elif o==8: add(f'X is float({A})',('F',fl(a)))
    elif o==9: # 分数と小数の大小は正確にくらべる
        f=fl(a); r=repr(f)
        if '.' in r and 'e' not in r: add(f'(({A})<({r})->X is -1;({A})=:=({r})->X=0;X=1)',str((a>F(f))-(a<F(f))))
    elif o==10: add(f'X is floor({A})*3+ceiling({A})',str(math.floor(a)*3+math.ceil(a)))
    elif o==11: add(f'X is round({A})-7*truncate({A})',str(rnd(a)-7*math.trunc(a)))
    elif o==12: k=random.randrange(25); add(f"format(atom(X),'~{k}f',[{A}])",fix(a,k))
    elif o==13: add(f'(assertz(m({A})),retract(m(Y)),findall(Y,Y=Y,[Z]),copy_term(Z,X))',s(a))
    elif o==14: f=random.choice([fl(a) or 1.5,random.random(),round(random.random()*100,3)]); add(f'(Z is rational({f:.17e}),X is float(Z))' ,('F',float(f'{f:.17e}')))
    elif o==15: f=random.choice([random.randrange(1,2000)/random.randrange(1,2000),round(random.random()*100,3)]); add(f'X is rationalize({f:.17e})',('R',f))
    elif o==16: k=random.randrange(2,9); add(f'X is (({A})*({B})+1r{k})-({B})*({A})',f'1r{k}')
src=''.join(f'{g}, write(X), nl, fail.\n' for g in q)
r=subprocess.run([T,'-q','-g','dynamic(m/1)'],input=src,capture_output=True,text=True).stdout.split('\n')
r=[x for x in r if x!='false.' and x]
def ok(x,y):
    try:
        if not isinstance(x,tuple): return x==y
        if x[0]=='F': return float(y)==x[1]
        v=F(y.replace('r','/')); return fl(v)==x[1] and v.denominator<=max(2000,1000)
    except ValueError: return False
bad=[(g,x,y) for g,x,y in zip(q,w,r) if not ok(x,y)]
print(len(q),'問、返事',len(r),'、ちがい',len(bad)+abs(len(q)-len(r)))
for b in bad[:8]: print(b)
