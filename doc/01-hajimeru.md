# 1 はじめに

true-prolog は、C で書いた Prolog 処理系です。ISO の規格（ISO/IEC 13211-1）に合わせ、規格にないものは SWI-Prolog に合わせています。

## 用意するもの
Linux と、`gcc`・`make`・GMP（大きい数を計算する部品）が要ります。64 ビット用です。

```sh
sudo apt install gcc make libgmp-dev
```

パソコン（x86-64 の Debian 13）と、ラズパイ 5（64 ビット）で動くことを確かめています。Windows と Mac では試していません。

## 作る
```sh
cd true-prolog
make          # tpl ができる
make test     # 正しく動くかの試験（全部 OK と出ればよい）
```

- できた `tpl` は、`lib/` フォルダと同じ場所に置いて使います（`lib/` にライブラリがあります）
- どこからでも `tpl` で呼びたいときは、リンクを作ります。リンクなら `lib/` も見つかります

```sh
ln -s ~/true-prolog/tpl ~/.local/bin/tpl
```

## 起動して質問する
つぎの中身を `rei.pl` という名前で保存します。

```prolog
parent(taro, ichiro).
parent(taro, hanako).
parent(ichiro, ken).

grandparent(X, Z) :- parent(X, Y), parent(Y, Z).
```

- `parent(taro, ichiro)` は「太郎は一郎の親」と読みます
- 最後の行は「X は Z の祖父母。もし X が Y の親で、Y が Z の親ならば」と読みます。ちょうど 2 代上です
- 何代でもさかのぼる「先祖」は、自分をもう一度呼ぶ書き方になります（[初級の 1 課](shokyu-1.md)）

`./tpl rei.pl` で起動すると、`?- ` が出ます。質問を書いて、最後に `.` を付けて Enter を押します。

```
?- parent(taro, ichiro).
true
?- parent(taro, X).
X = ichiro ;
X = hanako.
?- grandparent(taro, Z).
Z = ken
?- parent(ken, X).
false.
```

| 画面 | 意味 |
|---|---|
| `true.` | はい |
| `false.` | いいえ（または、もう答えがない） |
| `X = ichiro` で止まる | ほかにも答えがあるかもしれない。つぎを見るなら `;` と Enter、もういいなら Enter だけ |
| `true` で止まる | はい。ほかの道も残っている。同じように `;` か Enter |

- 質問の終わりの `.` を忘れると、つづきを待ちます。あわてずに `.` と Enter を押します
- 大文字か `_` で始まる名前は変数です。`_` で始まる変数は、答えに出ません

## 止める・終わる
| したいこと | やり方 |
|---|---|
| 終わる | `halt.` か Ctrl-D |
| 動きつづけるのを止める | Ctrl-C（`% interrupted` と出て `?- ` にもどる） |

## 前の質問を呼びもどす・直す
↑ を押すと、前に打った質問がもう一度出ます。直したいところだけ直して、Enter を押します。

| キー | すること |
|---|---|
| ↑ ↓ | 前の質問・つぎの質問を出す |
| ← → | 1 字ずつ動く（Ctrl といっしょなら 1 語ずつ） |
| Home・End（Ctrl-A・Ctrl-E） | 行のはじめ・終わりへ動く |
| Backspace・Delete | 左の字・今の字を消す |
| Ctrl-U・Ctrl-K | 行のはじめまで・終わりまで消す |
| Ctrl-W | 左の 1 語を消す（空白まで） |
| Ctrl-L | 画面をきれいにする |
| Ctrl-C | 打ちかけの質問をやめる |
| Ctrl-D | 何も打っていなければ終わる。打ちかけなら今の字を消す |

- 何行かに分けて打った質問は、1 行にまとまって出ます（`%` のコメントや、行をまたぐ引用があるときは、1 行ずつ出ます）
- 覚えているのは、終わるまでです。`halt.` で終わると消えます
- パイプやファイルから質問をわたすときと、環境変数 `TERM` が `dumb` か空のときは、使えません
