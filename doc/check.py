#!/usr/bin/env python3
"""マニュアル（doc/）と、入門・中級・上級（learn/）の例を tpl で動かして、画面が書いてあるとおりか確かめる。
  python3 doc/check.py [章...]        くらべる
  python3 doc/check.py fill [章...]   答えを今の画面で書きなおす（あとで必ず目で確かめる）
```prolog の箱 = プログラム（その章の前の箱と合わせて読みこむ）、「?- 」のある箱 = 画面（箱ごとに新しく起動）。
行の終わりの「 ;」= ; を押す。ほかに、`名前/数` と書いた述語が本当にあるか、13 章に全部のっているかも見る。"""
import fcntl, glob, os, pty, re, select, struct, subprocess, sys, tempfile, termios, time
from concurrent.futures import ThreadPoolExecutor
DOC = os.path.dirname(os.path.abspath(__file__)); TPL = os.path.join(DOC, '..', 'tpl')
BOX = re.compile(r'^```(\w*)\n(.*?)^```$', re.S | re.M)

def screen(text, files, cwd):
    """箱の中の質問を順に打ちこみ、出てきた画面を返す"""
    qs, lines, i = [], text.split('\n'), 0
    while i < len(lines):
        if lines[i].startswith('?- '):
            q = [lines[i][3:]]
            while not re.search(r'\.(\s*%.*)?\s*$', q[-1]): i += 1; q.append(lines[i])
            qs.append([q, 0])
        elif lines[i].startswith('|: '): qs.append([[lines[i][3:]], 0])
        elif lines[i].endswith(' ;') and qs: qs[-1][1] += 1
        i += 1
    pid, fd = pty.fork()
    if pid == 0:
        fcntl.ioctl(0, termios.TIOCSWINSZ, struct.pack('HHHH', 50, 1000, 0, 0))	# 広い画面: 行を折り返さない
        os.chdir(cwd); os.environ.update(TERM='xterm', LC_ALL='C.UTF-8', TZ='Asia/Tokyo'); os.execv(TPL, [TPL, '-q'] + files)
    out = b''
    def wait():
        nonlocal out
        end = time.time() + 30; n = len(out)
        while time.time() < end:
            if select.select([fd], [], [], .2)[0]:
                try: d = os.read(fd, 65536)
                except OSError: return 'eof'
                if not d: return 'eof'
                out += d
            elif len(out) > n:
                if out.endswith((b'\n?- ', b'\n|: ', b'\n[trace] ?- ', b'\n[debug] ?- ')) or out == b'?- ': return 'prompt'
                if out.endswith(b' '): return 'more'
        return 'timeout'
    st = wait()
    for q, k in qs:
        for l in q: os.write(fd, l.encode() + b'\n'); time.sleep(.02)
        st = wait()
        while st == 'more':
            os.write(fd, b';\n' if k > 0 else b'\n'); k -= 1; st = wait()
        if st != 'prompt': break
    try: os.close(fd)
    except OSError: pass
    try: os.kill(pid, 9)
    except OSError: pass
    os.waitpid(pid, 0)
    s = out.decode('utf8', 'replace').replace('\r', '')
    s = re.sub(r'(\[\w+\] )?\?- $', '', s)
    s = '\n'.join(l.rstrip() for l in s.split('\n')).replace(cwd + '/', '')
    return s if st == 'prompt' else s + f'[{st}]\n'

norm = lambda s: re.sub(r'_G?\d+', '_', '\n'.join(l.rstrip() for l in s.strip().split('\n')))

