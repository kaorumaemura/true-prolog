# 3 文を読む

言葉の並びを読みとる規則が **DCG** です。`:-` のかわりに `-->` と書きます。

## 文の形を書く
```prolog
bun --> shugo, mokuteki, doushi.
shugo --> meishi, [ga].
mokuteki --> meishi, [wo].
meishi --> [neko].
meishi --> [sakana].
meishi --> [inu].
doushi --> [taberu].
doushi --> [miru].
```

「文は、主語・目的語・動詞の並び」と、そのまま書けます。`[ga]` は「ここに `ga` という言葉がある」です。`phrase` で使います。

```
?- phrase(bun, [neko, ga, sakana, wo, taberu]).
true
?- phrase(bun, [sakana, neko, ga]).
false.
```

## 意味を取り出す
引数を付けると、読んだものを項にできます。

```prolog
imi(suru(D, A, B)) --> dare(A), [ga], dare(B), [wo], suru(D).

dare(neko) --> [neko].
dare(sakana) --> [sakana].
suru(taberu) --> [taberu].
suru(miru) --> [miru].
```

```
?- phrase(imi(I), [neko, ga, sakana, wo, miru]).
I = suru(miru,neko,sakana)
?- phrase(imi(suru(taberu, sakana, neko)), Bun).
Bun = [sakana,ga,neko,wo,taberu].
```

2 つ目は逆向きです。意味をわたすと、文を作りました。

## 文字を読む
文字の並びも、同じように読めます。`"..."` はその文字、`{ }` の中はふつうのゴールです。

`3ko 100en`（1 個 100 円のものを 3 個）のような書き方を読んで、代金を出してみます。

```prolog
:- set_prolog_flag(double_quotes, codes).
:- use_module(library(dcg/basics)).

chumon(D) --> integer(K), "ko", blanks, integer(T), "en", { D is K * T }.

chumons(D) --> chumon(A), blanks, ",", blanks, !, chumons(B), { D is A + B }.
chumons(D) --> chumon(D).

daikin(Moji, D) :- atom_codes(Moji, L), phrase(chumons(D), L).
```

```
?- daikin('3ko 100en', D).
D = 300.
?- daikin('3ko 100en, 2ko 250en, 1ko 80en', D).
D = 880.
?- daikin('3ko', D).
false.
```

`library(dcg/basics)` の `integer//1` は数を、`blanks//0` は空白を読みます。`//1` は「DCG の規則で、引数が 1 個」という意味です。

## しくみ
`-->` は、読みこみのときに引数を 2 つ足した、ふつうの規則に変わります。「読む前の並び」と「読んだ残り」です。

```
?- meishi([neko, ga, naku], Nokori).
Nokori = [ga,naku]
```

`neko` を読んで、残りが `[ga,naku]` になりました。DCG は、特別な機能ではなく、書き方を短くしたものです。

## 練習
`a` が何個かあって、そのあと `b` が**同じ個数**つづく並びを読む `ab(N)` を書いてください。

:::
```prolog
ab(0) --> [].
ab(N) --> [a], ab(M), [b], { N is M + 1 }.
```

```
?- phrase(ab(N), [a, a, a, b, b, b]).
N = 3
?- phrase(ab(N), [a, a, b]).
false.
```
:::
