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

矢印キーで前の質問を呼びもどす機能は、まだありません。
