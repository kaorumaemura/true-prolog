# 1 プログラムをあつかう

Prolog では、式もプログラムも、ただの項です。データと同じように、分けて、組み立てられます。

## 項を分ける
```
?- X = suki(taro, ramen), functor(X, N, K).
X = suki(taro,ramen),
N = suki,
K = 2.
?- arg(2, suki(taro, ramen), A).
A = ramen.
?- suki(taro, ramen) =.. L.
L = [suki,taro,ramen].
?- G =.. [atom_length, prolog, N], call(G).
G = atom_length(prolog,6),
N = 6.
```

`=..` は、項とリストを行き来します。最後の例では、リストからゴールを作って動かしました。

## 式を微分する
`1 + 2` が計算されずに残るのは、不便ではなく、強みです。式のまま変形できます。

```prolog
bibun(X, X, 1) :- !.
bibun(C, _, 0) :- atomic(C), !.
bibun(A + B, X, DA + DB) :- bibun(A, X, DA), bibun(B, X, DB).
bibun(A * B, X, A * DB + DA * B) :- bibun(A, X, DA), bibun(B, X, DB).
bibun(A ^ N, X, N * A ^ M * DA) :- integer(N), M is N - 1, bibun(A, X, DA).
```

```
?- bibun(x^2 + 3*x, x, D).
D = 2*x^1*1+(3*1+0*x).
```

正しいですが、読みにくい式です。簡単にする規則も書きます。中を先に簡単にしてから、外を見ます。

```prolog
kantan(E, E) :- atomic(E), !.
kantan(E, R) :-
    E =.. [Op, A0, B0],
    kantan(A0, A), kantan(B0, B),
    (   matomeru(Op, A, B, R) -> true
    ;   R =.. [Op, A, B]
    ).

matomeru(Op, A, B, R) :- number(A), number(B), E =.. [Op, A, B], R is E.
matomeru(+, 0, B, B).
matomeru(+, A, 0, A).
matomeru(*, 0, _, 0).
matomeru(*, _, 0, 0).
matomeru(*, 1, B, B).
matomeru(*, A, 1, A).
matomeru(^, A, 1, A).
```

```
?- bibun(x^2 + 3*x, x, _D), kantan(_D, E).
E = 2*x+3.
```

## Prolog で Prolog を動かす
`clause(頭, 体)` で、規則の中身を取り出せます。これを使うと、Prolog を動かすプログラムが 3 行で書けます。自分を自分で動かすので、**メタインタプリタ**といいます。

ここでは、答えといっしょに「なぜそう言えるか」も返します。

```prolog
:- dynamic oya/2, senzo/2.
oya(ichiro, taro).
oya(taro, hana).
senzo(X, Y) :- oya(X, Y).
senzo(X, Y) :- oya(X, Z), senzo(Z, Y).

naze(true, kotae) :- !.
naze((A, B), (P, Q)) :- !, naze(A, P), naze(B, Q).
naze(G, riyuu(G, P)) :- clause(G, B), naze(B, P).
```

理由の木を、字下げして書く部分です。

```prolog
kaku(kotae, _).
kaku((A, B), N) :- kaku(A, N), kaku(B, N).
kaku(riyuu(G, P), N) :- format("~*c~w~n", [N, 0' , G]), M is N + 3, kaku(P, M).
```

```
?- naze(senzo(ichiro, hana), _R), kaku(_R, 0).
senzo(ichiro,hana)
   oya(ichiro,taro)
   senzo(taro,hana)
      oya(taro,hana)
true
```

「一郎は花の先祖。なぜなら、一郎は太郎の親で、太郎は花の先祖だから」と読めます。3 行を少し変えるだけで、深さの上限を付けたり、確かさを計算したりできます。

## 練習
`naze` をもとに、規則を使った回数を数える `kaisu(G, N)` を書いてください。

:::
```prolog
kaisu(true, 0) :- !.
kaisu((A, B), N) :- !, kaisu(A, X), kaisu(B, Y), N is X + Y.
kaisu(G, N) :- clause(G, B), kaisu(B, M), N is M + 1.
```

```
?- kaisu(senzo(ichiro, hana), N).
N = 4
```
:::
