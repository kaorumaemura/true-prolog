"""質問の画面にキーを送り、小さな端末のまねで画面を作って書き出す"""
import fcntl, os, pty, re, select, struct, sys, termios, time, unicodedata
from concurrent.futures import ThreadPoolExecutor
UP, DOWN, RIGHT, LEFT, HOME, END, DEL = ('\033[' + x for x in ('A', 'B', 'C', 'D', 'H', 'F', '3~'))

class Term:
    def __init__(s, w): s.w = w; s.g = [[' '] * w]; s.r = s.c = 0; s.bad = []
    def wide(s, ch): return 2 if unicodedata.east_asian_width(ch) in 'WF' else 1
    def feed(s, t):
        i = 0
        while i < len(t):
            m = re.compile(r'\033\[(\d*)[\d;]*([A-Za-z])').match(t, i)
            if m:
                n = int(m[1] or 1); i = m.end()
                if m[2] == 'm': pass
                elif m[2] == 'A': s.r = max(0, s.r - n)
                elif m[2] == 'C': s.c = min(s.w - 1, s.c + n)
                elif m[2] == 'J' and m[1] == '2': s.g = [[' '] * s.w]; s.r = s.c = 0
                elif m[2] == 'J': s.g[s.r][s.c:] = [' '] * (s.w - s.c); del s.g[s.r + 1:]
                elif m[2] == 'H': s.r = s.c = 0
                else: s.bad.append(m[0])
                continue
            ch = t[i]; i += 1
            if ch == '\r': s.c = 0
            elif ch == '\n': s.down()
            elif ch < ' ': s.bad.append(repr(ch))
            else:
                k = s.wide(ch)
                if s.c + k > s.w: s.c = 0; s.down()
                s.g[s.r][s.c] = ch
                if k == 2: s.g[s.r][s.c + 1] = ''
                s.c += k	# c == w: つぎの字で折り返す
    def down(s):
        s.r += 1
        if s.r == len(s.g): s.g.append([' '] * s.w)
    def text(s): return '\n'.join(''.join(l).rstrip() for l in s.g).rstrip() + (''.join('\n変な字 ' + b for b in s.bad))

def play(keys, w=60, args=()):
    pid, fd = pty.fork()
    if pid == 0:
        fcntl.ioctl(0, termios.TIOCSWINSZ, struct.pack('HHHH', 24, w, 0, 0))
        os.environ.update(TERM='xterm', LC_ALL='C.UTF-8'); os.execv('../tpl', ['../tpl', '-q', *args])
    out = b''; end = time.time() + 20
    def quiet(first):
        nonlocal out
        t = 5 if first else .15
        while time.time() < end and select.select([fd], [], [], t)[0]:
            try: d = os.read(fd, 65536)
            except OSError: return
            if not d: return
            out += d; t = .15
    quiet(True)
    for k in keys: os.write(fd, k.encode()); quiet(k.endswith(('\n', '\x04')))
    try: os.kill(pid, 9)
    except OSError: pass
    os.waitpid(pid, 0); os.close(fd); t = Term(w); t.feed(out.decode('utf8', 'replace')); return t.text()

