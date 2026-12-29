# 10 時間割を作る

応用の仕上げです。3 つの組の時間割を、制約で作ります。人が手で作ると半日かかる仕事ですが、決まりさえ書ければ、あとは Prolog がさがします。

## 決まりを言葉で書く
書きはじめる前に、決まりを全部、言葉にします。

- 組は 1・2・3 の 3 つ。それぞれ 1 日 4 時間
- どの組も、国語・算数・理科・体育を 1 時間ずつ
- 国語と理科は東先生、算数は西先生、体育は南先生が教える
- 1 人の先生は、同じ時間に 1 つの組しか教えられない
- 体育は、1 時間目にしない

すぐに分かることがあります。東先生は、3 つの組で 2 教科ずつ、合わせて 6 時間分を教えます。1 日は 4 時間しかないので、このままでは**ぜったいに作れません**。

プログラムを書く前に気づけたのは、決まりを言葉にしたからです。理科は、北先生にお願いすることにします。

## 変数を決める
「どの組の、どの教科が、何時間目か」を変数にします。

```prolog
:- use_module(library(clpfd)).

kumi([1, 2, 3]).
kyouka([kokugo, sansuu, rika, taiiku]).

sensei(kokugo, higashi).
sensei(rika,   kita).
sensei(sansuu, nishi).
sensei(taiiku, minami).

koma(Ks) :-
    findall(k(G, S, _), ( kumi(Gs), member(G, Gs), kyouka(Ss), member(S, Ss) ), Ks).
```

`k(組, 教科, 時間)` を 12 個作りました。時間だけが、まだ決まっていない変数です。

## 決まりを制約にする
```prolog
jikanwari(Ks) :-
    koma(Ks),
    jikan(Ks, Ts), Ts ins 1..4,
    kumi(Gs), maplist(kumi_goto(Ks), Gs),
    sensei_goto(Ks),
    taiiku_wa_ato(Ks),
    labeling([ff], Ts).

jikan([], []).
jikan([k(_, _, T)|Ks], [T|Ts]) :- jikan(Ks, Ts).

%  1 つの組の授業は、全部ちがう時間
kumi_goto(Ks, G) :- erabu(Ks, G, Ts), all_different(Ts).

erabu([], _, []).
erabu([k(H, _, T)|Ks], G, L) :-
    ( H == G -> L = [T|L1] ; L = L1 ), erabu(Ks, G, L1).

%  同じ先生の授業は、ちがう時間
sensei_goto([]).
sensei_goto([K|Ks]) :- kurabe(Ks, K), sensei_goto(Ks).

kurabe([], _).
kurabe([k(_, S2, T2)|Ks], k(G, S1, T1)) :-
    sensei(S1, P1), sensei(S2, P2),
    ( P1 == P2 -> T1 #\= T2 ; true ),
    kurabe(Ks, k(G, S1, T1)).

taiiku_wa_ato([]).
taiiku_wa_ato([k(_, S, T)|Ks]) :-
    ( S == taiiku -> T #> 1 ; true ), taiiku_wa_ato(Ks).
```

言葉の決まり 1 つが、述語 1 つになっています。決まりが変わったら、その述語だけを直します。

`findall` で変数を集めると、**新しい変数に写されてしまう**ので、`jikan` と `erabu` は再帰で書きました。制約のプログラムで、いちばんはまりやすいところです。

## 表にする
```prolog
hyou(Ks) :-
    format("~w~t~6|", [kumi]),
    forall(between(1, 4, J), masu(J, J)), nl,
    forall(member(G, [1, 2, 3]),
           ( format("~w~t~6|", [G]),
             forall(between(1, 4, J),
                    ( memberchk(k(G, S, J), Ks), masu(J, S) )),
             nl )).

%  J 番目のますに書き、つぎのますの始まりまで空ける
masu(J, X) :- C is 6 + 9 * J, format("~w~t~*|", [X, C]).
```

```
?- jikanwari(_Ks), hyou(_Ks).
kumi  1        2        3        4
1     kokugo   taiiku   sansuu   rika
2     rika     kokugo   taiiku   sansuu
3     sansuu   rika     kokugo   taiiku
true
```

縦に見ると、同じ時間に同じ教科がないことが分かります。体育は、どの組も 2 時間目からです。

## 何通りあるか
```
?- aggregate_all(count, jikanwari(_), N).
N = 144.
```

思ったよりたくさんあります。ということは、もっと希望を聞けるということです。

## 希望を足す
「かならず守ること」と「できれば守りたいこと」は、分けて考えます。できれば、の方には**点数**を付けて、合計を小さくします。

算数を、なるべく早い時間にしてみます。

```prolog
sansuu_goukei([], 0).
sansuu_goukei([k(_, S, T)|Ks], G) :-
    sansuu_goukei(Ks, G0),
    ( S == sansuu -> G #= G0 + T ; G = G0 ).

yoi(Ks, G) :-
    findall(G0-K0, ( jikanwari(K0), sansuu_goukei(K0, G0) ), L),
    min_member(G-Ks, L).
```

```
?- yoi(_Ks, G), hyou(_Ks).
kumi  1        2        3        4
1     kokugo   sansuu   rika     taiiku
2     sansuu   kokugo   taiiku   rika
3     rika     taiiku   sansuu   kokugo
G = 6.
```

西先生は 1 人なので、3 つの組の算数は、早くても 1・2・3 時間目です。合計 6 が、いちばんよい点になります。

ここでは全部を出してくらべましたが、大きい問題では `labeling([min(G)], Ts)` のように、よい方からさがさせます。

## 解けないとき
制約の問題が `false` になったら、「どの決まりが食いちがっているか」を見つけなければなりません。決まりを 1 つずつ外して、作れるようになるものをさがします。はじめの東先生のように、**数えるだけで分かる**こともよくあります。

## 練習
「1 組の体育は、4 時間目にしてほしい」という希望を、いまの `jikanwari` を変えずに聞いてください。

:::
答えの形を、質問の方で決めればすみます。

```
?- jikanwari(_Ks), memberchk(k(1, taiiku, 4), _Ks), hyou(_Ks).
kumi  1        2        3        4
1     kokugo   sansuu   rika     taiiku
2     sansuu   taiiku   kokugo   rika
3     rika     kokugo   taiiku   sansuu
true
```

できあがってから調べるので、少しむだがあります。いつも使うなら、`labeling` の前に制約として入れます。
:::

## ここまで来たら
この本の課は、これで全部です。長い道のりを、おつかれさまでした。

つぎは、自分の問題を 1 つ選んでください。大きさは、紙 1 枚に決まりが書けるくらいがちょうどよいです。

- 何が分かっていて、何を知りたいのかを書く
- データの形を決める
- 決まりを 1 つずつ規則にする
- 小さい例でためし、試験を残す

やり方ではなく、**何が成り立つか**から考える。それが、Prolog で考えるということです。
