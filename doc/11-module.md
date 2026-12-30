# 11 モジュール

ファイルごとに名前を分けるしくみです。中だけで使う述語が、ほかのファイルとぶつかりません。SWI-Prolog と同じ書き方です（ISO の第 2 部の形ではありません）。

`kazu.pl`:

```text
:- module(kazu, [nibai/2]).

nibai(X, Y) :- kakeru(X, 2, Y).
kakeru(X, Y, Z) :- Z is X * Y.     % 外からは見えない
```

使う方:

```text
:- use_module(kazu).

main :- nibai(21, X), print(X), nl.
```

| 書き方 | 意味 |
|---|---|
| `:- module(名前, [公開する述語])` | ファイルの**最初**に書く |
| `:- use_module(kazu).` | 公開したものを全部使う |
| `:- use_module(kazu, [nibai/2]).` | 決めたものだけ使う |
| `:- use_module(library(clpfd)).` | `lib/` にあるライブラリを使う |
| `:- reexport(kazu).` | 使って、さらに外へも公開する |
| `kazu:kakeru(1, 2, X)` | 公開していないものを、名前を付けて呼ぶ |

- 何も書かないファイルは `user` モジュールに入ります
- 引数にゴールを受けとる述語を公開するときは `:- meta_predicate yaru(0).` を書きます。`0` は「呼ぶゴール」、`1` は「引数を 1 つ足して呼ぶ」、`?` はふつうの引数です
- 自分のファイルで `append/3` のような名前を作っても大丈夫です。自分のファイルでは自分のものが使われ、ライブラリの中は元のものを使いつづけます

## いつものライブラリ
| 名前 | 中身 |
|---|---|
| `lists`・`apply`・`yall` | リスト・`maplist` の仲間・`>>` |
| `aggregate`・`solution_sequences` | 数える・最初の n 個など |
| `assoc`・`rbtrees`・`pairs`・`heaps`・`ordsets`・`nb_set`・`ugraphs` | 表・集まり・グラフ |
| `readutil`・`pure_input`・`strings`・`dcg/basics`・`dcg/high_order` | 読む |
| `clpfd` | 整数の制約 |
| `complex` | 複素数の計算（[4 章](04-keisan.md)） |
| `random`・`date`・`gensym`・`base64`・`ansi_term` | 乱数・日付・名前作り・変換・色 |
| `option`・`error`・`debug`・`main` | プログラムを書く助け |
| `terms`・`occurs`・`varnumbers`・`prolog_code`・`ctypes` | 項や文字を調べる |
| `edinburgh`・`backcomp`・`charsio`・`codesio` | 古い書き方のため |