L = 'X = [aaaa,bbbb,cccc,dddd,eeee].'
T = [
 ('前の質問', ['X = 1.\n', 'Y = 2.\n', UP + UP, '\n', UP, '\n']),
 ('下でもどる', ['X = 1.\n', 'Y = 2.\n', 'Z = 3', UP + UP + DOWN + DOWN, '.\n']),
 ('いちばん上と下でとまる', ['X = 1.\n', UP + UP + UP + DOWN + DOWN + DOWN, 'X = 5.\n']),
 ('とちゅうを直す', ['X = 10+3.\n', UP + LEFT + LEFT + '\x7f' + '-', '\n']),
 ('Home End Delete', ['= 1.', HOME, 'XX' + LEFT + DEL, END + '\x7f' + '23.', '\n']),
 ('Ctrl-A E K U W', ['foo bar\x01\x0b' + 'X = aa bb\x17' + 'cc.\n', 'abc\x15' + 'Y = 1.\n']),
 ('語ごと', ['X = f(abc, def).' + '\033[1;5D\033[1;5D' + 'z' + '\033[1;5C' + 'y', '\n']),
 ('漢字', ["X = '沖縄の海'.", LEFT * 4 + '\x7f' + 'で', '\n', UP, '\n']),
 ('折り返し', [L, '\n', UP, HOME + RIGHT * 5 + 'zz,', END + '\x7f' + ' .', '\n'], 20),
 ('折り返しと漢字', ["X = 'あいうえおかきくけこさしすせそ'.", LEFT * 6 + 'a', HOME, 'A', '\n'], 19),
 ('ちょうど端', ['X = 123456.', LEFT, RIGHT, '\n', 'X = 1234567.\n', UP + LEFT + '\x7f' * 3, '\n'], 14),
 ('2 行の質問', ['X = f(1,\n', '2).\n', UP, '\n']),
 ('2 行にわたる引用', ["X = 'a\\\n", "b'.\n", UP + UP, '\x15\x04']),
 ('構文エラーのあと', ['X = = 1.\n', UP + LEFT * 5 + DEL, '\n']),
 ('同じ質問は 1 回', ['X = 1.\n', 'Y = 2.\n', 'Y = 2.\n', UP + UP, '\n']),
 ('; は履歴に入らない', ['member(X,[a,b,c]).\n', ';\n', '\n', UP, '\n']),
 ('Ctrl-C', ['foo(', '\x03', 'X = 1.\n', 'Y = f(\n', '2', '\x03', 'Y = 3.\n']),
 ('動いているときの Ctrl-C', ['repeat, fail.\n', '\x03', 'X = 1.\n']),
 ('Ctrl-D', ['ab\x01\x04\x04X = 1.\n', '\x04']),
 ('read と名前の印', ["write('名前: '), read(X).\n", 'abc.', HOME + 'x', '\n', UP, '\x15']),
 ('[user]', ['[user].\n', 'p(1).\n', 'p(3).' + LEFT * 3 + '\x7f' + '(', '\n', '\x04', 'p(X).\n', ';\n']),
 ('まとめて貼る', ['X = 1.\nY = 2.\nmember(Z,[1,2]).\n;\n']),
 ('知らないキー', ['X\033[15~\033[1;2P\033OP\t = 1.\n']),
 ('色つきの印', ["ansi_format([fg(red)],'N: ',[]), read(X).\n", 'ab.', HOME + 'x', '\n']),
 ('端で折り返す印', ["write('漢字漢字漢: '), read(X).\n", 'abc.', HOME + 'x', '\n'], 9),
 ('trace', ['[user].\n', 'f(X) :- g(X), X > 1.\ng(1).\ng(2).\n', '\x04', 'trace, f(X).\n'] + ['\n'] * 10 + ['g(5).\n', '\n', '\n', '\n', 'notrace.\n', 'g(X).\n', '\n']),
 ('trace の s l n a h', ['[user].\n', 'f(X) :- g(X), X > 1.\ng(1).\ng(2).\n', '\x04', 'trace.\n', 'f(X).\n', '\n', 's\n', 's\n', 'l\n', 'f(X).\n', 'a\n', 'f(X).\n', 'x\n', 'n\n', 'f(X).\n']),
 ('trace の r f', ['[user].\n', 'g(1).\ng(2).\n', '\x04', 'trace.\n', 'g(X).\n', '\n', 'r\n', '\n', ';\n', '\n', 'f\n', '\n', 'g(7).\n', 'f\n', 'r\n', '\n', '\n']),
 ('spy', ['[user].\n', 'f(X) :- g(X), X > 1.\ng(1).\ng(2).\n', '\x04', 'spy(g/1).\n', 'f(X).\n', 'l\n', 'l\n', 'l\n', 'l\n', 'nospy(g).\n', 'f(X).\n', 'nospyall.\n', 'spy(nai).\n']),
 ('Ctrl-L', ['X = 1.\n', 'Y = 2\x0c', '.\n']),
]
if __name__ == '__main__':
    pick = sys.argv[1:]; ts = [t for t in T if not pick or t[0] in pick]
    with ThreadPoolExecutor(6) as ex:
        for t, r in zip(ts, ex.map(lambda t: play(*t[1:]), ts)): print(f'== {t[0]}\n{r}')
