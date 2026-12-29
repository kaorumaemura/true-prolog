# 2 規則

事実を全部書かなくても、「こうならば、こう」と書けば、Prolog が考えて答えます。

## 規則を書く
```prolog
oya(ichiro, taro).
oya(ichiro, yuki).
oya(taro, hana).
oya(taro, ken).

sofubo(X, Z) :- oya(X, Y), oya(Y, Z).
```

最後の行が**規則**です。`:-` は「もし」と読みます。

「X は Z の祖父母。**もし** X が Y の親で、**かつ** Y が Z の親ならば。」

```
?- sofubo(ichiro, hana).
true
?- sofubo(ichiro, X).
X = hana ;
X = ken
```

`true` に `.` が付かずに止まったら、まだ答えがあるかもしれないという合図です。Enter で終わります。

「一郎は花の祖父母」とは、どこにも書いていません。規則から出てきた答えです。

## 「ちがう」を入れる
同じ親を持つ 2 人は、きょうだいです。

```prolog
kyodai(X, Y) :- oya(P, X), oya(P, Y), X \= Y.
```

`X \= Y` は「同じではない」です。これがないと、「花は花のきょうだい」という答えも出てしまいます。

```
?- kyodai(hana, X).
X = ken
```

`X \= Y` は最後に書きます。X と Y が決まってからくらべたいからです。

## 「または」は 2 行に分ける
同じ名前の規則をいくつ書いてもかまいません。上から順にためします。

```prolog
inu(pochi).
neko(tama).

pet(X) :- inu(X).
pet(X) :- neko(X).
```

```
?- pet(X).
X = pochi ;
X = tama.
```

## どうでもよいところは `_`
「子どもがいる人」は、子どもがだれかは気にしません。そういうところには `_` を書きます。

```prolog
kodomo_iru(X) :- oya(X, _).
```

```
?- kodomo_iru(taro).
true
```

ここでも `true` のあとで止まります。太郎には子どもが 2 人いるので、2 回成り立つからです。

## 練習
`oji(X, Y)`（X は Y の親のきょうだい）を書いて、`hana` のおじ・おばを聞いてください。

:::
```prolog
oji(X, Y) :- oya(P, Y), kyodai(X, P).
```

```
?- oji(X, hana).
X = yuki
```
:::
