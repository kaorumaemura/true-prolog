# 5 おぼえる・書き出す

ここまでのプログラムは、質問が終わると何も残りませんでした。中身を変えたり、ファイルに残したりします。

## 中身を変える
動いている間に変える述語は、`:- dynamic` で知らせておきます。

```prolog
:- dynamic zaiko/2.

zaiko(ringo, 3).
zaiko(mikan, 5).

ireru(H, N) :-
    (   retract(zaiko(H, K)) -> true ; K = 0 ),
    K1 is K + N,
    assertz(zaiko(H, K1)).

dasu(H, N) :-
    zaiko(H, K),
    (   K >= N -> ireru(H, -N)
    ;   throw(tarinai(H, K))
    ).
```

- `retract` で古い行を消し、`assertz` で新しい行を足します
- 足りないときは `throw` で知らせます

```
?- ireru(ringo, 10), zaiko(ringo, N).
N = 13.
?- ireru(budou, 2), findall(H-N, zaiko(H, N), L).
L = [mikan-5,ringo-13,budou-2].
?- catch(dasu(mikan, 9), tarinai(H, K), true).
H = mikan,
K = 5.
```

後もどりしても、`assertz` で足したものは**消えません**。そのため、計算のとちゅうの値を入れておく場所にすると、まちがいのもとになります。とちゅうの値は引数でわたし、`assertz` は「本当に残したいこと」に使います。

## 表を書く
`format` で、けたをそろえて書けます。

```prolog
hyou :-
    format("~w~t~10|~t~w~6+~n", [hinmei, kosuu]),
    forall(zaiko(H, N), format("~w~t~10|~t~d~6+~n", [H, N])).
```

```
?- hyou.
hinmei     kosuu
ringo          3
mikan          5
true.
```

| 書き方 | 意味 |
|---|---|
| `~w` | そのまま書く |
| `~d` | 整数を書く |
| `~t` | すき間をのばす |
| `~10\|` | 10 文字目まで |
| `~6+` | 前の区切りから 6 文字 |
| `~n` | 改行 |

## ファイルに残す・読む
```prolog
hozon(F) :-
    setup_call_cleanup(
        open(F, write, S),
        forall(zaiko(H, N), format(S, "~q.~n", [zaiko(H, N)])),
        close(S)).

yomu(F) :-
    setup_call_cleanup(
        open(F, read, S),
        yomu_all(S, L),
        close(S)),
    retractall(zaiko(_, _)),
    maplist(assertz, L).

yomu_all(S, L) :-
    read(S, T),
    (   T == end_of_file -> L = []
    ;   L = [T|L1], yomu_all(S, L1)
    ).
```

```
?- hozon('zaiko.txt'), ireru(ringo, 100), yomu('zaiko.txt'), zaiko(ringo, N).
N = 3.
```

保存してから 100 個ふやしましたが、読みなおしたので 3 個にもどりました。

- `~q.` は、あとで `read` で読める形で書きます
- `setup_call_cleanup` は、とちゅうで失敗してもエラーになっても、かならずファイルを閉じます

## 練習
在庫が N 個より少ない品物をリストにする `sukunai(N, L)` を書いてください。

:::
```prolog
sukunai(N, L) :- findall(H, (zaiko(H, K), K < N), L).
```

```
?- sukunai(5, L).
L = [ringo].
```
:::
