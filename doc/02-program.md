# 2 プログラムを動かす

## 読みこむ
| 書き方 | 動き |
|---|---|
| `./tpl a.pl b.pl` | 起動するときに読みこむ |
| `?- consult('a.pl').` | あとから読みこむ。もう一度読むと、前の中身と入れかわる |
| `?- [a].` | 同じ。`.pl` は書かなくてよい |
| `?- [user].` | 画面から節を書く。`end_of_file.` か Ctrl-D で終わる |
| `:- ensure_loaded(a).` | まだのときだけ読みこむ |
| `:- include(a).` | そのファイルの中身を、その場所に書いたのと同じにする |

```
?- [user].
|: suki(taro, ringo).
|: suki(hanako, mikan).
|: end_of_file.
true.
?- suki(X, mikan).
X = hanako.
```

- ファイルの字は UTF-8 です。日本語の名前も使えます（`'東京'`、`東京` のどちらでも）
- 直したら、もう一度 `?- [a].` で読みなおします

## 起動のオプション
| オプション | 意味 |
|---|---|
| `-q` | はじめの版の表示を出さない |
| `-g ゴール` | そのゴールを動かす |
| `-t halt` | 動かしたあと、質問の画面にしないで終わる |
| `--iso` | 規格どおりのきびしい読み方にする（[12 章](12-kimari.md)） |

**書いた順に動きます。** ファイルは `-g` より前に、`--iso` はファイルより前に書きます。

```sh
./tpl -q rei.pl -g main -t halt
```

`-t` のうしろに書けるのは `halt` だけです。

## プログラムに引数をわたす
`:- initialization(main, main).` と書くと、全部読みおわってから `main` を動かして終わります。`main` を引数 1 個で作ると、引数がアトムのリストで届きます。

```text
:- initialization(main, main).

main(Args) :- format("引数は ~w です~n", [Args]).
```

```sh
./tpl aisatsu.pl taro 3      # 引数は [taro,3] です
```

- 最初のファイルのあとに書いたものが引数です。`.pl` で終わる、本当にあるファイルは読みこまれます
- `-q`・`-g`・`-t`・`--iso` は tpl が使います。引数としてわたすときは、前に `--` を書きます（`./tpl a.pl -- -q`）
- どこからでも `current_prolog_flag(argv, X)` で見られます
- 数もアトムで届きます。`atom_number/2` で数にします
- `--name=taro` のような引数を分けるには `argv_options/3` があります

## スクリプトにする
1 行目に `#!` を書いて `chmod +x` すると、そのまま動かせます。`tpl` が PATH にあることが必要です（[1 章](01-hajimeru.md)のリンク）。

```text
#!/usr/bin/env tpl
:- initialization(main, main).

main(Args) :- format("引数は ~w です~n", [Args]).
```

```sh
chmod +x aisatsu
./aisatsu taro -q            # 引数は [taro,-q] です
```

`#!` のあるファイルのあとに書いたものは、`-q` なども全部プログラムに届きます。

## 終了コード
| 数 | 意味 |
|---|---|
| 0 | ふつうに終わった |
| 1 | `-g` のゴールか `main` が失敗した |
| 2 | `-g` のゴールか `main` でエラーが起きた |
| n | `halt(n)` で終わった |

## 1 歩ずつ動かす（`trace`）
答えが思ったのとちがうときは、`trace` で動きを 1 歩ずつ見ます。

```prolog
oya(ichiro, taro).
oya(taro, hana).
sofubo(X, Z) :- oya(X, Y), oya(Y, Z).
```

```
?- trace, sofubo(ichiro, X).
   Call: (1) sofubo(ichiro,_G259) ?
   Call: (2) oya(ichiro,_G729) ?
   Exit: (2) oya(ichiro,taro) ?
   Call: (2) oya(taro,_G259) ?
   Exit: (2) oya(taro,hana) ?
   Exit: (1) sofubo(ichiro,hana) ?
X = hana.
```

`?` で止まるたびに Enter を押すと、つぎへ進みます。`(2)` は呼び出しの深さです。

| 表示 | 意味 |
|---|---|
| `Call` | これから調べる |
| `Exit` | 成り立った |
| `Redo` | もどってきて、ほかの答えをさがす |
| `Fail` | 成り立たなかった |
| `Exception` | エラーになった |

`?` のところで、つぎのキーを 1 つ押すと、ほかの動きになります（Enter はいりません）。

