# 2 リスト

いくつかのものを並べたのが**リスト**です。`[a, b, c]` と書きます。空のリストは `[]` です。

## 頭と残りに分ける
`[H|T]` と書くと、最初の 1 つ H と、残りのリスト T に分かれます。

```
?- [ramen, soba, curry] = [H|T].
H = ramen,
T = [soba,curry].
?- [soba] = [H|T].
H = soba,
T = [].
?- [] = [H|T].
false.
```

残りの T は、いつもリストです。1 つしかないリストの残りは `[]` です。

## リストを 1 つずつ見る
前の課の再帰と、`[H|T]` を組み合わせます。

```prolog
haitteru(X, [X|_]).
haitteru(X, [_|T]) :- haitteru(X, T).

kazu([], 0).
kazu([_|T], N) :- kazu(T, M), N is M + 1.
```

- `haitteru`:「最初の 1 つと同じなら入っている。ちがえば残りをさがす」
- `kazu`:「空なら 0 個。そうでなければ、残りの個数に 1 をたす」

```
?- haitteru(soba, [ramen, soba, curry]).
true
?- haitteru(X, [ramen, soba]).
X = ramen ;
X = soba ;
false.
?- kazu([ramen, soba, curry], N).
N = 3.
```

## 新しいリストを作る
全部を 2 倍にします。答えの方も `[H|T]` の形で書きます。

```prolog
nibai([], []).
nibai([H|T], [H2|T2]) :- H2 is H * 2, nibai(T, T2).
```

```
?- nibai([1, 5, 10], L).
L = [2,10,20].
```

## はじめからあるもの
よく使うものは、もう用意されています。

| 述語 | 意味 |
|---|---|
| `member(X, L)` | X が L に入っている |
| `length(L, N)` | L の個数が N |
| `append(A, B, C)` | A と B をつなぐと C |
| `reverse(A, B)` | 逆に並べる |
| `sum_list(L, S)` | 合計 |
| `nth1(N, L, X)` | N 番目が X |

`append` は、つなぐだけでなく、分けることもできます。

```
?- append([1, 2], [3], L).
L = [1,2,3].
?- append(Mae, [soba|Ato], [ramen, soba, curry]).
Mae = [ramen],
Ato = [curry]
```

2 つ目は「soba の前とあとは何か」を聞いています。答えのあとで止まるのは、ほかの分け方をまださがせるからです。

## 練習
`saigo(L, X)`（L の最後の 1 つが X）を、`[H|T]` を使って書いてください。

:::
1 つだけのリストなら、それが最後です。そうでなければ、残りの最後をさがします。

```prolog
saigo([X], X).
saigo([_|T], X) :- saigo(T, X).
```

```
?- saigo([ramen, soba, curry], X).
X = curry
```
:::
