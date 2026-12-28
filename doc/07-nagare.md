# 7 流れとエラー

## 流れ
| 書き方 | 意味 |
|---|---|
| `A , B` | かつ |
| `A ; B` | または |
| `( C -> A ; B )` | もし C なら A、ちがえば B（C の答えは 1 つだけ） |
| `( C *-> A ; B )` | 同じ。C の答えを全部使う |
| `\+ A` | A が成り立たない |
| `!` | ここまでの選びなおしをやめる（カット） |
| `once(A)` | 答えを 1 つだけ |
| `ignore(A)` | 失敗しても進む |
| `forall(C, A)` | C の全部で A が成り立つ |
| `between(1, 3, X)` | 1 から 3 まで |
| `repeat` | 何回でもくり返す |

```prolog
ookisa(X, S) :- ( X > 100 -> S = ookii ; X > 10 -> S = futsuu ; S = chiisai ).
```

```
?- ookisa(50, S).
S = futsuu.
?- ( member(X, [1,2]) *-> true ; X = nashi ).
X = 1 ;
X = 2.
?- between(1, 3, X), write(X), nl, fail.
1
2
3
false.
?- \+ member(x, [a,b]).
true.
```

`=>` の規則も使えます。頭が合ったら、その規則に決まります（ほかの規則は試しません）。どの規則にも合わないときは、失敗ではなくエラーになります。

```prolog
nagasa([], N) => N = 0.
nagasa([_|T], N) => nagasa(T, M), N is M + 1.
```

```
?- nagasa([a,b,c], N).
N = 3.
?- nagasa(abc, N).
Error: matching_rule `nagasa(abc,_G176)' does not exist
```

## エラーを受けとる
```
?- catch(X is 1/0, error(E, _), true).
E = evaluation_error(zero_divisor).
?- catch(throw(komatta), E, (write(uketotta(E)), nl)).
uketotta(komatta)
E = komatta.
?- catch(atom_length(X, _), error(E, _), true).
E = instantiation_error.
```

| エラー | 意味 |
|---|---|
| `instantiation_error` | 決まっていないといけない所が変数だった |
| `type_error(T, X)` | 種類がちがう（`T` でないといけない） |
| `domain_error(D, X)` | 種類は合うが、値がだめ |
| `existence_error(procedure, P)` | そんな述語はない |
| `permission_error(…)` | してはいけない（組み込み述語を変えるなど） |
| `evaluation_error(E)` | 計算のエラー（0 で割った、など） |
| `syntax_error(E)` | 書き方がおかしい |
| `resource_error(R)` | メモリなどが足りない |

自分で出すときは `type_error/2`・`must_be/2` が便利です。

```
?- must_be(integer, abc).
Error: Type error: `integer' expected, found `abc'
?- must_be(positive_integer, 0).
Error: Type error: `positive_integer' expected, found `0'
```

## あとしまつ
`setup_call_cleanup(用意, 仕事, かたづけ)` の「かたづけ」は、仕事が成功しても失敗してもエラーでも、必ず動きます。

```
?- setup_call_cleanup(write(akeru), fail, (write(' shimeru'), nl)).
akeru shimeru
false.
?- setup_call_cleanup(true, throw(oops), (write(shimeru), nl)).
shimeru
Error: uncaught exception: oops
```

## 深い再帰
自分を最後に呼ぶ再帰は、何回くり返してもメモリをふやしません。そうでない再帰も、メモリの上限（[12 章](12-kimari.md)）まで進めます。止まらない再帰は `resource_error` になり、処理系は落ちません。

```prolog
kazoeru(0) :- !.
kazoeru(N) :- M is N - 1, kazoeru(M).
```

```
?- kazoeru(3000000).
true.
```
