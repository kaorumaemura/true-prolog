# 6 計画を立てる

ロボットに「コップを台所へ」と言ったとき、ロボットは手順を自分で考えなければなりません。手順を考えるプログラムを作ります。

## 行動を 3 つで書く
1 つの行動を、つぎの 3 つで表します。

| 部分 | 意味 |
|---|---|
| 条件 | する前に成り立っていること |
| 消える | したあと、成り立たなくなること |
| ふえる | したあと、成り立つこと |

世界の様子は、「成り立っていること」のリストです。書いていないことは、成り立っていないと考えます。

家には台所・ろうか・部屋があり、部屋のドアはしまっています。

```prolog
tsunagari(daidokoro, rouka, aki).
tsunagari(rouka, heya, doa).

michi(A, B, D) :- tsunagari(A, B, D).
michi(A, B, D) :- tsunagari(B, A, D).

%  koudou(名前, 条件, 消える, ふえる)
koudou(iku(A, B), [robo(A)|J], [robo(A)], [robo(B)]) :-
    michi(A, B, D),
    ( D == aki -> J = [] ; J = [aiteru(D)] ).
koudou(akeru(D), [robo(A), te(kara), shimaru(D)], [shimaru(D)], [aiteru(D)]) :-
    michi(A, _, D), D \== aki.
koudou(toru(X, A), [robo(A), te(kara), aru(X, A)], [te(kara), aru(X, A)], [te(X)]).
koudou(oku(X, A), [robo(A), te(X)], [te(X)], [te(kara), aru(X, A)]) :-
    member(X, [koppu, hon]).
```

ドアを開けるには、**手が空いている**ことが条件です。これが、あとで効いてきます。

## 計画をさがす
様子をいつも並べかえて（`sort`）持ちます。同じ様子が、いつも同じ形になるようにするためです。

```prolog
suru(S, N, T) :-
    koudou(N, J, Kie, Fue),
    naritatsu(J, S),
    subtract(S, Kie, S1),
    append(Fue, S1, S2),
    sort(S2, T).

naritatsu([], _).
naritatsu([F|L], S) :- member(F, S), naritatsu(L, S).

keikaku(S0, Mokuhyou, P) :-
    sort(S0, S),
    between(0, 12, N), length(P, N),
    susumu(P, S, Mokuhyou, [S]).

susumu([], S, G, _) :- naritatsu(G, S).
susumu([N|P], S, G, Mita) :-
    suru(S, N, T), \+ memberchk(T, Mita),
    susumu(P, T, G, [T|Mita]).
```

さがし方は、1 課の反復深化です。`between(0, 12, N)` で上限を決めたので、できないときは `false` で終わります。

```prolog
hajime([robo(daidokoro), te(kara), shimaru(doa),
        aru(koppu, heya), aru(hon, daidokoro)]).
```

```
?- hajime(_S), keikaku(_S, [aru(koppu, daidokoro)], P).
P = [iku(daidokoro,rouka),akeru(doa),iku(rouka,heya),toru(koppu,heya),iku(heya,rouka),iku(rouka,daidokoro),oku(koppu,daidokoro)]
?- hajime(_S), keikaku(_S, [aru(hon, heya)], P).
P = [iku(daidokoro,rouka),akeru(doa),iku(rouka,daidokoro),toru(hon,daidokoro),iku(daidokoro,rouka),iku(rouka,heya),oku(hon,heya)]
```

2 つ目をよく見てください。本を持ったままではドアを開けられないので、**先にドアを開けに行って**、本を取りにもどっています。だれも、そんな手順は教えていません。

## 目標を 2 つにする
```
?- hajime(_S), keikaku(_S, [aru(koppu, daidokoro), aru(hon, heya)], P).
P = [iku(daidokoro,rouka),akeru(doa),iku(rouka,heya),toru(koppu,heya),iku(heya,rouka),iku(rouka,daidokoro),oku(koppu,daidokoro),toru(hon,daidokoro),iku(daidokoro,rouka),iku(rouka,heya),oku(hon,heya)]
```

ドアを開けるのは 1 回だけで、コップを台所に置いたその手で、本を持って行きました。全部で 11 手です。別々に計画を立てると 7 手ずつ、合わせて 14 手でした。

目標を 1 つずつ順番に片づけるやり方は速いのですが、先に片づけたものを、あとの行動がこわすことがあります。ここでは、両方がいっしょに成り立つところをさがしたので、その心配がありません。

## できないことを確かめる
```
?- hajime(_S), keikaku(_S, [te(koppu), te(hon)], P).
false.
```

手は 1 つなので、できません。12 手までの計画を全部調べて、ないと分かりました。

## もっと速く
部屋や物がふえると、すぐに手に負えなくなります。よく使う工夫は、つぎのとおりです。

- **見積もりを使う**: 「まだ成り立っていない目標の数」を h として、2 課の A* にわたす
- **うしろから考える**: 目標をふやせる行動だけをさがす
- **大きくまとめる**: 「物を運ぶ」を 1 つの行動として計画し、あとで細かくする

どの場合も、行動の書き方は変えなくてすみます。問題とさがし方を分けておいたからです。

## 練習
ロボットが最後に台所へもどり、ドアもしめるようにしたいと思います。足りない行動を書いてください。

:::
しめる行動がありません。`akeru` と、消えるもの・ふえるものを逆にします。

```text
koudou(shimeru(D), [robo(A), te(kara), aiteru(D)], [aiteru(D)], [shimaru(D)]) :-
    michi(A, _, D), D \== aki.
```

目標は `[aru(koppu, daidokoro), robo(daidokoro), shimaru(doa)]` です。ドアをしめるには手を空けなければならないので、コップを台所に置いてから、もう一度ろうかへしめに行く計画（10 手）になります。
:::
