# 6 おぼえる

## 足す・消す（`assertz`・`retract`）
```prolog
:- dynamic zaiko/2.

zaiko(ringo, 3).
zaiko(mikan, 5).

hetta(N) :- retract(zaiko(N, K)), K1 is K - 1, assertz(zaiko(N, K1)).
```

```
?- hetta(ringo), zaiko(ringo, X).
X = 2.
?- hetta(ringo), findall(N-K, zaiko(N, K), L).
L = [mikan-5,ringo-1].
?- retractall(zaiko(_, _)), zaiko(X, Y).
false.
?- nai(1).
Error: nai/1: Unknown procedure nai/1
```

| 述語 | 動き |
|---|---|
| `assertz/1`・`asserta/1` | 最後・最初に足す |
| `retract/1` | 合うものを 1 つ消す |
| `retractall/1` | 合うものを全部消す。なくても成功する |
| `abolish/1` | 述語ごと消す |

- ファイルに書いた述語をあとで変えるときは、`:- dynamic` を書きます。書かないと、変えるときにエラーになります
- くり返しの途中で足したり消したりしても、そのくり返しは**始めたときの中身**で進みます

```prolog
kotei(1).
```

```
?- assertz(kotei(2)).
Error: assertz/1: No permission to modify static_procedure `kotei/1'
```

## 引くのが速い形
| 書き方 | 速さ |
|---|---|
| 第 1 引数が決まっている（`zaiko(ringo, X)`） | たくさんあっても速い |
| 第 1 引数がリストや構造（`m([1,2], X)`）で決まっている | 速い。同じ形が 8 個以上あり、中に変数がないとき |
| 第 1 引数が変数（`zaiko(X, 3)`） | 上から順に見る |

よくさがす値を**第 1 引数**に置くのがこつです。

## グローバル変数
```
?- nb_setval(kaisu, 10), nb_getval(kaisu, X).
X = 10.
?- b_setval(v, 1), b_getval(v, X).
X = 1.
```

| 述語 | 後もどりしたとき |
|---|---|
| `nb_setval/2` | そのまま残る |
| `b_setval/2` | もとにもどる |

## 前の答えをおぼえる（tabling）
`:- table` を付けると、一度出した答えをおぼえて使いまわします。同じ計算をくり返すプログラムが速くなり、**ふつうなら止まらない書き方**でも止まります。

```prolog
:- table fib/2.
fib(0, 0).
fib(1, 1).
fib(N, F) :- N > 1, A is N-1, B is N-2, fib(A, X), fib(B, Y), F is X + Y.

:- table michi/2.
michi(X, Y) :- michi(X, Z), sen(Z, Y).
michi(X, Y) :- sen(X, Y).
sen(a, b).
sen(b, c).
sen(c, a).
```

```
?- fib(200, F).
F = 280571172992510140037611932413038677189525.
?- findall(Y, michi(a, Y), L0), sort(L0, L).
L0 = [b,c,a],
L = [a,b,c].
```

いちばん短い道のように、よい答えだけ残すこともできます。

```prolog
:- table tooi(_, _, min).
tooi(X, Y, D) :- kyori(X, Y, D).
tooi(X, Y, D) :- tooi(X, Z, A), kyori(Z, Y, B), D is A + B.
kyori(a, b, 1).
kyori(b, c, 1).
kyori(a, c, 5).
```

```
?- tooi(a, c, D).
D = 2.
```

おぼえた答えを消すのは `abolish_all_tables/0` です。
