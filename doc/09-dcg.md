# 9 文を読む（DCG）

`-->` は、文字や言葉の並びを読む規則です。`phrase/2` で使います。

```prolog
:- set_prolog_flag(double_quotes, codes).
:- use_module(library(dcg/basics)).

shiki(X) --> kou(A), shiki1(A, X).
shiki1(A, X) --> "+", !, kou(B), { C is A + B }, shiki1(C, X).
shiki1(A, X) --> "-", !, kou(B), { C is A - B }, shiki1(C, X).
shiki1(X, X) --> [].

kou(X) --> inshi(A), kou1(A, X).
kou1(A, X) --> "*", !, inshi(B), { C is A * B }, kou1(C, X).
kou1(X, X) --> [].

inshi(X) --> integer(X), !.
inshi(X) --> "(", shiki(X), ")".

keisan(Moji, X) :- atom_codes(Moji, L), phrase(shiki(X), L).
```

```
?- keisan('2+3*(4-1)', X).
X = 11.
?- keisan('2+', X).
false.
```

| 書き方 | 意味 |
|---|---|
| `"abc"` | その文字が並んでいる |
| `[X]` | 何か 1 つ |
| `[]` | 何も読まない |
| `{ G }` | 読まずに、ふつうのゴールを動かす |
| `A, B`・`A ; B` | つづけて・または |
| `\+ A` | A が読めない |
| `call(G)` | G に残りをわたす |

## 部品
`library(dcg/basics)` は文字コードの並びを読む部品です。

| 部品 | 読むもの |
|---|---|
| `integer//1`・`number//1`・`float//1` | 数 |
| `digits//1`・`xinteger//1` | 数字の並び・16 進数 |
| `blanks//0`・`whites//0`・`blank//0` | 空白と改行の並び・空白だけの並び・空白 1 つ |
| `string//1`・`string_without//2` | できるだけ短く・その文字が出るまで |
| `nonblanks//1` | 空白でないものの並び |
| `eos//0`・`remainder//1` | 終わり・残り全部 |

`library(dcg/high_order)` には `sequence//3`（区切りのある並び）などがあります。

```prolog
:- use_module(library(dcg/high_order)).

csv(L) --> sequence(integer, ",", L).
```

```
?- atom_codes('10,20,30', C), phrase(csv(_L), C), X = _L.
C = [49,48,44,50,48,44,51,48],
X = [10,20,30].
```

言葉の並びも読めます。

```prolog
bun(suru(D, M)) --> [D], [ga], [M], [wo], [taberu].
```

```
?- phrase(bun(X), [neko, ga, sakana, wo, taberu]).
X = suru(neko,sakana).
?- phrase(bun(suru(inu, niku)), L).
L = [inu,ga,niku,wo,taberu].
```

ファイルを直接読むときは `phrase_from_file/2` です。
