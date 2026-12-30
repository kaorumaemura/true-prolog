#!/usr/bin/env python3
"""library(complex) の答えを Python の複素数とくらべる（ランダム）。  python3 tests/complex.py [個数]"""
import cmath, os, random, re, subprocess, sys
n = int(sys.argv[1]) if len(sys.argv) > 1 else 5000; random.seed(7)
def leaf():
    r = random.random()
    return 'i' if r < .3 else str(random.randint(1, 9)) if r < .7 else repr(round(random.uniform(.1, 5), 2))
def ex(d):
    if d == 0: return leaf()
    k = random.random()
    if k < .55: return f'({ex(d-1)}{random.choice("+-*/")}{ex(d-1)})'
    if k < .65: return f'({ex(d-1)}^({random.randint(-3, 4)}))'
    if k < .72: return f'({ex(d-1)}^({ex(0)}))'
    return f'{random.choice(["sqrt", "exp", "log", "sin", "cos", "conj", "abs", "arg", "re", "im"])}({ex(d-1)})'
def cl(z):  # -0.0 を 0.0 に（負の数の角度はいつも pi）
    z = complex(z); return complex(z.real + 0.0, z.imag if z.imag else 0.0)
def arg(z):
    if z == 0: raise ValueError
    return cmath.phase(cl(z))
class N(complex):  # ^ を累乗にした複素数
    pass
def op(f): return lambda a, b: N(f(cl(a), cl(b)))
def pw(a, b):
    a, b = cl(a), cl(b)
    if b.imag == 0 and b.real == int(b.real) and abs(b.real) < 99:
        z = 1
        for _ in range(abs(int(b.real))): z *= a
        return N(1 / z if b.real < 0 else z)
    if a == 0:
        if b.real > 0: return N(0)
        raise ValueError
    return N(cmath.exp(b * cmath.log(a)))
N.__add__, N.__sub__, N.__mul__, N.__truediv__, N.__pow__ = op(lambda a, b: a + b), op(lambda a, b: a - b), op(lambda a, b: a * b), op(lambda a, b: a / b), pw
F = dict(sqrt=lambda z: cmath.sqrt(cl(z)), exp=cmath.exp, log=lambda z: cmath.log(cl(z)), sin=cmath.sin, cos=cmath.cos, i=1j, conj=lambda z: complex(z).conjugate(),
         abs=abs, arg=arg, re=lambda z: complex(z).real, im=lambda z: complex(z).imag)
F = {k: (N(v) if k == 'i' else (lambda f: lambda z: N(f(z)))(v)) for k, v in F.items()}; F['N'] = N
E = [ex(random.randint(1, 3)) for _ in range(n)]
prog = ":- use_module(library(complex)).\ngo :- read(X), ( X == end_of_file -> true ; catch(( C := X, A := re(C), B := im(C), F is float(A), G is float(B), write(F/G) ),error(Q,_),( write(err), write(Q) )), nl, go ).\n"
f = '/tmp/tpl-complex-%d.pl' % os.getpid(); open(f, 'w').write(prog)
try: out = subprocess.run([os.path.dirname(os.path.abspath(__file__)) + '/../tpl', '-q', f, '-g', 'go', '-t', 'halt'], input=''.join(e + '.\n' for e in E), capture_output=True, text=True, timeout=60).stdout.split('\n')
finally: os.unlink(f)
bad = same = skip = 0
for e, o in zip(E, out):
    try: p = complex(eval(re.sub(r'(?<![\w.])\d+(\.\d+)?', r'N(\g<0>)', e).replace('^', '**'), F))
    except (ZeroDivisionError, ValueError, OverflowError): p = None
    m = re.match(r'(-?[\d.]+(?:e[-+]?\d+)?)/ ?(-?[\d.]+(?:e[-+]?\d+)?)$', o)
    z = complex(float(m[1]), float(m[2])) if m else None
    if p is None or z is None or abs(p) > 1e9 or abs(p) < 1e-9: skip += 1; (p is None) == (z is None) or print('片方だけエラー', e, p, o); continue
    if abs(p - z) <= 1e-7 * max(1, abs(p)): same += 1
    else: bad += 1; print('ちがう', e, p, o)
print(f'{len(E)} 個: 同じ {same}、ちがう {bad}、くらべない（エラー・とても大きい・ほとんど 0）{skip}')
sys.exit(bad > 0 or len(out) <= n - 1)
