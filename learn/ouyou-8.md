# 8 日本語の質問に答える

中級 3 課の DCG と、中級 6 課のデータベースをつなぎます。日本語で聞くと、日本語で答えるプログラムです。

## 知っていること
沖縄本島の 4 つの市を、南から順に番号で並べます。

```prolog
:- set_prolog_flag(double_quotes, codes).

machi('糸満', 1).
machi('那覇', 2).
machi('沖縄市', 3).
machi('名護', 4).

kita(X, Y) :- machi(X, A), machi(Y, B), A > B.
```

名前は `' '` でかこみました。`"..."` は、DCG で文字の並びとして使います。

## 4 つに分ける
| 段 | すること | 例 |
|---|---|---|
| 読む | 文 → 意味 | 「名護は那覇より北ですか」→ `hai_iie(kita(名護, 那覇))` |
| さがす | 意味 → 答え | 成り立つ |
| 書く | 答え → 文 | 「はい」 |
| つなぐ | 全部を順に | |

大事なのは、まん中に**意味**を置くことです。文の言い方がふえても「さがす」は変わらず、データがふえても「読む」は変わりません。

## 読む
日本語には、言葉の間に空白がありません。町の名前は、`machi` の表から順に当てはめて見つけます。

```prolog
basho(X) --> { machi(X, _), atom_codes(X, L) }, L.

muki(X, Y, kita(X, Y)) --> "北".
muki(X, Y, kita(Y, X)) --> "南".

toi(hai_iie(I))        --> basho(X), "は", basho(Y), "より", muki(X, Y, I), desuka.
toi(dochira(X, Y, Z, I)) -->
    basho(X), "と", basho(Y), "では", ( "どちら" ; "どっち" ), "が", muki(Z, W, I), desuka,
    { hoka(X, Y, Z, W) }.
toi(zenbu(X, I))       --> basho(Y), "より", muki(X, Y, I), ( "は" ; "の町は" ), ( "どこ" ; "" ), desuka.
toi(ichiban(X, Y, I))  --> ( "いちばん" ; "一番" ), muki(Y, X, I), "はどこ", desuka.

hoka(X, Y, Z, W) :- ( Z = X, W = Y ; Z = Y, W = X ).

desuka --> ( "ですか" ; "" ), ( "？" ; "?" ; "" ).
```

- `muki` は、「北」と「南」を、どちらも `kita` を使った意味に直します。「南」は、X と Y を入れかえた `kita` です
- `;` は「または」です。`""` は、何もなくてもよいことを表します

```
?- atom_codes('名護は那覇より北ですか', _L), phrase(toi(I), _L).
I = hai_iie(kita(名護,那覇))
?- atom_codes('糸満は那覇より南？', _L), phrase(toi(I), _L).
I = hai_iie(kita(那覇,糸満))
```

「南」で聞いても、意味は `kita` だけで表されています。

## さがす
```prolog
sagasu(hai_iie(I), K) :- ( call(I) -> K = hai ; K = iie ).
sagasu(dochira(X, Y, Z, I), K) :-
    ( X \== Y, call(I) -> K = machi([Z]) ; K = onaji ).
sagasu(zenbu(X, I), machi(L)) :- findall(X, call(I), L).
sagasu(ichiban(X, Y, I), machi(L)) :-
    findall(X, ( machi(X, _), \+ ( machi(Y, _), call(I) ) ), L).
```

意味の `I` は、`kita(X, Y)` という項です。Prolog では項をそのまま `call` で動かせるので、意味がそのまま質問になります。

「いちばん北」は、初級 7 課と同じで、「それより北がない町」です。

## 書く、つなぐ
```prolog
kaku(hai) :- writeln('はい。').
kaku(iie) :- writeln('いいえ。').
kaku(onaji) :- writeln('同じ町です。').
kaku(machi([])) :- !, writeln('ありません。').
kaku(machi(L)) :- atomic_list_concat(L, '、', M), format("~wです。~n", [M]).

kiku(Bun) :-
    atom_codes(Bun, L),
    (   phrase(toi(I), L) -> sagasu(I, K), kaku(K)
    ;   writeln('すみません、分かりません。')
    ).
```

```
?- kiku('名護は那覇より北ですか？').
はい。
true.
?- kiku('那覇より北の町はどこですか').
沖縄市、名護です。
true.
?- kiku('糸満と沖縄市ではどっちが南？').
糸満です。
true.
?- kiku('いちばん南はどこですか').
糸満です。
true.
?- kiku('名護より北はどこ').
ありません。
true.
?- kiku('今日の天気は').
すみません、分かりません。
true.
```

最後のように、分からないときに**分からないと言う**ことも大切です。

## 文の言い方をふやす
言い方を 1 つふやすのは、`toi` に 1 行足すだけです。でも、日本語の言い方には、きりがありません。

この方法で作ったものは、書いた言い方にしか答えられません。そのかわり、答えはかならずデータから出たもので、どうしてその答えになったのかを、たどれます。まちがえては困るところでは、いまでも役に立つ作り方です。

## 練習
「那覇と名護の間はどこですか」に答えられるようにしてください。意味を `aida(X, Y)` とします。

:::
足すのは、読む規則 1 つと、さがす規則 1 つです。`toi` と `sagasu` の中へ、それぞれ足します。

```text
toi(aida(X, Y)) --> basho(X), "と", basho(Y), "の間は", ( "どこ" ; "" ), desuka.

sagasu(aida(X, Y), machi(L)) :-
    findall(Z, ( kita(Z, X), kita(Y, Z) ; kita(Z, Y), kita(X, Z) ), L).
```
:::
