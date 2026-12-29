# 4 地図の色ぬり

入門の仕上げに、答えを自分でさがすプログラムを作ります。

## 問題
沖縄の本島にある 6 つの市と町を、3 色でぬります。となり同士は、ちがう色にします（ほかの市町村は省きました）。

| 場所 | となり |
|---|---|
| 那覇 | 浦添・西原・南風原・豊見城 |
| 浦添 | 那覇・西原 |
| 西原 | 那覇・浦添・南風原 |
| 南風原 | 那覇・西原・豊見城 |
| 豊見城 | 那覇・南風原・糸満 |
| 糸満 | 豊見城 |

## 知っていることを書く
```prolog
iro(aka).
iro(ao).
iro(kiiro).

chigau(X, Y) :- iro(X), iro(Y), X \= Y.
```

`chigau(X, Y)` は「X と Y は、ちがう 2 つの色」です。

## 地図を規則にする
変数 1 つが、1 つの場所の色です。となり合う組を、そのまま並べます。

```prolog
chizu(Naha, Urasoe, Nishihara, Haebaru, Tomigusuku, Itoman) :-
    chigau(Naha, Urasoe),
    chigau(Naha, Nishihara),
    chigau(Urasoe, Nishihara),
    chigau(Naha, Haebaru),
    chigau(Nishihara, Haebaru),
    chigau(Naha, Tomigusuku),
    chigau(Haebaru, Tomigusuku),
    chigau(Tomigusuku, Itoman).
```

## 聞く
```
?- chizu(Naha, Urasoe, Nishihara, Haebaru, Tomigusuku, Itoman).
Naha = aka,
Urasoe = ao,
Nishihara = kiiro,
Haebaru = ao,
Tomigusuku = kiiro,
Itoman = aka ;
Naha = aka,
Urasoe = ao,
Nishihara = kiiro,
Haebaru = ao,
Tomigusuku = kiiro,
Itoman = ao
```

色の決め方は、どこにも書いていません。書いたのは「となりはちがう色」という決まりだけです。

Prolog は、上から順に色を入れてみて、合わなくなったら 1 つもどって別の色をためします。これを**バックトラック**（後もどり）といいます。

## 条件を足して聞く
那覇は赤、糸満は黄色と決めて聞きます。

```
?- chizu(aka, U, N, H, T, kiiro).
U = kiiro,
N = ao,
H = kiiro,
T = ao
```

何通りあるかも数えられます。`findall` は、答えを全部集めてリストにします。

```
?- findall(N, chizu(N, _, _, _, _, _), L), length(L, Kosuu).
L = [aka,aka,aka,aka,ao,ao,ao,ao,kiiro,kiiro,kiiro,kiiro],
Kosuu = 12.
```

最後の `length` は、集めた答えの個数を数えます。

## 練習
色を 2 色だけにすると、どうなるでしょうか。先に考えてから、`iro(kiiro).` の行を消してためしてください。

:::
`false` になります。那覇・浦添・西原の 3 つは、どの 2 つもとなり同士なので、2 色ではぬれません。
:::

## 入門はここまで
事実・規則・変数・質問。この 4 つで、もう答えをさがすプログラムが書けました。[初級](shokyu.md)では、くり返しとリストをおぼえます。
