#!/usr/bin/env python3
"""ホームページを作る: doc/*.md と site/ から docs/ へ。  python3 site/build.py
入り口の画面は、作るときに本物の tpl を動かして記録する。速さの数は site/bench.json。"""
import html, json, os, re, shutil, sys
from pathlib import Path
R = Path(__file__).resolve().parent.parent; OUT = R / 'docs'
sys.path.insert(0, str(R / 'doc')); sys.dont_write_bytecode = True
from check import screen
REPO = 'https://github.com/kaorumaemura/true-prolog'
E = html.escape

def inline(s, base=''):
    out = []
    for p in re.split(r'(`[^`]+`)', s):
        if len(p) > 1 and p[0] == p[-1] == '`': out.append('<code>' + E(p[1:-1].replace('\\|', '|')) + '</code>')
        else: out.append(p if '\0' in p else E(p, quote=False))
    t = ''.join(out)
    t = re.sub(r'\*\*(.+?)\*\*', r'<strong>\1</strong>', t)
    def link(m):
        u = m[2].replace('../bench/README.md', 'bench.html').replace('README.md', 'manual.html').replace('.md', '.html')
        return f'<a href="{u}">{m[1]}</a>'
    return re.sub(r'\[([^\]\[]+)\]\(([^)]+)\)', link, t)

def cells(l):
    return [c.strip() for c in re.split(r'(?<!\\)\|', l.strip().strip('|') if not l.rstrip().endswith('\\|') else l.strip()[1:])]

def gamen(s):
    o = []
    for l in s.rstrip('\n').split('\n'):
        if l.startswith(('?- ', '|: ')): o.append('<b>' + E(l, quote=False) + '</b>')
        else: o.append(E(l, quote=False))
    return '\n'.join(o)

def md(text):
    L = text.split('\n'); o = []; i = 0; n = 0
    while i < len(L):
        l = L[i]
        if l.startswith('```'):
            j = i + 1
            while not L[j].startswith('```'): j += 1
            s = '\n'.join(L[i + 1:j]); g = l == '```' and re.search(r'^\?- ', s, re.M)
            o.append(f'<pre class="gamen" tabindex="0">{gamen(s)}</pre>' if g else f'<pre tabindex="0"><code>{E(s, quote=False)}</code></pre>'); i = j + 1; continue
        if l.startswith('|'):
            j = i
            while j < len(L) and L[j].startswith('|'): j += 1
            rows = [cells(x) for x in L[i:j]]
            o.append('<div class="scroll"><table><thead><tr>' + ''.join(f'<th scope="col">{inline(c)}</th>' for c in rows[0]) + '</tr></thead><tbody>'
                     + '\n'.join('<tr>' + ''.join(f'<td>{inline(c)}</td>' for c in r) + '</tr>' for r in rows[2:]) + '</tbody></table></div>'); i = j; continue
        m = re.match(r'(#{1,3}) (.*)', l)
        if m: n += 1; k = len(m[1]); o.append(f'<h{k} id="s{n}">{inline(m[2])}</h{k}>'); i += 1; continue
        if l.startswith('- '):
            j = i; o.append('<ul>')
            while j < len(L) and L[j].startswith('- '): o.append(f'<li>{inline(L[j][2:])}</li>'); j += 1
            o.append('</ul>'); i = j; continue
        if l.strip():
            j = i; p = []
            while j < len(L) and L[j].strip() and not re.match(r'```|\||#|- ', L[j]): p.append(L[j]); j += 1
            o.append('<p>' + inline(''.join(p)) + '</p>'); i = j; continue
        i += 1
    return '\n'.join(o)

def page(name, title, desc, body, cur):
    nav = ''.join(f'<a href="{u}"{" aria-current=page" if u == cur else ""}>{t}</a>' for u, t in [('manual.html', '説明書'), ('13-ichiran.html', '述語の一覧'), ('bench.html', '速さ')])
    (OUT / name).write_text(f'''<!DOCTYPE html>
<html lang="ja"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{E(title)}</title><meta name="description" content="{E(desc)}"><meta name="color-scheme" content="light dark">
<link rel="icon" href="icon.svg" type="image/svg+xml"><link rel="stylesheet" href="style.css"></head>
<body><a class="skip" href="#main">本文へ</a>
<header class="top"><div class="wrap"><a class="name" href="index.html">true-prolog</a>{nav}<a href="{REPO}">GitHub</a></div></header>
<main id="main">{body}</main>
<footer><div class="wrap"><p>true-prolog 0.1　MIT ライセンス　<a href="{REPO}">ソースコード</a></p><p>作った人: kaorumaemura。プログラムと説明書は、AI の Claude Code といっしょに作りました。</p></div></footer>
<script src="app.js"></script></body></html>
''')

