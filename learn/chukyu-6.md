# 6 表をつないで聞く

たくさんの事実を持った Prolog は、そのまま小さいデータベースになります。表をいくつかに分け、規則でつなぎます。

## 表に分ける
図書室の貸し出しを例にします。

```prolog
% hon(番号, 題, 種類)
hon(1, umi_no_zukan, zukan).
hon(2, hoshi_no_zukan, zukan).
hon(3, denshi_kousaku, gijutsu).
hon(4, ryouri_nyumon, seikatsu).
hon(5, hanada_nyumon, gijutsu).

% hito(番号, 名前, 学年)
hito(a, yuki, 3).
hito(b, ken, 5).
hito(c, mei, 3).

% kashi(本, 人, 借りた日, 返した日か mada)
kashi(1, a, 3, 10).
kashi(3, b, 5, mada).
kashi(1, c, 12, mada).
kashi(2, a, 12, 15).
kashi(5, b, 14, mada).
```

貸し出しの表には、題や名前を書かず、**番号だけ**を書きます。題を直すときに、1 か所ですむからです。

## つなぐ
同じ変数を書けば、表がつながります。

```
?- kashi(H, P, _, mada), hon(H, Dai, _), hito(P, Namae, _).
H = 3,
P = b,
Dai = denshi_kousaku,
Namae = ken ;
H = 1,
P = c,
Dai = umi_no_zukan,
Namae = mei ;
H = 5,
P = b,
Dai = hanada_nyumon,
Namae = ken.
```

よく使うつなぎ方は、規則にして名前を付けます。

```prolog
kashidashi_chu(Dai, Namae, Hi) :-
    kashi(H, P, Hi, mada), hon(H, Dai, _), hito(P, Namae, _).
```

## 「ない」を聞く
```prolog
tana_ni_aru(H, Dai) :- hon(H, Dai, _), \+ kashi(H, _, _, mada).
karitenai(Namae)    :- hito(P, Namae, _), \+ kashi(_, P, _, mada).
ninki_nashi(Dai)    :- hon(H, Dai, _), \+ kashi(H, _, _, _).
```

```
?- findall(D, tana_ni_aru(_, D), L).
L = [hoshi_no_zukan,ryouri_nyumon].
?- karitenai(N).
N = yuki
?- ninki_nashi(D).
D = ryouri_nyumon
```

`tana_ni_aru` では `mada`、`ninki_nashi` では `_` です。「いま借りられていない」と「一度も借りられていない」の差が、1 語の差になります。

どれも、`\+` の前で本や人を決めています。初級 3 課の「`\+` の中の変数は先に決める」を思い出してください。

## 「全部」を聞く
「3 年生の**全部**が借りたことのある本」は、「借りたことのない 3 年生が**いない**本」と言いかえます。

```prolog
minna_karita(Gakunen, Dai) :-
    hon(H, Dai, _),
    \+ ( hito(P, _, Gakunen), \+ kashi(H, P, _, _) ).
```

```
?- findall(D, minna_karita(3, D), L).
L = [umi_no_zukan].
?- findall(D, minna_karita(6, D), L).
L = [umi_no_zukan,hoshi_no_zukan,denshi_kousaku,ryouri_nyumon,hanada_nyumon].
```

2 つ目に気をつけてください。6 年生は 1 人もいないので、「借りたことのない 6 年生」もいません。だから**全部の本**が合ってしまいます。まちがいではなく、「全部」という言葉の性質です。いやなら、`hito(_, _, Gakunen)` がいることも条件に足します。

## 分けて数える
```
?- setof(S-N, aggregate_all(count, hon(_, _, S), N), L).
L = [_G321-5].
?- bagof(D, H^hon(H, D, S), L).
S = gijutsu,
L = [denshi_kousaku,hanada_nyumon] ;
S = seikatsu,
L = [ryouri_nyumon] ;
S = zukan,
L = [umi_no_zukan,hoshi_no_zukan].
```

1 つ目は、思った答えになりません。種類 S を決めないまま数えたので、全部の本が 1 つにまとまりました。種類を先に 1 つずつ決めます。

```prolog
kazu(S, N) :-
    setof(X, H^D^hon(H, D, X), Ss),
    member(S, Ss),
    aggregate_all(count, hon(_, _, S), N).
```

```
?- findall(S-N, kazu(S, N), L).
L = [gijutsu-2,seikatsu-1,zukan-2].
```

## まとめ
| 聞きたいこと | 書き方 |
|---|---|
| 両方に合う | 同じ変数でつなぐ |
| 〜がない | `\+`（変数は先に決める） |
| 全部が〜 | 〜でないものがない（`\+` を 2 回） |
| いちばん〜 | それより上がない |
| 〜ごとに | 先に `setof` で種類を出す |

## 練習
14 日の時点で、7 日より長く借りている人を出す `okure(Kyou, Namae, Dai)` を書いてください。

:::
```prolog
okure(Kyou, Namae, Dai) :-
    kashidashi_chu(Dai, Namae, Hi),
    Kyou - Hi > 7.
```

```
?- findall(N-D, okure(14, N, D), L).
L = [ken-denshi_kousaku].
```

`Kyou - Hi > 7` のように、くらべる記号の両側には、そのまま式を書けます。
:::
