# 7 例から学ぶ

ここまでは、知識を人が書きました。この課では、**例をたくさん見せて**、規則をプログラムに見つけさせます。

## 例を用意する
ある人が、ドライブに行った日と行かなかった日の記録です。

```prolog
rei([tenki = hare,   yasumi = hai, kaze = yowai],   iku).
rei([tenki = hare,   yasumi = hai, kaze = tsuyoi],  iku).
rei([tenki = hare,   yasumi = iie, kaze = yowai],   ikanai).
rei([tenki = kumori, yasumi = hai, kaze = yowai],   iku).
rei([tenki = kumori, yasumi = hai, kaze = tsuyoi],  ikanai).
rei([tenki = kumori, yasumi = iie, kaze = yowai],   ikanai).
rei([tenki = ame,    yasumi = hai, kaze = yowai],   ikanai).
rei([tenki = ame,    yasumi = hai, kaze = tsuyoi],  ikanai).
rei([tenki = ame,    yasumi = iie, kaze = tsuyoi],  ikanai).
rei([tenki = hare,   yasumi = iie, kaze = tsuyoi],  ikanai).
```

ほしいのは、「まず休みかどうかを見て、つぎに天気を見て……」という質問の木です。これを**決定木**（けっていぎ）といいます。

## どの質問から聞くか
よい質問は、聞いたあとに答えが**はっきり分かれる**質問です。どのくらいまざっているかを、数で表します。

全部同じなら 0、半分ずつなら 1 になる数を使います。**エントロピー**といいます。

```prolog
mazari(Cs, H) :-
    length(Cs, N),
    findall(X,
            ( setof(C, member(C, Cs), Shu), member(C, Shu),
              aggregate_all(count, member(C, Cs), K),
              P is K / N, X is -P * log2(P) ),
            L),
    sum_list(L, H).
```

```
?- mazari([iku, iku, iku], H).
H = 0.0.
?- mazari([iku, ikanai], H).
H = 1.0.
?- mazari([iku, ikanai, ikanai, ikanai], H).
H = 0.8112781244591328.
```

質問で例を分けたあと、それぞれの組のまざり方を、個数の割合で平均します。いちばん小さくなる質問が、いちばんよい質問です。

```prolog
wakeru(Z, Rs, Kumi) :-
    setof(V, A^C^( member(r(A, C), Rs), memberchk(Z = V, A) ), Vs),
    findall(V-Sub,
            ( member(V, Vs),
              findall(r(A, C), ( member(r(A, C), Rs), memberchk(Z = V, A) ), Sub) ),
            Kumi).

nokori(Z, Rs, H) :-
    wakeru(Z, Rs, Kumi), length(Rs, N),
    findall(X,
            ( member(_-Sub, Kumi), length(Sub, K),
              findall(C, member(r(_, C), Sub), Cs), mazari(Cs, H1),
              X is K / N * H1 ),
            L),
    sum_list(L, H).
```

```
?- findall(r(A, C), rei(A, C), _Rs), member(Z, [tenki, yasumi, kaze]), nokori(Z, _Rs, H).
Z = tenki,
H = 0.6754887502163469 ;
Z = yasumi,
H = 0.6 ;
Z = kaze,
H = 0.8464393446710154.
```

`yasumi` と `tenki` が、`kaze` よりよい質問だと分かります。

## 木を育てる
- 全部の例が同じ答えなら、そこで終わり（葉）
- 聞くことが残っていなければ、多い方の答えにする
- そうでなければ、いちばんよい質問で分け、それぞれの組で同じことをする

```prolog
sodateru(Rs, _, ha(C)) :-
    findall(X, member(r(_, X), Rs), Xs), sort(Xs, [C]), !.
sodateru(Rs, [], ha(C)) :- !,
    findall(K-X, ( setof(Y, A^member(r(A, Y), Rs), Ys), member(X, Ys),
                   aggregate_all(count, member(r(_, X), Rs), K) ), L),
    max_member(_-C, L).
sodateru(Rs, Zs, kiku(Z, Eda)) :-
    findall(H-Z1, ( member(Z1, Zs), nokori(Z1, Rs, H) ), L),
    min_member(_-Z, L),
    subtract(Zs, [Z], Zs1),
    wakeru(Z, Rs, Kumi),
    findall(V-T, ( member(V-Sub, Kumi), sodateru(Sub, Zs1, T) ), Eda).

manabu(T) :-
    findall(r(A, C), rei(A, C), Rs),
    sodateru(Rs, [tenki, yasumi, kaze], T).
```

見やすく書き出します。

```prolog
kaku(ha(C), _) :- format(" → ~w~n", [C]).
kaku(kiku(Z, Eda), N) :-
    nl,
    forall(member(V-T, Eda),
           ( format("~t~*|~w = ~w", [N, Z, V]), M is N + 4, kaku(T, M) )).
```

```
?- manabu(_T), kaku(_T, 0).

yasumi = hai
    tenki = ame → ikanai
    tenki = hare → iku
    tenki = kumori
        kaze = tsuyoi → ikanai
        kaze = yowai → iku
yasumi = iie → ikanai
true.
```

10 個の例から、規則が出てきました。人が読んで、「なるほど」と確かめられるのが、決定木のよいところです。

## 使う
```prolog
kotaeru(ha(C), _, C).
kotaeru(kiku(Z, Eda), A, C) :-
    memberchk(Z = V, A), memberchk(V-T, Eda), kotaeru(T, A, C).
```

```
?- manabu(_T), kotaeru(_T, [tenki = kumori, yasumi = hai, kaze = yowai], C).
C = iku.
?- manabu(_T), forall(rei(A, C), kotaeru(_T, A, C)).
true.
```

2 つ目は、学んだ例の全部に正しく答えられることを確かめています。

## 学びすぎに気をつける
例に全部合うことは、よいこととはかぎりません。例の中には、たまたま起きたことや、書きまちがいもまざっています。それまでおぼえてしまうと、新しい場面でまちがえます。

確かめるには、例を 2 つに分けます。

- 片方で学ぶ
- もう片方（**見せていない例**）で、何割当たるかを数える

見せた例では当たるのに、見せていない例で当たらないなら、おぼえすぎです。例が少ない枝を伸ばさず、多い方の答えで止めると、よくなることがあります。

## 練習
決定木を「もし〜かつ〜ならば〜」の規則に直す `kisoku(T, Joken, C)` を書いてください。

:::
葉に着くまでに通った質問が、そのまま条件になります。

```prolog
kisoku(ha(C), [], C).
kisoku(kiku(Z, Eda), [Z = V|J], C) :- member(V-T, Eda), kisoku(T, J, C).
```

```
?- manabu(_T), findall(J, kisoku(_T, J, iku), L).
L = [[yasumi=hai,tenki=hare],[yasumi=hai,tenki=kumori,kaze=yowai]].
```
:::