B = json.loads((R / 'site/bench.json').read_text())
NAME = dict(nrev='リストの逆順', tak='入れ子の再帰', fib='足し算と再帰', queens='クイーンの配置', qsort='並べかえ', deriv='式の微分', zebra='条件のパズル', prime='素数', assert_='節を足す・消す', atoms='アトム作り', findall='答えを集める', crypt='覆面算', count='数えるだけ', poly='多項式')
MAIN = [k for k in B if NAME.get(k) or k == 'assert']
label = lambda k: NAME.get(k) or NAME[k + '_']

def chart():
    o = []
    for k in MAIN:
        d = B[k]; pts = ''; near = abs(d['swi'] - d['ciao']) / d['tpl'] < .12   # 重なるときは上下にずらす
        for s, n in (('swi', 'SWI-Prolog'), ('ciao', 'Ciao')):
            x = d[s] / d['tpl']; assert 0 < x < 6
            pts += f'<button type="button" class="pt{" r" if x > 4.5 else ""}" style="left:{x / 6 * 100:.2f}%{(";top:28%" if s == "swi" else ";top:72%") if near else ""}" aria-label="{label(k)} {n} {x:.1f} 倍"><span class="mk {s}"></span><span class="tip">{n}: {x:.1f} 倍（{d[s]:.0f} ミリ秒）</span></button>'
        o.append(f'<div class="lab">{label(k)}<small>{k}</small></div><div class="row">{pts}</div>')
    ax = ''.join(f'<span style="left:{i / 6 * 100:.2f}%">{i}{" 倍" if i else ""}</span>' for i in range(7))
    return f'''<figure><figcaption>かかった時間は、true-prolog の何倍か</figcaption>
<p class="note">点線（1 倍）が true-prolog。右にあるほど、時間がかかっています。</p>
<ul class="legend"><li><span class="one"></span>true-prolog（1 倍）</li><li><span class="mk swi"></span>SWI-Prolog 9.2.9（-O）</li><li><span class="mk ciao"></span>Ciao 1.26.0</li></ul>
<div class="plot">{''.join(o)}<div class="axis">{ax}</div></div></figure>'''

def table(keys, names, dig):
    f = lambda v: f'{v:.{dig}f}' if dig < 9 else (f'{v:.2f}' if v < 1 else f'{v:.1f}' if v < 20 else f'{v:.0f}')
    return '<div class="scroll num"><table><thead><tr><th scope="col">問題</th><th scope="col">true-prolog</th><th scope="col">SWI-Prolog</th><th scope="col">Ciao</th></tr></thead><tbody>' + ''.join(
        f'<tr><td>{n}</td>' + ''.join(f'<td>{f(B[k][s])}</td>' for s in ('tpl', 'swi', 'ciao')) + '</tr>' for k, n in zip(keys, names)) + '</tbody></table></div>'

def rec(q, prog=''):
    import tempfile
    with tempfile.TemporaryDirectory() as d:
        fs = []
        if prog: Path(d, 'rei.pl').write_text(prog); fs = ['rei.pl']
        s = screen(q, fs, d).rstrip('\n')
    assert '[timeout]' not in s and 'Error' not in s, s
    return s.split(' ;\n')

