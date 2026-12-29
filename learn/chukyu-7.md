# 7 仕事の順番を決める

「これが終わらないと、あれができない」という仕事を並べます。料理も、工作も、工事も、同じ形です。

## 仕事を書く
カレーを作ります。

```prolog
% shigoto(名前, かかる分)
shigoto(kome_togu, 5).
shigoto(kome_taku, 45).
shigoto(yasai_kiru, 10).
shigoto(itameru, 8).
shigoto(nikomu, 25).
shigoto(moru, 2).

% saki(A, B): A が終わらないと B ができない
saki(kome_togu, kome_taku).
saki(yasai_kiru, itameru).
saki(itameru, nikomu).
saki(nikomu, moru).
saki(kome_taku, moru).
```

矢印でつながった図を**グラフ**といいます。このグラフには輪がありません。輪があったら、だれも始められません。

## できるものから順に
「先にすることが、もう残っていない仕事」を 1 つ選び、のこりをまた並べます。

```prolog
junban([], []).
junban(Nokori, [S|T]) :-
    select(S, Nokori, N1),
    \+ ( saki(A, S), memberchk(A, Nokori) ),
    junban(N1, T).

tejun(T) :- findall(S, shigoto(S, _), L), junban(L, T).
```

```
?- tejun(T).
T = [kome_togu,kome_taku,yasai_kiru,itameru,nikomu,moru]
?- aggregate_all(count, tejun(_), N).
N = 10.
```

`select(S, L, R)` は「L から S を 1 つぬくと R」です。並べ方は 1 通りではなく、数えると上のとおりです。どれも正しい手順です。

このやり方を**トポロジカルソート**といいます。

## 輪を見つける
仕事がふえると、うっかり輪を作ることがあります。自分にもどってこられる仕事をさがします。

```prolog
:- table mae/2.
mae(A, B) :- saki(A, B).
mae(A, B) :- mae(A, C), saki(C, B).

wa(S) :- mae(S, S).
```

```
?- wa(S).
false.
?- findall(A, mae(A, moru), L0), sort(L0, L).
L0 = [nikomu,kome_taku,kome_togu,itameru,yasai_kiru],
L = [itameru,kome_taku,kome_togu,nikomu,yasai_kiru].
```

4 課の tabling を使ったので、輪があっても止まります。輪を見つけるプログラムが、輪で止まらなくなっては困ります。

## いちばん早くて何分か
1 人が同時に見ていられるなら、ご飯を炊きながら野菜を切れます。仕事 S が終わるのは、「先の仕事が**全部**終わった時刻」に、自分の時間を足したときです。

```prolog
:- table owari/2.
owari(S, T) :-
    shigoto(S, D),
    findall(X, (saki(A, S), owari(A, X)), L),
    max_list([0|L], M),
    T is M + D.
```

```
?- owari(moru, T).
T = 52.
?- findall(T-S, (shigoto(S, _), owari(S, T)), L0), sort(L0, L).
L0 = [5-kome_togu,50-kome_taku,10-yasai_kiru,18-itameru,43-nikomu,52-moru],
L = [5-kome_togu,10-yasai_kiru,18-itameru,43-nikomu,50-kome_taku,52-moru].
```

全部を順番にすると 95 分ですが、同時に進めれば 52 分です。

`max_list([0|L], M)` の 0 は、先の仕事が 1 つもないときのためです。空のリストには「いちばん大きいもの」がないので、失敗してしまいます。

## 急いでもむだな仕事
どれか 1 つの仕事を速くしたとき、全体が早く終わるのはどれでしょうか。最後から、「待たせていた仕事」を逆にたどります。

```prolog
kagi(S, [S]) :- \+ saki(_, S), !.
kagi(S, [S|P]) :-
    findall(T-A, (saki(A, S), owari(A, T)), L),
    max_member(_-B, L),
    kagi(B, P).
```

```
?- kagi(moru, P), reverse(P, R).
P = [moru,kome_taku,kome_togu],
R = [kome_togu,kome_taku,moru].
```

米をとぐ、炊く、もる。この道の仕事を速くしなければ、いくら野菜を速く切っても、できあがる時刻は同じです。この道を**クリティカルパス**といいます。

## 練習
`saki(moru, yasai_kiru).` を足すと輪ができます。`wa(S)` で、どの仕事が輪に入っているかを調べてください。まず紙の上で考えてみましょう。

:::
`yasai_kiru`・`itameru`・`nikomu`・`moru` の 4 つです。`kome_taku` は `moru` の先にありますが、もどってこられないので、輪には入りません。
:::

## 中級はここまで
[上級](jokyu.md)では、プログラムでプログラムをあつかい、小さい言語を自分で作ります。