| キー | 動き |
|---|---|
| Enter・空白・`c` | 1 歩進む |
| `s` | そのゴールが終わるまで、中を見せずに進む |
| `l` | 見はっている述語（`spy`）まで進む。なければ最後まで動く |
| `r` | そのゴールをもう一度やり直す（`Exit`・`Fail` のとき） |
| `f` | 成り立たなかったことにする（`Call`・`Exit` のとき） |
| `g` | どこから呼ばれて、ここに来たか（道すじ）を見る |
| `w` | `...` で省かれたところも、全部見る |
| `n` | 見るのをやめて、最後まで動かす |
| `a`・Ctrl-C | 質問をやめて `?- ` にもどる |
| ほかのキー | キーの説明を出す |

- `trace` を使ったあとは、つぎの質問も 1 歩ずつになり、`[trace] ?- ` と出ます。`notrace.` でやめます
- `spy(oya/2).` とすると、`oya` のところだけで止まります。印は `[debug] ?- ` です。`nospyall.` で全部はずします
- 見えるのは、自分で書いた述語の中です。`append/3` などのライブラリは、呼び出しと答えだけが出ます。`findall/3` や `maplist/3` にわたしたゴールは、中も見えます
- 見ている間はおそくなります。使わないときの速さは変わりません

### とちゅうから見る
長いプログラムは、見たいところに `trace` を書くと、そこから 1 歩ずつになります。条件をつけることもできます。

```prolog
bai(X) :- ( X > 2 -> trace ; true ), Y is X * 2, write(Y), nl.
```

```
?- bai(1).
2
true.
?- bai(3).
   Call: (1) _G280 is 3*2 ?
   Exit: (1) 6 is 3*2 ?
   Call: (1) write(6) ?
6   Exit: (1) write(6) ?
   Call: (1) nl ?

   Exit: (1) nl ?
true.
```

- このあとは `[trace] ?- ` と出ます。`notrace.` でやめます
- `notrace` をプログラムに書くと、そこで見るのをやめます。直しおわったら、書いた `trace` は消してください
- 深さは `trace` のところから 1 と数えます。`g` の道すじも、そこから先だけです
- `trace` を書いた述語が終わって、呼んだ側にもどったあとは、`is` や `write` などの組みこみ述語が出ないことがあります。自分で書いた述語は出ます

## ファイルの中の命令
`:-` で始まる行は、読みこみの途中で動きます。

```prolog
:- dynamic kazu/1.
:- initialization(aisatsu).

kazu(1).

aisatsu :- write('読みこみが終わりました'), nl.
```

```
読みこみが終わりました
?- kazu(X).
X = 1.
```

| 命令 | 意味 |
|---|---|
| `:- dynamic kazu/1.` | 動いている間に足したり消したりする述語 |
| `:- discontiguous kazu/1.` | 同じ述語の節を、はなれた場所に書く |
| `:- initialization(G).` | ファイルを読みおわってから `G` を動かす |
| `:- initialization(main, main).` | 全部読みおわってから `main` を動かして、終わる |
| `:- use_module(library(clpfd)).` | ライブラリを使う |
| `:- set_prolog_flag(F, V).` | 設定を変える（[12 章](12-kimari.md)） |
| `:- op(P, T, 名前).` | 演算子を作る |
| `:- if(G).` `:- elif(G).` `:- else.` `:- endif.` | 条件で読む場所をえらぶ |

`append/3` や `maplist/3` などは、`use_module` を書かなくても、呼んだときに自動で読みこまれます。自動で読まれないのは `clpfd`・`dcg/basics`・`dcg/high_order` です。

## 注意が出たとき
```
Warning: rei.pl:4: Singleton variables: [Y]
```

**1 回しか使っていない変数がある**という意味です。書きまちがいのことが多いので、確かめます。わざとなら `_Y` か `_` にすると出なくなります。

## 中身を見る・時間を測る
```
読みこみが終わりました
?- assertz(iro(aka)), assertz((iro(X) :- X == ao)), listing(iro/1).
:- dynamic iro/1.

iro(aka).
iro(A) :-
    A == ao.

true.
?- current_op(P, T, mod).
P = 400,
T = yfx
```

- `listing/1` は、自分で書いた述語を見せます。組み込みやライブラリの述語では何も出ません。変数の名前は `A`・`B` に変わります
- 時間は `time(ゴール)` で見ます。推論の数・秒・1 秒あたりの推論の数（Lips）が出ます
- プログラムの中で時間を使うときは `statistics(runtime, [T|_])` で測ります（始めてからのミリ秒）。前とあとの差をとります
