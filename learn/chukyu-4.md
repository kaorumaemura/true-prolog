# 4 答えを使いまわす

`:- table` を 1 行足すと、出した答えをおぼえて使いまわします。遅い再帰が速くなり、止まらない再帰が止まります。

## 同じ計算をくり返さない
```prolog
:- table fib/2.
fib(0, 0).
fib(1, 1).
fib(N, F) :-
    N > 1, A is N - 1, B is N - 2,
    fib(A, X), fib(B, Y), F is X + Y.
```

```
?- fib(100, F).
F = 354224848179261915075.
```

`:- table` がないと、同じ `fib(2, F)` を何度も計算しなおし、100 では一生かかっても終わりません。あれば、どの N も 1 回しか計算しません。

## 自分を先に呼んでもよい
初級の 1 課で「止まらない」と書いた形です。

```prolog
sen(a, b).
sen(b, c).
sen(c, a).
sen(c, d).

:- table tsunagaru/2.
tsunagaru(X, Y) :- tsunagaru(X, Z), sen(Z, Y).
tsunagaru(X, Y) :- sen(X, Y).
```

```
?- findall(Y, tsunagaru(a, Y), L0), sort(L0, L).
L0 = [b,c,a,d],
L = [a,b,c,d].
```

`a → b → c → a` と輪になっていても、新しい答えが出なくなったところで止まります。2 課で使った「通ったところのリスト」は、もういりません。

答えの出る順番は決まっていないので、`sort` で並べています。

## よい答えだけ残す
`min` を付けると、いちばん小さい答えだけをおぼえます。最短の道のりが、そのまま書けます。

```prolog
kyori(naha, urasoe, 7).
kyori(urasoe, okinawa, 16).
kyori(naha, yonabaru, 9).
kyori(yonabaru, okinawa, 18).
kyori(okinawa, nago, 45).

:- table saitan(_, _, min).
saitan(X, Y, D) :- kyori(X, Y, D).
saitan(X, Y, D) :- saitan(X, Z, A), kyori(Z, Y, B), D is A + B.
```

```
?- saitan(naha, nago, D).
D = 68.
```

（道のりの数は、例のために作ったものです）

## いちばん少ない枚数
1 円・4 円・5 円の玉がある国で、8 円をいちばん少ない枚数で払います。大きい玉から使うと 5+1+1+1 の 4 枚ですが、本当は 4+4 の 2 枚です。

```prolog
tama(1).
tama(4).
tama(5).

:- table maisu(_, min).
maisu(0, 0).
maisu(N, K) :- tama(T), N >= T, M is N - T, maisu(M, J), K is J + 1.
```

```
?- maisu(8, K).
K = 2.
?- maisu(103, K).
K = 21.
```

「1 つ小さい問題の、いちばんよい答えから作る」やり方を**動的計画法**といいます。表を作る手間は、`:- table` がひきうけます。

## 使うときの注意
- おぼえる分、メモリを使います。全部の述語に付けるものではありません
- `assertz` で中身を変えたら、`abolish_all_tables` でおぼえた答えを消します
- 画面に書くなど、答えのほかに**はたらき**のある述語には付けません。2 回目からは動かないからです

## 練習
縦 M 横 N のます目を、右か下にだけ進んで、左上から右下へ行く道は何通りありますか。`toori(M, N, K)` を書いて、20 × 20 で試してください。M か N が 0 なら 1 通りです。

:::
```prolog
:- table toori/3.
toori(0, _, 1) :- !.
toori(_, 0, 1) :- !.
toori(M, N, K) :- A is M - 1, B is N - 1, toori(A, N, X), toori(M, B, Y), K is X + Y.
```

```
?- toori(20, 20, K).
K = 137846528820.
```
:::
