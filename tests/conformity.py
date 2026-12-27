# ISO の構文の適合テスト（Ulrich Neumerkel の表。ここには写さず、ダウンロードして使う）
#   curl -o /tmp/conf.html https://www.complang.tuwien.ac.at/ulrich/iso-prolog/conformity_testing
#   python3 tests/conformity.py /tmp/conf.html
# 表示される「ちがい」は、変数の名前や答えの書き方のちがいもふくむ。目で確かめる
import html,re,subprocess,sys,os
from concurrent.futures import ThreadPoolExecutor
T=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','tpl')
t=open(sys.argv[1],encoding='latin-1').read()
rows=[[html.unescape(re.sub('<[^>]+>','',re.sub(r'<br[^>]*>','\n',x))).strip() for x in re.split(r'<t[dh][^>]*>',r,flags=re.I)] for r in re.split(r'<tr[^>]*>',t,flags=re.I)]
groups=[]
for c in rows:
    if len(c)<4 or not re.fullmatch(r'\d+',c[1]): continue
    n,q,a=c[1],c[2],c[3]
    dep=q.startswith('/**/'); q=q[4:].strip() if dep else q
    q=q.replace('\xa0',' ')
    if dep and groups: groups[-1].append((n,q,a))
    else: groups.append([(n,q,a)])
def run(g):
    res=[]
    for i,(n,q,a) in enumerate(g):
        src='\n'.join(x[1] for x in g[:i] if 'syntax' not in x[2])+"\nput_char('@'),put_char('@'),nl,fail.\n"+q+'\n'
        try: o=subprocess.run([T,'-q','--iso'],input=src.encode(),capture_output=True,timeout=10); out=(o.stdout+o.stderr).decode(errors='replace')
        except subprocess.TimeoutExpired: out='@@ TIMEOUT'
        out=(o.stdout.decode(errors='replace').split('@@\nfalse.\n')[-1]+' '+(lambda e:e)(o.stderr.decode(errors='replace'))).strip()
        res.append((n,q,a,out))
    return res
def ok(q,a,o):
    b=re.sub(r'[°²³]','',a).strip(); se='Syntax error' in o
    if 'syntax err' in b and se: return True
    if b=='waits': return True
    if b.startswith('succeeds'): return not se and 'Error' not in o and 'false.' not in o
    if b=='fails': return 'false.' in o
    if b.startswith('p._e'): return 'No permission' in o
    if se: return False
    for e in re.split(r'\n| or ',b.replace('e.g. ','')):
        e=e.strip()
        if 'writ' in q and not e.endswith('_1)'):
            if o.startswith(e): return True
        e2=re.sub(r'\s|\.$','',e)
        if e2 and e2 in re.sub(r'\s','',o): return True
    return False
with ThreadPoolExecutor(8) as ex: R=[r for g in ex.map(run,groups) for r in g]
R.sort(key=lambda r:int(r[0]))
bad=[r for r in R if not ok(*r[1:])]
print(len(R),'問、ちがい',len(bad))
for n,q,a,o in bad: print(f"#{n} {q!r} => {a!r} | {o[:110]!r}")
