# 3 さがし方とカット

答えの順番も、速さも、Prolog のさがし方で決まります。

## Prolog のさがし方
決まりは 2 つだけです。

- 規則は**上から下へ**ためす
- 1 つの規則の中は**左から右へ**進む

失敗したら、いちばん近い「ほかの選び方が残っているところ」へもどります。もどるとき、そこから先で決めた変数は、決まる前にもどります。

```prolog
fuku(shiro).
fuku(kuro).
kutsu(cha).
kutsu(kuro).
```

```
?- fuku(F), kutsu(K).
F = shiro,
K = cha ;
F = shiro,
K = kuro ;
F = kuro,
K = cha ;
F = kuro,
K = kuro.
```

右にある `kutsu` から先に変わります。近い方からもどるからです。

## カット `!`
`!` を通ると、その規則に入ってからの**ほかの選び方を捨てます**。同じ述語の、下にある規則も捨てます。

```prolog
hantei(T, gokaku)   :- T >= 80, !.
hantei(T, oshii)    :- T >= 60, !.
hantei(_, fugokaku).
```

```
?- hantei(90, X).
X = gokaku.
?- hantei(65, X).
X = oshii.
```

90 点なら 1 行目で決まり、下は見ません。

## カットの落とし穴
答えを先に入れて聞くと、まちがった答えが出ます。

```
?- hantei(90, fugokaku).
true.
```

`gokaku` と `fugokaku` は合わないので、1 行目の `!` に着く前に失敗し、3 行目まで落ちました。条件で分けるなら、つぎの書き方が安全です。

## もし〜なら
`(条件 -> そのとき ; ちがうとき)` です。

```prolog
hantei2(T, K) :-
    (   T >= 80 -> K = gokaku
    ;   T >= 60 -> K = oshii
    ;   K = fugokaku
    ).
```

```
?- hantei2(90, fugokaku).
false.
?- hantei2(65, X).
X = oshii.
```

## 成り立たない `\+`
`\+ G` は「G が成り立たない」です。

```prolog
suki(taro, ramen).
suki(hanako, soba).
hito(taro).
hito(hanako).
hito(ken).
```

```
?- hito(X), \+ suki(X, _).
X = ken.
?- \+ suki(X, _), hito(X).
false.
```

順番を変えただけで、答えが変わりました。X が決まる前に `\+` を呼ぶと、「好きなものがある人は**だれもいない**」という意味になるからです。`\+` の中の変数は、**先に決めておく**のが決まりです。

## 練習
`ookii(X, Y, M)`（大きい方が M）を、答えを先に入れて聞いても正しいように書いてください。

:::
```prolog
ookii(X, Y, M) :- ( X >= Y -> M = X ; M = Y ).
```

```
?- ookii(3, 7, M).
M = 7.
?- ookii(7, 3, 3).
false.
```
:::
