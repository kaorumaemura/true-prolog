# 4 専門家の知識

知識を規則で書き、答えと**理由**を出すプログラムを、エキスパートシステムといいます。Prolog が得意な分野です。

## 知識をデータにする
Prolog の規則で直接書くこともできますが、ここでは規則を**データ**として書きます。すると、「どの規則を使ったか」を、あとで説明できます。

題材は、「LED が光らない」です。

```prolog
:- op(800, xfx, naraba).
:- op(750, xfy, katsu).

kisoku(r1, denatsu = zero katsu denchi = furui naraba genin = denchi_gire).
kisoku(r2, denatsu = zero katsu denchi = atarashii naraba genin = haisen_kire).
kisoku(r3, denatsu = aru katsu led = gyaku naraba genin = led_no_muki).
kisoku(r4, denatsu = aru katsu led = tadashii katsu teikou = ookii naraba genin = teikou_ga_ookii).
kisoku(r5, tester = ugokanai naraba denatsu = zero).
kisoku(r6, tester = ugoku naraba denatsu = aru).
kisoku(r7, ashi_no_nagai_hou = minus naraba led = gyaku).
kisoku(r8, ashi_no_nagai_hou = plus naraba led = tadashii).

naosu(denchi_gire, '電池を新しくする').
naosu(haisen_kire, '線とハンダを 1 か所ずつ調べる').
naosu(led_no_muki, 'LED の向きを逆にする').
naosu(teikou_ga_ookii, '抵抗を小さいものに変える').
```

`op/3` で、`naraba` と `katsu` を記号のように使えるようにしました。プログラムを知らない人でも、知識の部分だけは読めます。

## うしろ向きに考える
「原因は何か」から始めて、それを言うには何が分かればよいか、とさかのぼります。はじめから分かっていること（観察）は、リストでわたします。

```prolog
%  shoumei(+知りたいこと, +観察, -理由)
shoumei(X = V, Kansatsu, mita(X = V)) :- member(X = V, Kansatsu).
shoumei(X = V, Kansatsu, kara(X = V, R, P)) :-
    kisoku(R, J naraba X = V),
    shoumei(J, Kansatsu, P).
shoumei(A katsu B, Kansatsu, (P, Q)) :-
    shoumei(A, Kansatsu, P), shoumei(B, Kansatsu, Q).
```

この 3 つの規則が、エキスパートシステムの心臓です。LED のことは何も書いていないので、知識を入れかえれば、ほかの診断にも使えます。

```
?- shoumei(genin = G, [tester = ugokanai, denchi = furui], _P).
G = denchi_gire
?- shoumei(genin = G, [tester = ugoku, ashi_no_nagai_hou = minus], _P).
G = led_no_muki
```

## 理由を説明する
答えだけ言われても、人は信用できません。証明の木を、読める形で書きます。

```prolog
setsumei((P, Q), N) :- setsumei(P, N), setsumei(Q, N).
setsumei(mita(F), N) :- format("~t~*|~w（見て分かった）~n", [N, F]).
setsumei(kara(F, R, P), N) :-
    format("~t~*|~w（規則 ~w）。なぜなら~n", [N, F, R]),
    M is N + 4, setsumei(P, M).

shindan(Kansatsu) :-
    (   shoumei(genin = G, Kansatsu, P)
    ->  setsumei(P, 0), naosu(G, T), format("→ ~w~n", [T])
    ;   writeln('分かりませんでした')
    ).
```

```
?- shindan([tester = ugoku, ashi_no_nagai_hou = minus]).
genin=led_no_muki（規則 r3）。なぜなら
    denatsu=aru（規則 r6）。なぜなら
        tester=ugoku（見て分かった）
    led=gyaku（規則 r7）。なぜなら
        ashi_no_nagai_hou=minus（見て分かった）
→ LED の向きを逆にする
true.
?- shindan([tester = ugoku]).
分かりませんでした
true.
```

## 足りないことを聞く
「分かりませんでした」のかわりに、「何が分かれば決まるか」を教えられると親切です。証明できないところを集めます。

```prolog
%  規則の結論に出てこないものは、人に聞くしかない
kiku_shikanai(X) :- \+ kisoku(_, _ naraba X = _).

tarinai(X = V, K, []) :- member(X = V, K), !.
tarinai(X = V, K, [X = V]) :- kiku_shikanai(X), !, \+ member(X = _, K).
tarinai(X = V, K, L) :- kisoku(_, J naraba X = V), tarinai(J, K, L).
tarinai(A katsu B, K, L) :- tarinai(A, K, L1), tarinai(B, K, L2), append(L1, L2, L).
```

```
?- findall(G-L, tarinai(genin = G, [tester = ugoku], L), Ls), maplist([X]>>(print(X), nl), Ls).
led_no_muki-[ashi_no_nagai_hou=minus]
teikou_ga_ookii-[ashi_no_nagai_hou=plus,teikou=ookii]
Ls = [led_no_muki-[ashi_no_nagai_hou=minus],teikou_ga_ookii-[ashi_no_nagai_hou=plus,teikou=ookii]].
```

テスターが動いたので、電池と配線はもう候補から外れました。残りは、「LED の長い足がどちら側か」を聞けば、半分にしぼれます。

本当に人に聞くプログラムにするなら、`read/1` で答えを読み、観察のリストに足して、もう一度さがします。

## 前向きに考える
分かっていることから、言えることを全部出すやり方もあります。新しいことが出なくなるまでくり返します。

```prolog
maemuki(K, Z) :-
    (   kisoku(_, J naraba F), \+ memberchk(F, K), naritatsu(J, K)
    ->  maemuki([F|K], Z)
    ;   Z = K
    ).

naritatsu(A katsu B, K) :- !, naritatsu(A, K), naritatsu(B, K).
naritatsu(F, K) :- memberchk(F, K).
```

```
?- maemuki([tester = ugokanai, denchi = atarashii], Z).
Z = [genin=haisen_kire,denatsu=zero,tester=ugokanai,denchi=atarashii].
```

| 向き | 向く場面 |
|---|---|
| うしろ向き | 知りたいことが決まっている（診断） |
| 前向き | 何が起きるか全部知りたい（見はり・警報） |

## 知識を書くときのこつ
- 1 つの規則には、1 つのことだけを書きます
- 専門家に「いつもそうですか」と聞くと、書きもらした条件が見つかります
- 食いちがう規則がないか、観察をいろいろ変えて `shoumei` の答えが 2 つ出ないかを調べます

## 練習
「抵抗が小さすぎて LED がこわれた」という原因を足してください。観察は `nioi = kogekusai`（こげくさい）です。

:::
足すのは知識だけです。`shoumei` や `setsumei` には、手を入れません。

```text
kisoku(r9, denatsu = aru katsu nioi = kogekusai naraba genin = led_ga_kowareta).
naosu(led_ga_kowareta, 'LED を新しくして、抵抗を大きくする').
```
:::
