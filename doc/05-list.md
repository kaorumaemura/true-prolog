# 5 リストと「集める」

## リスト
```
?- append([a,b], [c], L).
L = [a,b,c].
?- append(X, Y, [1,2]).
X = [],
Y = [1,2] ;
X = [1],
Y = [2] ;
X = [1,2],
Y = []
?- member(X, [a,b]).
X = a ;
X = b.
?- length(L, 2).
L = [_G59,_G61].
?- nth0(0, [a,b,c], X), nth1(1, [a,b,c], Y), last([a,b,c], Z).
X = a,
Y = a,
Z = c.
?- reverse([1,2,3], R), sum_list([1,2,3], S), max_list([1,2,3], M).
R = [3,2,1],
S = 6,
M = 3.
?- numlist(1, 5, L), exclude([X]>>(X mod 2 =:= 0), L, K).
L = [1,2,3,4,5],
K = [1,3,5]
?- select(b, [a,b,c], R).
R = [a,c]
?- subtract([a,b,c], [b], R), union([a,b], [b,c], U), intersection([a,b], [b,c], I).
R = [a,c],
U = [a,b,c],
I = [b].
```

## 1 つずつ同じことをする
`[X,Y]>>ゴール` は、その場で作る名前のない述語です。

```
?- maplist([X,Y]>>(Y is X * 2), [1,2,3], L).
L = [2,4,6].
?- maplist(atom_length, [a, bb, ccc], L).
L = [1,2,3].
?- foldl([X,A,B]>>(B is A + X), [1,2,3], 0, S).
S = 6.
?- partition([X]>>(X > 2), [1,2,3,4], In, Out).
In = [3,4],
Out = [1,2]
?- forall(member(X, [1,2,3]), X > 0).
true.
```

## 答えを集める
```prolog
nenrei(taro, 40).
nenrei(hanako, 38).
nenrei(ken, 12).
nenrei(yuki, 12).
```

```
?- findall(N, nenrei(N, _), L).
L = [taro,hanako,ken,yuki].
?- findall(N, nenrei(N, 99), L).
L = [].
?- setof(N, nenrei(N, 12), L).
L = [ken,yuki].
?- bagof(N, nenrei(N, 99), L).
false.
?- setof(A-N, nenrei(N, A), L).
L = [12-ken,12-yuki,38-hanako,40-taro].
?- setof(A, N^nenrei(N, A), L).
L = [12,38,40].
?- bagof(N, nenrei(N, A), L).
A = 12,
L = [ken,yuki] ;
A = 38,
L = [hanako] ;
A = 40,
L = [taro].
?- aggregate_all(count, nenrei(_, _), C).
C = 4.
?- aggregate_all(sum(A), nenrei(_, A), S).
S = 102.
?- aggregate_all(max(A, N), nenrei(N, A), M).
M = max(40,taro).
```

| 述語 | 答えがないとき | 特ちょう |
|---|---|---|
| `findall/3` | `[]` | 見つけた順にそのまま集める |
| `bagof/3` | 失敗 | 集めていない変数の値ごとに分ける |
| `setof/3` | 失敗 | `bagof` に加えて、並べかえて重なりを消す |
| `aggregate_all/3` | 場合による | 数える・合計・最大・最小 |

`N^` は「`N` では分けない」という意味です。

ほしい数だけ取るには `limit/2`、順番を決めるには `order_by/2` があります。

```
?- findall(N, limit(2, nenrei(N, _)), L).
L = [taro,hanako].
?- findall(N-A, order_by([desc(A)], nenrei(N, A)), L).
L = [taro-40,hanako-38,ken-12,yuki-12].
```

## 並べかえる
```
?- sort([c,a,b,a], L).
L = [a,b,c].
?- msort([c,a,b,a], L).
L = [a,a,b,c].
?- sort(0, @>=, [1,3,2,3], L).
L = [3,3,2,1].
?- sort(1, @=<, [p(2,x),p(1,y)], L).
L = [p(1,y),p(2,x)].
?- keysort([2-b, 1-a, 2-a], L).
L = [1-a,2-b,2-a].
?- predsort([O,A,B]>>(atom_length(A,X), atom_length(B,Y), compare(O,X,Y)), [ccc,a,bb], L).
L = [a,bb,ccc].
```

| 述語 | 重なり |
|---|---|
| `sort/2` | 消す |
| `msort/2`・`keysort/2` | 残す |
| `sort/4` | `@<`・`@>` は消す、`@=<`・`@>=` は残す |
| `predsort/3` | くらべた答えが `=` なら消す |

順番は「変数 → 数 → 文字列 → アトム → 複合項」です。

## 名前と値の表
```
?- list_to_assoc([a-1, b-2], _T), put_assoc(c, _T, 3, _T2), get_assoc(c, _T2, V), assoc_to_list(_T2, L).
V = 3,
L = [a-1,b-2,c-3]
?- pairs_keys_values(P, [a,b], [1,2]).
P = [a-1,b-2]
```

| ライブラリ | 使いどころ |
|---|---|
| `assoc` | 名前から値を引く表 |
| `rbtrees` | 同じ。消す・順にたどるのも得意 |
| `heaps` | いちばん小さいものから取り出す |
| `ordsets` | 並んだリストで作る集まり |
| `nb_set` | 後もどりしても消えない集まり |
| `ugraphs` | 点と線のグラフ |
