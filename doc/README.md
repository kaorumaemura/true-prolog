# true-prolog のマニュアル

true-prolog 0.1 の使い方です。Prolog のことばそのものの勉強より、**この処理系でどう動くか**を中心に書いています。

| 章 | 中身 |
|---|---|
| [1 はじめに](01-hajimeru.md) | 作り方・起動・質問・終わり方 |
| [2 プログラムを動かす](02-program.md) | 読みこみ・起動のオプション・終了コード |
| [3 項と文字](03-moji.md) | アトム・文字列・変換・`format` |
| [4 計算](04-keisan.md) | 大きい整数・分数・小数・計算の関数 |
| [5 リストと「集める」](05-list.md) | リスト・`maplist`・`findall`・並べかえ・表 |
| [6 おぼえる](06-oboeru.md) | `assertz`・グローバル変数・tabling |
| [7 流れとエラー](07-nagare.md) | もし〜なら・カット・例外・あとしまつ |
| [8 入出力](08-nyushutsuryoku.md) | 画面・ファイル・時刻 |
| [9 文を読む（DCG）](09-dcg.md) | `-->`・`phrase`・便利な部品 |
| [10 制約](10-seiyaku.md) | `dif`・`freeze`・整数の制約（clpfd） |
| [11 モジュール](11-module.md) | 分けて書く・`use_module` |
| [12 決まりと上限](12-kimari.md) | `--iso`・SWI-Prolog とのちがい・まだないもの・上限 |
| [13 述語の一覧](13-ichiran.md) | 使える述語の全部 |

- 黒い画面の例は、全部この処理系で動かして確かめています（`python3 doc/check.py`）
- `名前/数` は述語の書き方です。`append/3` は「引数が 3 個の `append`」という意味です
