# 2 制約で解く

入門の色ぬりは、「入れてみて、だめならもどる」でした。制約は逆です。先に決まりを全部書き、**合わない値を消してから**さがします。

```prolog
:- use_module(library(clpfd)).
```

## 逆向きにも計算できる
```
?- 10 #= X + 3.
X = 7.
?- X in 1..10, 2 * X #> 15.
X in 8..10.
```

2 つ目では、答えを 1 つに決めずに、残っている範囲を教えてくれました。

## つるかめ算
```prolog
tsurukame(Atama, Ashi, Tsuru, Kame) :-
    [Tsuru, Kame] ins 0..Atama,
    Tsuru + Kame #= Atama,
    2 * Tsuru + 4 * Kame #= Ashi,
    label([Tsuru, Kame]).
```

```
?- tsurukame(20, 56, T, K).
T = 12,
K = 8.
?- tsurukame(A, 10, 3, K).
Error: Arguments are not sufficiently instantiated
```

書き方は、いつも同じ 3 段です。

| 段 | 書くもの |
|---|---|
| 1 | 変数の範囲（`ins`） |
| 2 | 決まり（`#=`・`#<`・`all_different` など） |
| 3 | 残った値をためす（`label`） |

`label` は最後です。先に書くと、制約がはたらく前に全部ためすことになります。

2 つ目の質問は、`Atama` が決まっていないのに範囲に使ったので、エラーになりました。範囲の両はしは、数でなければいけません。

## クイーン
N × N の盤に、たがいに取れないように N 個のクイーンを置きます。`Q` の I 番目は、I 列目のクイーンの行です。

```prolog
queens(N, Q) :-
    length(Q, N), Q ins 1..N,
    zenbu(Q),
    labeling([ff], Q).

zenbu([]).
zenbu([A|T]) :- chigau(A, T, 1), zenbu(T).

chigau(_, [], _).
chigau(A, [B|T], D) :-
    A #\= B, abs(A - B) #\= D,
    E is D + 1, chigau(A, T, E).
```

```
?- queens(8, Q).
Q = [1,5,8,6,3,7,2,4]
?- queens(20, Q).
Q = [1,3,5,14,17,4,16,7,12,18,15,19,6,10,20,11,8,2,13,9]
?- findall(Q, queens(6, Q), L), length(L, N).
L = [[2,4,6,1,3,5],[3,6,2,5,1,4],[4,1,5,2,6,3],[5,3,1,6,4,2]],
N = 4.
```

`ff` は「残りの候補が少ない変数から決める」という指定です。むずかしいところから先に決めると、だめな道に早く気づきます。

## いちばんよい答え
重さ 10 までのかばんに、値打ちがいちばん高くなるようにつめます。

```prolog
kaban(L, V) :-
    L = [Hon, Camera, Mizu, Okashi], L ins 0..1,
    3 * Hon + 5 * Camera + 4 * Mizu + 1 * Okashi #=< 10,
    V #= 4 * Hon + 9 * Camera + 6 * Mizu + 2 * Okashi,
    labeling([max(V)], L), !.
```

```
?- kaban(L, V).
L = [0,1,1,1],
V = 17.
```

カメラ・水・おかしを入れて、値打ち 17 です。

## 練習
100 円・50 円・10 円の玉を合わせて 15 枚使い、ちょうど 500 円にします。どの玉も 1 枚は使います。どんな組み合わせがあるか、全部出してください。

:::
```prolog
kozeni([H, G, J]) :-
    [H, G, J] ins 1..15,
    H + G + J #= 15,
    100 * H + 50 * G + 10 * J #= 500,
    label([H, G, J]).
```

```
?- findall(L, kozeni(L), Ls).
Ls = [[3,2,10]].
```

1 通りだけでした。
:::
