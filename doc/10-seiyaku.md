# 10 制約

「先に決まりを書いて、値はあとで決める」書き方です。

## どんな項でも使えるもの
| 述語 | 意味 |
|---|---|
| `dif/2` | 2 つはちがう。あとで同じになろうとしたら失敗する |
| `freeze/2` | 変数が決まったら動かす |
| `when/2` | 条件がそろったら動かす |

```
?- dif(X, a), member(X, [a,b]).
X = b.
?- dif(X, a).
dif(X,a).
?- freeze(X, (write(kimatta(X)), nl)), X = 5.
kimatta(5)
X = 5.
?- when((nonvar(X) ; nonvar(Y)), (write(dochiraka), nl)), Y = 1.
dochiraka
Y = 1.
```

## 整数の制約（clpfd）
`:- use_module(library(clpfd)).` と書いて使います。自動では読みこまれません。

| 書き方 | 意味 |
|---|---|
| `X in 1..9`・`Xs ins 1..9` | 値の範囲（1 つ・リスト全部） |
| `#=` `#\=` `#<` `#=<` `#>` `#>=` | 整数の式の関係。**逆向きにも計算できる** |
| `#/\` `#\/` `#\` `#==>` `#<==>` | かつ・または・でない・ならば・同じ |
| `all_different/1`・`all_distinct/1` | 全部ちがう（`all_distinct` の方がよくしぼる） |
| `sum/3`・`scalar_product/4` | 合計 |
| `label/1`・`labeling/2` | 値を 1 つずつ試して決める |

```prolog
:- use_module(library(clpfd)).

okane([S,E,N,D,M,O,R,Y]) :-
    Vs = [S,E,N,D,M,O,R,Y], Vs ins 0..9, all_different(Vs),
    1000*S + 100*E + 10*N + D + 1000*M + 100*O + 10*R + E
        #= 10000*M + 1000*O + 100*N + 10*E + Y,
    S #\= 0, M #\= 0, label(Vs).
```

```
?- 7 #= X + 2.
X = 5.
?- X in 1..10, X #> 7, fd_dom(X, D).
D = 8..10,
X in 8..10.
?- X in 1..5, X #> 3.
X in 4..5.
?- X #> Y, Y #> 3.
X in 5..sup,
Y+1#=<X,
Y in 4..sup.
?- X in 1..5, X #> 3, label([X]).
X = 4 ;
X = 5.
?- okane(L).
L = [9,5,6,7,1,0,8,2]
```

- まだ決まっていない変数には、残っている制約が出ます（`X in 4..5` など）
- プログラムの中で範囲を見るには `fd_dom/2` か `fd_inf/2`・`fd_sup/2` を使います
- `labeling/2` の指定: `ff`（候補が少ないものから）・`ffc`・`min`・`max`・`leftmost`、`up`・`down`、`step`・`enum`・`bisect`、`min(式)`・`max(式)`

### 数独
```prolog
suudoku(Rows) :-
    length(Rows, 9), maplist(same_length(Rows), Rows),
    append(Rows, Vs), Vs ins 1..9,
    maplist(all_distinct, Rows),
    transpose(Rows, Cols), maplist(all_distinct, Cols),
    Rows = [A,B,C,D,E,F,G,H,I],
    hako(A, B, C), hako(D, E, F), hako(G, H, I),
    maplist(labeling([ff]), Rows).

hako([], [], []).
hako([A,B,C|T], [D,E,F|U], [G,H,I|V]) :-
    all_distinct([A,B,C,D,E,F,G,H,I]), hako(T, U, V).

mondai([[5,3,_,_,7,_,_,_,_],
        [6,_,_,1,9,5,_,_,_],
        [_,9,8,_,_,_,_,6,_],
        [8,_,_,_,6,_,_,_,3],
        [4,_,_,8,_,3,_,_,1],
        [7,_,_,_,2,_,_,_,6],
        [_,6,_,_,_,_,2,8,_],
        [_,_,_,4,1,9,_,_,5],
        [_,_,_,_,8,_,_,7,9]]).
```

```
?- mondai(_R), suudoku(_R), maplist(writeln, _R).
[5,3,4,6,7,8,9,1,2]
[6,7,2,1,9,5,3,4,8]
[1,9,8,3,4,2,5,6,7]
[8,5,9,7,6,1,4,2,3]
[4,2,6,8,5,3,7,9,1]
[7,1,3,9,2,4,8,5,6]
[9,6,1,5,3,7,2,8,4]
[2,8,7,4,1,9,6,3,5]
[3,4,5,2,8,6,1,7,9]
true.
```

## 自分で制約を作る
変数に印（属性）を付ける `put_attr/3`・`get_attr/3` があります。印の付いた変数に値が入ると、そのモジュールの `attr_unify_hook`（引数 2 個。自分で書く）が呼ばれます。