def chapter(f, fill):
    md = open(f).read(); prog = ''; jobs = []
    for m in BOX.finditer(md):
        if m[1] == 'prolog': prog += m[2] + '\n'
        elif not m[1] and re.search(r'^\?- ', m[2], re.M): jobs.append((m, prog))
    def run(j):
        m, p = j
        with tempfile.TemporaryDirectory() as d:
            fs = []
            if p: open(d + '/rei.pl', 'w').write(p); fs = ['rei.pl']
            return screen(m[2], fs, d)
    with ThreadPoolExecutor(3) as ex: res = list(ex.map(run, jobs))
    bad = 0; new = md
    for (m, _), r in zip(jobs, res):
        if norm(r) != norm(m[2]):
            bad += 1
            if not fill: print(f'--- {os.path.basename(f)}: 書いてある画面\n{m[2]}--- 本当の画面\n{r}')
    if fill:
        for (m, _), r in reversed(list(zip(jobs, res))): new = new[:m.start(2)] + r.strip('\n') + '\n' + new[m.end(2):]
        open(f, 'w').write(new); print(f'{os.path.basename(f)}: {len(jobs)} 個の画面を書いた（{bad} 個が変わった）'); return 0
    print(f'{os.path.basename(f)}: 画面 {len(jobs)} 個、ちがい {bad}'); return bad

def names():
    """処理系にある述語の一覧と、説明書に書いた述語をくらべる"""
    g = r"""('$preds'(system,L),forall((member(N/A,L),\+sub_atom(N,0,_,_,'$')),(writeq(s(N,A)),nl))),
      open('lib/INDEX.pl',read,S),repeat,read(S,T),(T==end_of_file->true;T=auto(_,X),forall(member(N/A,X),(writeq(s(N,A)),nl)),fail),
      forall(member(F,['lib/clpfd.pl','lib/complex.pl','lib/dcg/basics.pl','lib/dcg/high_order.pl']),(open(F,read,I),read(I,(:-module(_,E))),close(I),forall(member(P,E),(P=N/A->writeq(s(N,A)),nl;P=N//A->B is A+2,writeq(s(N,B)),nl;true))))"""
    r = subprocess.run([TPL, '-q', '-g', g.replace('\n', ' '), '-t', 'halt'], capture_output=True, text=True, cwd=DOC + '/..')
    have = set()
    for l in r.stdout.split('\n'):
        m = re.match(r"s\((.*),(\d+)\)$", l)
        if m:
            n = m[1]
            if n[0] == '(' and n[-1] == ')': n = n[1:-1]
            if n[0] == "'" and n[-1] == "'": n = n[1:-1]
            have.add((n.replace('\\\\', '\\'), int(m[2])))
    boot = open(DOC + '/../src/boot.pl').read(); lib = ' '.join(re.findall(r"'\$library',\s*\[(.*?)\]", boot, re.S))
    have |= {(n, int(a)) for n, a in re.findall(r'([a-z]\w*)/(\d+)', lib) if n[-1] != '_'}
    def arities(s):
        for p in s.split(','):
            a = p.split('〜'); yield from range(int(a[0]), int(a[-1]) + 1)
    bad = 0; listed = set()
    for f in sorted(glob.glob(DOC + '/[0-9]*.md')):
        t = BOX.sub('', open(f).read())
        for n, dcg, ar in re.findall(r'`([^`\s]+?)(/{1,2})(\d+(?:[,〜]\d+)*)`', t):
            for a in arities(ar):
                if dcg == '//' and (n + '/', a) in have: listed.add((n + '/', a)) if '13-' in f else None; continue
                a += 2 * (dcg == '//')
                if (n, a) not in have:
                    if '12-' not in f: print(f'{os.path.basename(f)}: ない述語 {n}/{a}'); bad += 1
                elif '13-' in f: listed.add((n, a))
    miss = sorted(have - listed)
    if miss: print(f'13 章にない述語 {len(miss)}:', ' '.join(f'{n}/{a}' for n, a in miss)); bad += 1
    top = re.search(r'述語 (\d+) 個', open(DOC + '/../site/build.py').read().split('PRED', 1)[1])[1]
    if int(top) != len(have): print(f'最初のページの述語の数がちがう: {top}（site/build.py）'); bad += 1
    print(f'述語 {len(have)} 個、説明あり {len(have & listed)}'); return bad

if __name__ == '__main__':
    a = sys.argv[1:]; fill = a[:1] == ['fill']; a = a[fill:]
    fs = [f for f in sorted(glob.glob(DOC + '/*.md') + glob.glob(DOC + '/../learn/*.md')) if not a or any(os.path.basename(f).startswith(x) for x in a)]
    r = sum(chapter(f, fill) for f in fs)
    if not a or '13' in a: r += names()
    sys.exit(r > 0)
