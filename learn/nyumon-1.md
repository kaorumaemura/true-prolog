# 1 事実と質問

ふつうのプログラムには「やり方」を書きます。Prolog には「知っていること」を書きます。あとは質問すれば、Prolog が答えをさがします。

## 事実を書く
だれが何を好きかを書いてみます。

```prolog
suki(taro, ramen).
suki(taro, soba).
suki(hanako, ramen).
suki(ken, curry).
```

1 行が 1 つの**事実**です。`suki(taro, ramen)` は「太郎はラーメンが好き」と読むことにします。どう読むかは、書く人が決めます。

- 名前は**小文字**で始めます
- 行の最後に `.` を付けます。忘れやすいところです

## 質問する
`rei.pl` に保存して `./tpl rei.pl` で起動し、`?- ` のうしろに質問を打ちます。

```
?- suki(taro, soba).
true.
?- suki(ken, soba).
false.
```

`true` は「はい」、`false` は「いいえ」です。くわしく言うと、`false` は「書いてあることからは、そうだと言えない」という意味です。

打ちまちがえたときは、↑ を押すと前の質問が出ます。← → で動いて、直して Enter を押します。

## 変数でたずねる
**大文字**で始まる名前は変数です。「何か」の置き場所だと思ってください。

```
?- suki(taro, X).
X = ramen ;
X = soba.
?- suki(X, ramen).
X = taro ;
X = hanako
```

答えが出て止まったら、`;` と Enter を押すと、つぎの答えをさがします。もういらないときは Enter だけです。

同じ事実から、「太郎は何が好きか」も「ラーメンが好きなのはだれか」も聞けました。これが Prolog のおもしろいところです。

## 2 つのことを同時に聞く
`,` は「かつ」です。太郎も花子も好きなものを聞きます。

```
?- suki(taro, X), suki(hanako, X).
X = ramen
```

同じ `X` には、同じものが入ります。

## 練習
1. `ken` が好きなものを聞いてください
2. 全部の組を順に出してください

:::
```
?- suki(ken, X).
X = curry.
?- suki(Dare, Nani).
Dare = taro,
Nani = ramen ;
Dare = taro,
Nani = soba ;
Dare = hanako,
Nani = ramen ;
Dare = ken,
Nani = curry.
```
:::
