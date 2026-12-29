# 4 まとめてあつかう

`;` で 1 つずつ見ていた答えを、プログラムの中でまとめて使います。

```prolog
uriage(getsu, ramen, 12).
uriage(getsu, soba, 5).
uriage(ka, ramen, 9).
uriage(ka, curry, 7).
uriage(sui, soba, 8).
```

## 集める
```
?- findall(N, uriage(_, ramen, N), L).
L = [12,9].
?- findall(H-N, uriage(getsu, H, N), L).
L = [ramen-12,soba-5].
?- setof(H, Y^N^uriage(Y, H, N), L).
L = [curry,ramen,soba].
```

| 述語 | 動き |
|---|---|
| `findall/3` | 出た順に全部。なければ `[]` |
| `bagof/3` | 出た順に全部。なければ失敗。決まっていない変数ごとに分ける |
| `setof/3` | `bagof` の答えを並べて、同じものを 1 つにする |

`Y^N^` は「Y と N は何でもよい」という印です。書かないと、Y と N の組ごとに分かれます。分けたいときは、わざと書きません。

```
?- bagof(H-N, uriage(Y, H, N), L).
Y = getsu,
L = [ramen-12,soba-5] ;
Y = ka,
L = [ramen-9,curry-7] ;
Y = sui,
L = [soba-8].
```

## 数える・合計する
```
?- aggregate_all(count, uriage(_, _, _), K).
K = 5.
?- aggregate_all(sum(N), uriage(_, ramen, N), S).
S = 21.
?- aggregate_all(max(N, H), uriage(_, H, N), M).
M = max(12,ramen).
```

`max(N, H)` は、いちばん大きい N と、そのときの H を返します。

## リスト全部に同じことをする
再帰を書かなくても、`maplist` でたいてい間に合います。

```prolog
zeikomi(X, Y) :- Y is X * 110 // 100.
```

```
?- maplist(zeikomi, [900, 700, 850], L).
L = [990,770,935].
?- maplist([X, Y]>>(Y = X-1), [a, b], L).
L = [a-1,b-1].
?- include([X]>>(X > 800), [900, 700, 850], L).
L = [900,850]
?- foldl([X, A, B]>>(B is A + X), [900, 700, 850], 0, S).
S = 2450.
```

`[X, Y]>>ゴール` は、その場で作る名前のない述語です。

## 並べる
`名前-値` の組にしておくと、`keysort` や `sort/4` で並べられます。`@>=` は大きい順で、同じものも残します。

```
?- findall(N-H, uriage(_, H, N), L0), sort(1, @>=, L0, L).
L0 = [12-ramen,5-soba,9-ramen,7-curry,8-soba],
L = [12-ramen,9-ramen,8-soba,7-curry,5-soba].
```

## 練習
品物ごとの合計を、多い順に `合計-品物` のリストにしてください。

:::
品物を 1 つずつ決めて（`setof`）、それぞれの合計を出します。

```prolog
ranking(L) :-
    setof(H, Y^N^uriage(Y, H, N), Hs),
    findall(S-H, (member(H, Hs), aggregate_all(sum(N), uriage(_, H, N), S)), L0),
    sort(1, @>=, L0, L).
```

```
?- ranking(L).
L = [21-ramen,13-soba,7-curry].
```
:::