def main():
    if OUT.exists():
        for f in OUT.iterdir():
            if f.suffix in ('.html', '.css', '.js', '.svg'): f.unlink()
    OUT.mkdir(exist_ok=True); (OUT / '.nojekyll').write_text('')
    for f in ('style.css', 'app.js', 'icon.svg'): shutil.copy(R / 'site' / f, OUT / f)
    K = [dict(name='リストを分ける', note='', parts=rec('?- append(X, Y, [a,b,c]).\n ;\n ;\n ;\n')),
         dict(name='式を逆から解く', note='', parts=rec('?- X*Y #= 12, [X,Y] ins 2..6,\n   label([X,Y]).\n ;\n ;\n ;\n ;\n', ':- use_module(library(clpfd)).\n')),
         dict(name='正確に計算する', note='整数は何けたでも、分数は分数のまま計算します。', parts=rec('?- X is 2 ** 150.\n?- X is 1r3 + 1r6.\n?- X is 0.1 + 0.2, Y is 1r10 + 2r10.\n'))]
    tabs = ''.join(f'<button type="button" role="tab" aria-selected="{str(i == 0).lower()}">{k["name"]}</button>' for i, k in enumerate(K))
    pred = re.search(r'述語 (\d+) 個', os.environ.get('PRED', '述語 886 個'))[1]
    feat = [('規格に合わせる', 'ISO の規格（13211-1）が土台です。<code>--iso</code> で、規格にない書き方を止められます。', '12-kimari'),
            ('大きい整数と分数', '整数に上限はありません。<code>1r3</code> は 3 分の 1 のまま計算します。', '04-keisan'),
            ('整数の制約', '決まりを書けば、合う値をさがします。数独も短く書けます。', '10-seiyaku'),
            ('止まらない書き方も止まる', '<code>:- table</code> を付けると、前の答えをおぼえて使います。', '06-oboeru'),
            ('文を読む', '文字や言葉の並びを、規則（DCG）で読みとります。', '09-dcg'),
            ('スクリプトになる', '<code>#!</code> を書けば、コマンドのように動かせます。', '02-program')]
    page('index.html', 'true-prolog — C で書いた Prolog', 'C で書いた、速くて正確な Prolog 処理系。日本語の説明書つき。', f'''
<div class="wrap hero"><div><h1>答えを、正しく、<br>はやく。</h1>
<p>true-prolog は、C で書いた新しい Prolog 処理系です。ISO の規格に合わせ、規格にないものは SWI-Prolog に合わせています。</p>
<div class="go"><a class="btn main" href="#hajimeru">使ってみる</a><a class="btn" href="manual.html">説明書を読む</a></div></div>
<div class="term"><div class="tabs" role="tablist" aria-label="例" hidden>{tabs}</div>
<pre tabindex="0" aria-live="polite">{gamen(' ;\n'.join(K[0]['parts']))}</pre>
<div class="press" hidden><button type="button">;</button><span></span></div></div></div>
<script type="application/json" id="kiroku">{json.dumps(K, ensure_ascii=False).replace('<', chr(92) + 'u003c')}</script>
<div class="wrap">
<section><h2>できること</h2><dl class="feat">{''.join(f'<div><dt><a href="{u}.html">{t}</a></dt><dd>{d}</dd></div>' for t, d, u in feat)}</dl>
<p>使える述語は {pred} 個。<a href="13-ichiran.html">一覧</a>に、全部の説明があります。</p></section>
<section><h2>速さ</h2><p class="lead">14 の問題を、同じパソコンで 3 つの処理系に解かせました。</p>{chart()}
<p><a href="bench.html">測り方と、くわしい数を見る</a></p></section>
<section id="hajimeru"><h2>使ってみる</h2><p class="lead">64 ビットの Linux で動きます。パソコンと、ラズパイ 5 で確かめています。</p>
<pre tabindex="0"><code>sudo apt install git gcc make libgmp-dev
git clone {REPO}.git
cd true-prolog
make
./tpl</code></pre>
<p><code>?- </code> が出たら、質問を書いて <code>.</code> と Enter を押します。終わるときは <code>halt.</code> です。つづきは <a href="01-hajimeru.html">説明書の 1 章</a>へ。</p></section>
<section><h2>まだないもの</h2><p class="lead">版は 0.1 です。スレッド、辞書（dict）、1 歩ずつ動かす <code>trace</code>、http や json のライブラリはまだありません。<a href="12-kimari.html">12 章</a>に、SWI-Prolog とのちがいといっしょに書いています。</p></section></div>''', 'index.html')

    ch = sorted((R / 'doc').glob('[0-9]*.md')); T = {f: f.read_text().split('\n')[0][2:] for f in ch}
    def side(cur): return '<nav aria-label="章"><ol>' + f'<li><a href="manual.html"{" aria-current=page" if cur == "manual" else ""}>もくじ</a></li>' + ''.join(f'<li><a href="{f.stem}.html"{" aria-current=page" if f.stem == cur else ""}>{inline(T[f])}</a></li>' for f in ch) + '</ol></nav>'
    top = re.sub(r'\n- 黒い画面の例は.*', '\n- 黒い画面の例は、全部この処理系で動かして確かめています', (R / 'doc/README.md').read_text())
    page('manual.html', '説明書 — true-prolog', 'true-prolog の使い方。全 13 章。', f'<div class="wrap man">{side("manual")}<article>{md(top)}</article></div>', 'manual.html')
    for i, f in enumerate(ch):
        t = md(f.read_text())
        if f.stem.startswith('13'): t = t.replace('</h1>', '</h1><div class="find" hidden><label for="sagasu">述語か意味でさがす</label><input id="sagasu" type="search" autocomplete="off" placeholder="append"><p class="note" id="kazu" role="status"></p></div>', 1)
        a = f'<a href="{ch[i - 1].stem}.html">← {inline(T[ch[i - 1]])}</a>' if i else '<a href="manual.html">← もくじ</a>'
        b = f'<a href="{ch[i + 1].stem}.html">{inline(T[ch[i + 1]])} →</a>' if i + 1 < len(ch) else '<a href="manual.html">もくじ</a>'
        page(f.stem + '.html', re.sub('`', '', T[f]) + ' — true-prolog の説明書', 'true-prolog の説明書 ' + re.sub('`', '', T[f]), f'<div class="wrap man">{side(f.stem)}<article>{t}<div class="next">{a}{b}</div></article></div>', f.stem + '.html' if i == 12 else 'manual.html')

    page('bench.html', '速さ — true-prolog', 'true-prolog と SWI-Prolog・Ciao の速さのくらべ。', f'''<div class="wrap bench" style="padding-top:40px"><article><h1>速さ</h1>
<p class="lead">小さい問題を何回もくり返して、かかった時間をくらべました。</p>{chart()}
<h2 style="margin-top:2.4em">ミリ秒の表</h2><p>小さいほど速いです。</p>{table(MAIN, [label(k) + f' <code>{k}</code>' for k in MAIN], 0)}
<h2 style="margin-top:2.4em">数独</h2><p>1 問を解いて、ほかに答えがないことまで調べる時間（ミリ秒）です。ライブラリは使わず、3 つとも同じプログラムです。</p>{table(['easy', 'hard2010', 'hard2012', 'clues17'], ['やさしい問題', 'むずかしい問題（2010 年）', 'むずかしい問題（2012 年）', '数字が 17 個だけの問題'], 9)}
<h2 style="margin-top:2.4em">いつも速いわけではない</h2><p>大きい数のかけ算をくり返す階乗では、Ciao の方が速いことがあります。</p>
<div class="scroll num"><table><thead><tr><th scope="col">階乗（ミリ秒）</th><th scope="col">true-prolog</th><th scope="col">SWI-Prolog</th><th scope="col">Ciao</th></tr></thead><tbody>
<tr><td>1 万の階乗（ふつうの再帰）</td><td>15</td><td>46</td><td>7</td></tr><tr><td>3 万の階乗（ふつうの再帰）</td><td>149</td><td>476</td><td>99</td></tr><tr><td>10 万の階乗（半分ずつ分ける）</td><td>15</td><td>30</td><td>543</td></tr></tbody></table></div>
<h2 style="margin-top:2.4em">測り方</h2><ul><li>2026 年 12 月 28 日、AMD Ryzen 5 5500GT、MX Linux（Debian 13）</li><li>3 つを順番に 3 回ずつ動かして、それぞれいちばん速い時間をとりました（階乗は別に測った記録です）</li><li>SWI-Prolog 9.2.9 は <code>-O</code> を付けました。Ciao 1.26.0 は <code>ciaoc</code> でコンパイルしました</li><li>問題は作者が選びました。ほかの問題では、ちがう結果になることがあります</li></ul>
<p>プログラムは <a href="{REPO}/tree/main/bench">bench フォルダ</a>にあります。</p>
<pre tabindex="0"><code>./tpl -q bench/bench.pl -g all -t halt
swipl --traditional -O -q -g all -t halt bench/bench.pl</code></pre></article></div>''', 'bench.html')
    # 切れたリンクがないか
    bad = 0
    for f in OUT.glob('*.html'):
        for u in re.findall(r'(?:href|src)="([^"#:]+)"', f.read_text()):
            if not (OUT / u).exists(): print('切れたリンク', f.name, u); bad += 1
    print(len(list(OUT.glob('*.html'))), 'ページ'); return bad
if __name__ == '__main__': sys.exit(main() > 0)
