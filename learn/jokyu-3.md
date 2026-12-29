# 3 穴のあいたデータ

まだ決まっていない変数が入ったままのデータを、Prolog は平気であつかいます。この「穴」を使うのが、上級の書き方です。

## 差分リスト
`append(A, B, C)` は、A を全部たどります。A が長いと、うしろに 1 つ足すだけでも時間がかかります。

そこで、最後を穴にしておきます。`[a,b|T]-T` は「a, b のあとに、まだ何か来る」リストです。穴 T に入れれば、たどらずにつながります。

```prolog
tsunagu(A-B, B-C, A-C).
```

```
?- tsunagu([a, b|X]-X, [c, d|Y]-Y, L-[]).
X = [c,d],
Y = [],
L = [a,b,c,d].
```

規則は 1 行、たどる回数は 0 です。中級の DCG が持っていた「読む前」と「読んだ残り」も、この差分リストです。

## 木を平らにする
2 つに分かれる木に数を入れます。左には小さいもの、右には大きいものを置きます。

```prolog
ireru(X, nil, ki(nil, X, nil)).
ireru(X, ki(L, Y, R), T) :-
    compare(O, X, Y),
    ireru(O, X, L, Y, R, T).

ireru(=, _, L, Y, R, ki(L, Y, R)).
ireru(<, X, L, Y, R, ki(L1, Y, R)) :- ireru(X, L, L1).
ireru(>, X, L, Y, R, ki(L, Y, R1)) :- ireru(X, R, R1).

taira(nil) --> [].
taira(ki(L, X, R)) --> taira(L), [X], taira(R).

narabekae(Xs, Ys) :- foldl(ireru, Xs, nil, T), phrase(taira(T), Ys).
```

`taira` は DCG で書いたので、裏では差分リストが動き、`append` は 1 度も使いません。DCG は、読むだけでなく**リストを作る**道具でもあります。

```
?- foldl(ireru, [5, 2, 8], nil, T).
T = ki(ki(nil,2,nil),5,ki(nil,8,nil))
?- narabekae([5, 2, 8, 1, 9, 2], L).
L = [1,2,5,8,9]
```

同じ数は 1 つになります。いつも使うなら、`library(assoc)` や `library(rbtrees)` にもっと強い木があります。

## 値が決まったら動く
`freeze(X, G)` は、X が決まるまで G を待たせます。

```prolog
guusuu(X) :- freeze(X, 0 is X mod 2).
```

```
?- guusuu(X), member(X, [1, 2, 3, 4]).
X = 2 ;
X = 4.
?- guusuu(X), X = 3.
false.
```

チェックを先に書いておき、値が入ったとたんに調べます。「作ってから全部調べる」より、早くだめと分かります。

## おわりのないリスト
`freeze` を使うと、「見たところまでだけ作られるリスト」が書けます。

```prolog
kara(N, L) :- freeze(L, (L = [N|T], M is N + 1, kara(M, T))).

toru(0, _, []) :- !.
toru(N, [X|T], [X|R]) :- M is N - 1, toru(M, T, R).
```

```
?- kara(1, _L), toru(5, _L, R).
R = [1,2,3,4,5],
freeze(_G515,(_G515=[6|_G543],_G548 is 6+1,kara(_G548,_G543))).
?- findall(X, (kara(1, L), nth1(1000, L, X)), R).
R = [1000].
```

1 つ目の `freeze(…)` は、「つづきを見られたら 6 から作る」という約束が残っている印です。

1 からずっとつづくリストですが、作られたのは見た分だけです。

## 練習
木に X が入っているかを調べる `aru(X, T)` を、木の片方だけを見る形で書いてください。

:::
```prolog
aru(X, ki(L, Y, R)) :-
    compare(O, X, Y),
    (   O = (=) -> true
    ;   O = (<) -> aru(X, L)
    ;   aru(X, R)
    ).
```

```
?- foldl(ireru, [5, 2, 8, 1], nil, _T), aru(8, _T).
true
?- foldl(ireru, [5, 2, 8, 1], nil, _T), aru(7, _T).
false.
```
:::
