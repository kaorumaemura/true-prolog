# 6 まちがいを見つける

プログラムは、書いた時間より、直す時間の方が長いものです。直し方にも、こつがあります。

## 3 つのまちがい方
| 起きること | 意味 | まず見るところ |
|---|---|---|
| `Error: …` が出る | Prolog が「これはできない」と言っている | 書いてある述語の名前と個数 |
| `false` になる | 合う答えが見つからない | 質問を短く切ってためす |
| 終わらない | 同じところを回っている | 再帰の「終わり」と、小さくなるもの |

`Error` は、いちばん親切なまちがいです。こわがらずに、最後まで読みます。

## エラーを読む
わざとまちがえてみます。

```prolog
nedan(ramen, 900).
nedan(soba, 700).

goukei(A, B, G) :- nedan(A, X), nedan(B, Y), G is X + Y.
```

```
?- goukey(ramen, soba, G).
Error: goukey/3: Unknown procedure goukey/3
?- goukei(ramen, soba).
Error: goukei/2: Unknown procedure goukei/2
?- X is Y * 2.
Error: (is)/2: Arguments are not sufficiently instantiated
?- X is ramen + 1.
Error: (is)/2: Type error: `evaluable' expected, found `ramen/0'
```

| 言葉 | 意味 | よくある原因 |
|---|---|---|
| `Unknown procedure 名前/数` | そんな述語はない | つづりのまちがい、引数の個数ちがい |
| `not sufficiently instantiated` | 値が決まっていない変数で計算した | 変数の名前ちがい、順番が逆 |
| `Type error` | 種類がちがう | 数のところに名前が来た |

3 つ目の仲間で、見つけにくいのが、規則の中の変数の書きまちがいです。

```text
zeikomi(H, Z) :- nedan(H, N), Z is N * Zei // 100.
```

`Zei` を、どこでも決めていません。こういうときは、読みこんだときに注意が出ます。

```text
Warning: rei.pl:5: Singleton variables: [Zei]
```

「5 行目の `Zei` は、**1 回しか出てこない**」という意味です。1 回しか出てこない変数は、たいてい打ちまちがいです。本当にいらないなら `_` にします。

## `false` のときは切ってためす
長い質問が `false` なら、`,` のところで前から順に切ります。

```prolog
suki(taro, ramen).
suki(hanako, soba).

isshoni(X, Y, H) :- suki(X, H), suki(Y, H), nedan(H, N), N < 800.
```

```
?- isshoni(taro, hanako, H).
false.
?- suki(taro, H).
H = ramen.
?- suki(taro, H), suki(hanako, H).
false.
```

2 つ目まではよくて、3 つ目で `false` になりました。原因は「2 人とも好きなもの」のところで、値段のところではない、と分かります。

## 途中を書き出す
どこを通ったかを知りたいときは、`format` をはさみます。`~w` のところに、うしろのリストの中身が順に入ります。

```prolog
yasui(H) :-
    nedan(H, N),
    format("調べる: ~w ~w円~n", [H, N]),
    N < 800.
```

```
?- yasui(H).
調べる: ramen 900円
調べる: soba 700円
H = soba.
```

`ramen` で失敗してもどり、`soba` に進んだのが見えます。後もどりは目に見えないので、こうして見えるようにすると、よく分かります。直したら、書き出す行は消します。

## 1 歩ずつ見る
`trace` を使うと、プログラムを書きかえずに、動きを 1 歩ずつ見られます。「800 円以上なら 1 割引き」の規則を書きましたが、うまく動きません。

```prolog
harau(H, G) :- nedan(H, N), N < 800, G is N * 9 // 10.
```

```
?- harau(ramen, G).
false.
?- trace, harau(ramen, G).
   Call: (1) harau(ramen,_G69) ?
   Call: (2) nedan(ramen,_G70) ?
   Exit: (2) nedan(ramen,900) ?
   Call: (2) 900<800 ?
   Fail: (2) 900<800 ?
   Fail: (1) harau(ramen,_G69) ?
false.
```

`?` で止まるたびに、Enter を押して進みます。`Call` は「これから調べる」、`Exit` は「成り立った」、`Fail` は「成り立たなかった」です。

はじめて `Fail` が出たところを見ます。`900<800` です。「800 円以上」なのに、くらべる向きが逆でした。`N >= 800` に直します。

- とちゅうで見るのをやめるときは、`?` のところで `n` を押します
- 終わったら `notrace.` と打って、ふつうの動きにもどします
- くわしい使い方は、マニュアルの [2 章](02-program.md)にあります

## まちがいを待ちぶせする
直したところが、あとでまたこわれることがあります。正しい答えを書いておき、いつでも全部ためせるようにします。

```prolog
tesuto(goukei(ramen, soba, 1600)).
tesuto(nedan(soba, 700)).
tesuto(\+ nedan(sushi, _)).
tesuto(goukei(soba, soba, 1500)).

shiken :-
    forall(tesuto(G),
           (   catch(G, _, fail) -> format("OK  ~w~n", [G])
           ;   format("NG  ~w~n", [G])
           )).
```

```
?- shiken.
OK  goukei(ramen,soba,1600)
OK  nedan(soba,700)
OK  \+nedan(sushi,_G285)
NG  goukei(soba,soba,1500)
true.
```

4 つ目が NG です。この場合は、プログラムではなく、試験の方がまちがっていました（700 + 700 は 1400）。NG が出たら、**どちらがまちがっているか**を考えます。

- `forall(A, B)` は「A の答えの全部で B をする」です
- `catch(G, _, fail)` は「エラーになったら失敗とみなす」です

試験を先に書いてからプログラムを書くと、何を作るのかがはっきりします。

## 止まらないとき
`Ctrl-C` で止めたら、つぎの順に見ます。

- 終わりの規則はあるか
- 終わりの規則が、くり返しの規則より**上**にあるか
- 自分を呼ぶとき、リストが短くなるか、数が小さくなっているか
- 数が 0 を通りこして、マイナスへ進んでいないか

小さいもので考えるのがこつです。`[a,b,c]` で止まらないなら `[a]` で、それでも止まらないなら `[]` でためします。

## 練習
つぎの `nagasa` は、いつも失敗します。原因を見つけて直してください。

```text
nagasa([], 0).
nagasa([_|T], N) :- nagasa(T, N), N is N + 1.
```

:::
`N is N + 1` は「N は、N より 1 大きい」という意味になり、成り立つことがありません。変数の値は、あとから変わらないからです。別の変数を使います。

```prolog
nagasa([], 0).
nagasa([_|T], N) :- nagasa(T, M), N is M + 1.
```

```
?- nagasa([a, b, c], N).
N = 3.
```
:::
