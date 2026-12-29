# 7 作品: 家計簿

初級の仕上げに、毎日使えそうな家計簿を作ります。ここまでの道具だけで書けます。

## 1 行に何を入れるか
はじめに決めるのは、データの形です。1 回の買い物を 1 行にします。

```prolog
% kaimono(月, 日, 種類, 金額)
kaimono(12, 1, shokuhi, 2400).
kaimono(12, 3, gasorin, 5200).
kaimono(12, 5, shokuhi, 3100).
kaimono(12, 8, shumi, 4800).
kaimono(12, 12, shokuhi, 1900).
kaimono(12, 20, gasorin, 4900).
kaimono(12, 24, shumi, 3000).

yosan(shokuhi, 10000).
yosan(gasorin, 10000).
yosan(shumi, 6000).
```

合計は書きません。**計算できるものは、書かない**のが決まりです。両方書くと、片方だけ直したときに食いちがいます。

## 合計を出す
```prolog
shurui(S) :- yosan(S, _).

goukei(Tsuki, S, G) :-
    shurui(S),
    aggregate_all(sum(K), kaimono(Tsuki, _, S, K), G).

zenbu(Tsuki, G) :- aggregate_all(sum(K), kaimono(Tsuki, _, _, K), G).
```

```
?- goukei(12, S, G).
S = shokuhi,
G = 7400 ;
S = gasorin,
G = 10100 ;
S = shumi,
G = 7800.
?- zenbu(12, G).
G = 25300.
```

`shurui(S)` を先に置いたのは、S を 1 つずつ決めてから合計するためです。これがないと、全部の種類をまぜた合計になります。

## 使いすぎを見つける
```prolog
tsukaisugi(Tsuki, S, Over) :-
    goukei(Tsuki, S, G),
    yosan(S, Y),
    G > Y,
    Over is G - Y.
```

```
?- tsukaisugi(12, S, Over).
S = gasorin,
Over = 100
```

2 つ目の種類（ガソリン）が 100 円、このあとの種類（趣味）が 1800 円の使いすぎです。「使いすぎとは何か」を 1 つの規則にしたので、読めばそのまま意味が分かります。

## 棒グラフ
`*` を金額の分だけ並べます。1000 円で 1 つです。

```prolog
bou(0) :- !.
bou(N) :- write(*), M is N - 1, bou(M).

gurafu(Tsuki) :-
    forall(goukei(Tsuki, S, G),
           ( N is G // 1000,
             format("~w~t~10|~t~d~7+ ", [S, G]),
             bou(N), nl )).
```

```
?- gurafu(12).
shokuhi      7400 *******
gasorin     10100 **********
shumi        7800 *******
true.
```

`forall` の中は、1 つの種類ごとに 1 行を書きます。書く仕事と計算する仕事を別の述語にしておくと、どちらかだけを直せます。

## いちばん高い買い物
```prolog
takai(Tsuki, Hi, S, K) :-
    kaimono(Tsuki, Hi, S, K),
    \+ ( kaimono(Tsuki, _, _, K2), K2 > K ).
```

```
?- takai(12, Hi, S, K).
Hi = 3,
S = gasorin,
K = 5200
```

「それより高い買い物が**ない**買い物」が、いちばん高い買い物です。「いちばん」を、「上がない」と言いかえるのは、Prolog でよく使う考え方です。

## 練習
1. 1 回の買い物の平均の金額を出す `heikin(Tsuki, H)` を書いてください
2. 買い物をしなかった日を、1 日から 10 日までで全部出してください

:::
```prolog
heikin(Tsuki, H) :-
    findall(K, kaimono(Tsuki, _, _, K), L),
    length(L, N), N > 0,
    sum_list(L, S),
    H is S // N.
```

```
?- heikin(12, H).
H = 3614.
?- findall(D, (between(1, 10, D), \+ kaimono(12, D, _, _)), L).
L = [2,4,6,7,9,10].
```

`between(1, 10, D)` は、D を 1 から 10 まで順に決めます。
:::

## 初級はここまで
[中級](chukyu.md)では、パズルを解いたり、文を読んだりします。
