# 9 回路をしらべる

電子回路は、「入力と出力の関係」です。関係を書くのは Prolog の得意なことなので、同じ回路図から、計算も、逆算も、故障さがしもできます。

## 部品を書く
```prolog
%  buhin(種類, 入力 1, 入力 2, 出力)
buhin(and, 0, 0, 0).  buhin(and, 0, 1, 0).  buhin(and, 1, 0, 0).  buhin(and, 1, 1, 1).
buhin(or,  0, 0, 0).  buhin(or,  0, 1, 1).  buhin(or,  1, 0, 1).  buhin(or,  1, 1, 1).
buhin(xor, 0, 0, 0).  buhin(xor, 0, 1, 1).  buhin(xor, 1, 0, 1).  buhin(xor, 1, 1, 0).
```

真理値表を、そのまま事実にしました。

## 回路をつなぐ
同じ変数を書けば、線でつながります。1 けたの足し算をする**全加算器**です。A・B と、下のけたからの繰り上がり C を足し、答え S と、上への繰り上がり D を出します。

```prolog
zenkasan(A, B, C, S, D) :-
    buhin(xor, A, B, P),
    buhin(xor, P, C, S),
    buhin(and, A, B, Q),
    buhin(and, P, C, R),
    buhin(or,  Q, R, D).
```

```
?- zenkasan(1, 1, 0, S, D).
S = 0,
D = 1
?- zenkasan(A, B, 0, 0, 1).
A = 1,
B = 1
?- aggregate_all(count, zenkasan(_, _, _, _, _), N).
N = 8.
```

2 つ目は逆向きです。「答えが 0 で、繰り上がりが 1 になる入力は」と聞きました。

## 何けたでも
けたごとに全加算器をならべ、繰り上がりをつぎへわたします。リストは、小さいけたから順に書きます。

```prolog
tasu([], [], C, [C]).
tasu([A|As], [B|Bs], C, [S|Ss]) :- zenkasan(A, B, C, S, D), tasu(As, Bs, D, Ss).

nishin(0, _, []) :- !.
nishin(K, N, [B|L]) :- B is N mod 2, M is N // 2, J is K - 1, nishin(J, M, L).

kazu([], 0).
kazu([B|L], N) :- kazu(L, M), N is 2 * M + B.
```

```
?- nishin(4, 11, A), nishin(4, 6, B), tasu(A, B, 0, S), kazu(S, N).
A = [1,1,0,1],
B = [0,1,1,0],
S = [1,0,0,0,1],
N = 17
```

11 + 6 = 17 です。回路が正しいことは、4 けたなら全部ためして確かめられます。

```
?- forall(( between(0, 15, X), between(0, 15, Y) ), ( nishin(4, X, A), nishin(4, Y, B), tasu(A, B, 0, S), kazu(S, N), N =:= X + Y )).
true.
```

256 通りの全部で正しいと分かりました。「ためした分だけ」ではなく、**全部**です。

## 引き算もできる
足し算の回路を、逆向きに使います。「6 に何を足すと 17 になるか」です。

```
?- nishin(4, 6, _B), nishin(5, 17, _S), tasu(_A, _B, 0, _S), kazu(_A, N).
N = 11
```

引き算の回路は作っていません。

## こわれた部品をさがす
部品に名前を付け、どれか 1 つがこわれて、出力が 0 か 1 に固まったとします。

```prolog
b(K, Namae, T, A, B, X) :-
    (   K = Namae - V -> X = V
    ;   buhin(T, A, B, X)
    ).

zenkasan_k(K, A, B, C, S, D) :-
    b(K, x1, xor, A, B, P),
    b(K, x2, xor, P, C, S),
    b(K, a1, and, A, B, Q),
    b(K, a2, and, P, C, R),
    b(K, o1, or,  Q, R, D).

koshou(N - V) :- member(N, [x1, x2, a1, a2, o1]), member(V, [0, 1]).

%  観察: 入力と、出てきた出力
ayashii(Kansatsu, K) :-
    koshou(K),
    forall(member(k(A, B, C, S, D), Kansatsu), zenkasan_k(K, A, B, C, S, D)).
```

本当は 1 + 1 + 0 なら S = 0・D = 1 のはずが、S = 0・D = 0 でした。

```
?- findall(K, ayashii([k(1,1,0,0,0)], K), L).
L = [a1-0,o1-0].
```

あやしいのは 2 つ、`a1` が 0 に固まったか、`o1` が 0 に固まったかです。もう 1 回、はかります。

## つぎに何をはかるか
どこをはかれば、2 つを見分けられるでしょうか。こわれ方によって出力が**変わる**入力をさがします。

```prolog
miwakeru(K1, K2, A, B, C) :-
    member(A, [0, 1]), member(B, [0, 1]), member(C, [0, 1]),
    zenkasan_k(K1, A, B, C, S1, D1),
    zenkasan_k(K2, A, B, C, S2, D2),
    S1-D1 \== S2-D2.
```

```
?- miwakeru(a1-0, o1-0, A, B, C).
A = 0,
B = 1,
C = 1
?- findall(K, ayashii([k(1,1,0,0,0), k(0,1,1,0,1)], K), L).
L = [a1-0].
```

A = 0・B = 1・C = 1 を入れてみると D = 1 が出たので、`o1` は生きています。こわれているのは `a1` に決まりました。

「候補を出す → 見分ける測り方を選ぶ → はかる」のくり返しは、本物の修理と同じです。

## 練習
全加算器を、部品 4 つ以下で作れるでしょうか。それを調べるプログラムの作り方を考えてください（書かなくてかまいません）。

:::
部品を 1 つずつ足していきます。部品の種類と、入力をつなぐ先（元の入力か、前の部品の出力）を全部ためし、8 通りの入力で答えが合うかを調べます。1 課の反復深化で「部品 1 つ、2 つ……」とふやせば、はじめに見つかったものが、いちばん少ない回路です。
:::
