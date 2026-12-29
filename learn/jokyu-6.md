# 6 大きいプログラム

100 行までは、思いつくまま書けます。1000 行になると、分け方と守り方が要ります。

## ファイルに分ける
**モジュール**は、外に見せる述語を決めたファイルです。たとえば `zaiko.pl` を、こう始めます。

```text
:- module(zaiko, [ireru/2, dasu/2, nokori/2]).

:- dynamic tana/2.

ireru(H, N) :- nokori(H, K), K1 is K + N, kaeru(H, K1).
dasu(H, N) :- nokori(H, K), K >= N, K1 is K - N, kaeru(H, K1).

nokori(H, K) :- ( tana(H, K0) -> K = K0 ; K = 0 ).

kaeru(H, K) :- retractall(tana(H, _)), assertz(tana(H, K)).
```

使う方は、読みこんで呼ぶだけです。

```text
:- use_module(zaiko).

asa :- ireru(ringo, 10), dasu(ringo, 3).
```

`tana` と `kaeru` は、外からは見えません。同じ名前を別のファイルで使っても、まざりません。

分けるときの目安です。

- **変わる理由が同じもの**を、1 つのファイルに入れます
- 外に見せる述語は、少ないほどよいです
- `assertz` で変えるデータは、1 つのモジュールだけがさわります

## 入り口で調べる
まちがった値は、中まで入ってから止まると、原因が分かりにくくなります。入り口で止めます。

```prolog
:- dynamic zandaka/1.
zandaka(1000).

hiku(N) :-
    must_be(positive_integer, N),
    zandaka(Z),
    (   Z >= N -> true
    ;   throw(error(tarinai(Z, N), hiku/1))
    ),
    Z1 is Z - N,
    retractall(zandaka(_)),
    assertz(zandaka(Z1)).
```

```
?- hiku(300), zandaka(Z).
Z = 700.
?- catch(hiku(abc), error(E, _), true).
E = type_error(positive_integer,abc).
?- catch(hiku(-5), error(E, _), true).
E = type_error(positive_integer,-5).
?- catch(hiku(9999), error(E, _), true).
E = tarinai(700,9999).
```

調べるのを全部すませてから、最後にデータを変えています。途中で止まっても、中途半端な状態が残りません。

## 失敗とエラーを使い分ける
| 起きたこと | 使うもの | 例 |
|---|---|---|
| 答えが「ない」 | 失敗（`false`） | その品物は表にない |
| 使い方がまちがっている | `throw` | 金額に文字が来た |
| 続けられない | `throw` | ファイルが開けない |

「ない」をエラーにすると、ほかの答えをさがせなくなります。まちがいを失敗にすると、だれも気づきません。

`catch` は、**どうすればよいか分かる場所**でだけ使います。

```prolog
tameshi(G) :-
    catch(( G -> true ; writeln('できませんでした') ),
          error(E, _),
          ( print(E), nl )).
```

```
?- tameshi(hiku(9999)).
tarinai(1000,9999)
true.
?- tameshi(member(x, [a, b])).
できませんでした
true.
```

## 後もどりする「状態」
データをたくさん変えるプログラムでは、`assertz` のかわりに、状態を引数でわたす方が安全です。途中で失敗すれば、自動で元にもどります。

```prolog
okuru(Kara, Made, N, T0, T) :-
    get_assoc(Kara, T0, A), A >= N,
    get_assoc(Made, T0, B),
    A1 is A - N, B1 is B + N,
    put_assoc(Kara, T0, A1, T1),
    put_assoc(Made, T1, B1, T).
```

```
?- list_to_assoc([ken-500, mei-100], _T0), okuru(ken, mei, 200, _T0, _T1), assoc_to_list(_T1, L).
L = [ken-300,mei-300].
?- list_to_assoc([ken-500, mei-100], _T0), okuru(ken, sora, 200, _T0, _T1).
false.
```

2 つ目は、相手がいないので失敗しました。`assertz` で書いていたら、ken の 200 円だけがへって、どこかへ消えていたかもしれません。

## 起動の形
コマンドとして動かすときは、`main` を作ります。

```text
:- initialization(main, main).

main :-
    current_prolog_flag(argv, Args),
    (   Args = [F] -> shori(F)
    ;   format(user_error, "使い方: ./tpl shori.pl ファイル~n", []), halt(2)
    ).
```

`initialization(main, main)` にすると、`main` が終わったところで止まり、エラーなら終わりのコードが 0 でなくなります。くわしくは[マニュアルの 2 章](02-program.md)にあります。

## 直す前に、試験を足す
不具合を見つけたら、直す前に、その不具合で失敗する試験を書きます。直したあとで試験が通れば、直ったことが分かり、二度と同じまちがいにもどりません。

試験は 3 種類そろえます。

- ふつうの場合
- はし（空のリスト・0・1 つだけ）
- まちがった使い方（正しいエラーになるか）

## 練習
`okuru` は、N がマイナスだと、相手からお金を取れてしまいます。直してください。

:::
```prolog
okuru2(Kara, Made, N, T0, T) :-
    must_be(positive_integer, N),
    okuru(Kara, Made, N, T0, T).
```

```
?- list_to_assoc([ken-500, mei-100], _T0), catch(okuru2(ken, mei, -50, _T0, _), error(E, _), true).
E = type_error(positive_integer,-50).
```
:::

## 上級はここまで
[応用](ouyou.md)では、ここまでの道具を全部使って、人工知能の基本の問題を解きます。
