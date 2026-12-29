# 4 小さい言語を作る

この課では、少し大きいものを作ります。代入・計算・くり返しのある、小さいプログラミング言語を作ります。全部で 60 行ほどです。

```text
n = 5;
f = 1;
while n > 0 {
  f = f * n;
  n = n - 1;
}
print f;
```

## 3 つに分ける
| 段 | 入るもの | 出るもの |
|---|---|---|
| 読む（DCG） | 文字 | 文の木 |
| 動かす | 文の木と、変数の表 | 新しい変数の表 |
| つなぐ | プログラム | 画面 |

## 読む
```prolog
:- set_prolog_flag(double_quotes, codes).
:- use_module(library(dcg/basics)).

bunretsu([B|L]) --> bun(B), !, bunretsu(L).
bunretsu([]) --> [].

bun(kaku(E)) --> "print", blank, blanks, shiki(E), kigou(";").
bun(kurikaeshi(J, L)) -->
    "while", blank, blanks, jouken(J), kigou("{"), bunretsu(L), kigou("}").
bun(dainyu(N, E)) --> namae(N), kigou("="), shiki(E), kigou(";").

jouken(A > B) --> shiki(A), kigou(">"), shiki(B).
jouken(A < B) --> shiki(A), kigou("<"), shiki(B).

shiki(E) --> kou(A), shiki(A, E).
shiki(A, E) --> kigou("+"), !, kou(B), shiki(A + B, E).
shiki(A, E) --> kigou("-"), !, kou(B), shiki(A - B, E).
shiki(E, E) --> [].

kou(E) --> inshi(A), kou(A, E).
kou(A, E) --> kigou("*"), !, inshi(B), kou(A * B, E).
kou(E, E) --> [].

inshi(kazu(N)) --> integer(N), !, blanks.
inshi(hensu(N)) --> namae(N), !.
inshi(E) --> kigou("("), shiki(E), kigou(")").

namae(N) --> eiji(C), { C = [_|_], atom_codes(N, C) }, blanks.
eiji([C|T]) --> [C], { code_type(C, alpha) }, !, eiji(T).
eiji([]) --> [].

kigou(S) --> S, blanks.
```

- `kigou` は、記号のあとの空白も読みとばします。空白のことは、ここだけで考えればすみます
- `shiki(A, E)` の A は「ここまで読んだ式」です。中級 1 課の「ためながら進む」と同じ形で、`8 - 3 - 2` を左から組み立てます
- `*` を `+` より内側の `kou` に置いたので、かけ算が先になります

```
?- atom_codes('8 - 3 - 2 * x', _L), phrase(shiki(E), _L).
E = kazu(8)-kazu(3)-kazu(2)*hensu(x).
```

## 動かす
変数の表には `library(assoc)` を使います。表は書きかえず、**新しい表をつぎへわたします**。

```prolog
jikko([], T, T).
jikko([B|L], T0, T) :- jikko1(B, T0, T1), jikko(L, T1, T).

jikko1(kaku(E), T, T) :- atai(E, T, V), print(V), nl.
jikko1(dainyu(N, E), T0, T) :- atai(E, T0, V), put_assoc(N, T0, V, T).
jikko1(kurikaeshi(J, L), T0, T) :-
    (   naritatsu(J, T0) -> jikko(L, T0, T1), jikko1(kurikaeshi(J, L), T1, T)
    ;   T = T0
    ).

naritatsu(A > B, T) :- atai(A, T, X), atai(B, T, Y), X > Y.
naritatsu(A < B, T) :- atai(A, T, X), atai(B, T, Y), X < Y.

atai(kazu(N), _, N).
atai(hensu(N), T, V) :-
    (   get_assoc(N, T, V0) -> V = V0 ; throw(shiranai_hensu(N)) ).
atai(A + B, T, V) :- atai(A, T, X), atai(B, T, Y), V is X + Y.
atai(A - B, T, V) :- atai(A, T, X), atai(B, T, Y), V is X - Y.
atai(A * B, T, V) :- atai(A, T, X), atai(B, T, Y), V is X * Y.
```

## つなぐ
```prolog
ugokasu(Moji) :-
    atom_codes(Moji, L),
    (   phrase((blanks, bunretsu(P)), L) -> true ; throw(yomenai) ),
    empty_assoc(T),
    jikko(P, T, _).
```

```
?- ugokasu('n = 5; f = 1; while n > 0 { f = f * n; n = n - 1; } print f;').
120
true
?- ugokasu('print (2 + 3) * 4 - 1;').
19
true.
?- catch(ugokasu('print y;'), E, true).
E = shiranai_hensu(y).
?- catch(ugokasu('print 1 +;'), E, true).
E = yomenai.
```

動きました。大きい整数も、Prolog の力でそのまま使えます。

```
?- ugokasu('n = 1; i = 0; while i < 100 { n = n * 2; i = i + 1; } print n;').
1267650600228229401496703205376
true
```

## 練習
`if 条件 { … }` を足してください。直すのは、`bun` に 1 つ、`jikko1` に 1 つです。

:::
`bun` の方は、`dainyu` より**上**に足します。下に足すと、`if` が変数の名前として読まれてしまいます。

```text
bun(moshi(J, L)) --> "if", blank, blanks, jouken(J), kigou("{"), bunretsu(L), kigou("}").

jikko1(moshi(J, L), T0, T) :- ( naritatsu(J, T0) -> jikko(L, T0, T) ; T = T0 ).
```
:::
