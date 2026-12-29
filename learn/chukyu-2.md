# 2 道をさがす

迷路もパズルも、「今の様子から、つぎの様子へ」の道さがしです。

## 同じところへもどらない
道は輪になっていることがあります。通ったところをリストで持ち、そこへは行かないようにします。

```prolog
michi(a, b).
michi(b, c).
michi(c, a).
michi(c, d).
michi(b, e).
michi(e, d).

iku(X, Y, P) :- iku(X, Y, [X], R), reverse(R, P).

iku(Y, Y, T, T).
iku(X, Y, T, P) :- michi(X, Z), \+ memberchk(Z, T), iku(Z, Y, [Z|T], P).
```

```
?- iku(a, d, P).
P = [a,b,c,d] ;
P = [a,b,e,d] ;
false.
```

これは**深さ優先**です。行けるところまで行き、だめならもどります。書くのは簡単ですが、最初に見つかる道が短いとはかぎりません。

## 近いところから広げる
**幅優先**では、「1 歩で行けるところ全部、2 歩で行けるところ全部……」と広げます。最初に見つかった道が、いちばん短い道です。

有名な川わたりのパズルを解きます。農夫が、オオカミ・ヤギ・キャベツを向こう岸へ運びます。

- 舟には、農夫のほかに 1 つしか乗りません
- 農夫がいないと、オオカミはヤギを、ヤギはキャベツを食べます

様子は `s(農夫, オオカミ, ヤギ, キャベツ)` で、それぞれ `hidari` か `migi` です。

```prolog
mukou(hidari, migi).
mukou(migi, hidari).

% ido(今の様子, 運ぶもの, つぎの様子)
ido(s(A, W, G, C), hitori, s(B, W, G, C)) :- mukou(A, B).
ido(s(A, A, G, C), ookami, s(B, B, G, C)) :- mukou(A, B).
ido(s(A, W, A, C), yagi,   s(B, W, B, C)) :- mukou(A, B).
ido(s(A, W, G, A), cabbage, s(B, W, G, B)) :- mukou(A, B).

abunai(s(F, X, X, _)) :- F \== X.
abunai(s(F, _, X, X)) :- F \== X.
```

さがす部分です。`様子-手順` の組を、順番待ちの列に並べます。

```prolog
toku(S, G, Te) :- haba([S-[]], [S], G, R), reverse(R, Te).

haba([S-T|_], _, G, T) :- S == G, !.
haba([S-T|Q], Mita, G, R) :-
    findall(N-[M|T],
            ( ido(S, M, N), \+ abunai(N), \+ memberchk(N, Mita) ),
            Tsugi),
    findall(N, member(N-_, Tsugi), Ns),
    append(Mita, Ns, Mita1),
    append(Q, Tsugi, Q1),
    haba(Q1, Mita1, G, R).
```

- 列の先頭を取り出し、そこから行ける新しい様子を、列の**最後**に足します
- 1 度見た様子は `Mita` に入れて、2 度と調べません

```
?- toku(s(hidari,hidari,hidari,hidari), s(migi,migi,migi,migi), Te).
Te = [yagi,hitori,ookami,yagi,cabbage,hitori,yagi].
```

とちゅうでヤギを**連れて帰る**のがこつですが、それは教えていません。決まりを書いただけです。

## 練習
水さしのパズルです。3 リットルと 5 リットルの入れ物で、4 リットルをはかります。様子を `m(A, B)` として、`ido` にあたる規則を書いてください。

:::
入れる・捨てる・移す、の 6 つです。`haba` と組み合わせるときは、終わりの条件を「どちらかが 4」に変えます。ここでは深さ優先の形で確かめます。

```prolog
mizu(m(_, B), m(3, B)).
mizu(m(A, _), m(A, 5)).
mizu(m(_, B), m(0, B)).
mizu(m(A, _), m(A, 0)).
mizu(m(A, B), m(C, D)) :- K is min(A, 5 - B), K > 0, C is A - K, D is B + K.
mizu(m(A, B), m(C, D)) :- K is min(B, 3 - A), K > 0, C is A + K, D is B - K.

hakaru(P) :- between(1, 10, N), length(P, N), P = [m(0, 0)|_], tsuzuku(P), last(P, m(_, 4)), !.

tsuzuku([_]).
tsuzuku([A, B|T]) :- mizu(A, B), tsuzuku([B|T]).
```

```
?- hakaru(P).
P = [m(0,0),m(0,5),m(3,2),m(0,2),m(2,0),m(2,5),m(3,4)].
```

`length(P, N)` で長さを 1 つずつふやしているので、これも短い手順から見つかります。
:::
