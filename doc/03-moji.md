# 3 項と文字

## 種類
| 種類 | 例 | 調べる述語 |
|---|---|---|
| アトム（名前） | `taro`・`'LED 赤'`・`[]` | `atom/1` |
| 整数 | `42`・`0xff`・`0'a`・`1_000_000` | `integer/1` |
| 分数 | `1r3` | `rational/1` |
| 小数 | `3.14`・`1.0e10` | `float/1` |
| 文字列 | `string` 型の `"abc"` | `string/1` |
| 複合項 | `point(1,2)`・`[a,b]` | `compound/1` |
| 変数 | `X`・`_` | `var/1` |

```
?- point(1,2) =.. L.
L = [point,1,2].
?- functor(point(1,2), N, A).
N = point,
A = 2.
?- arg(2, point(1,2), X).
X = 2.
?- f(X, b) = f(a, Y).
X = a,
Y = b.
?- X = f(X), cyclic_term(X).
X = @(S_1,[S_1=f(S_1)]).
```

最後は、自分の中に自分が入っている項です。`@(…)` の形で表示し、止まらなくなることはありません。

## `"abc"` は何になるか
**はじめは文字コードのリストです**（SWI-Prolog とちがうところ）。`double_quotes` で変えられます。

| 値 | `"abc"` の意味 |
|---|---|
| `codes`（はじめ） | `[97,98,99]` |
| `chars` | `[a,b,c]` |
| `atom` | `abc` |
| `string` | 文字列（SWI-Prolog と同じ） |

```
?- X = "abc".
X = [97,98,99].
?- set_prolog_flag(double_quotes, string).
true.
?- X = "abc".
X = "abc".
```

プログラムの中では、ファイルのはじめに `:- set_prolog_flag(double_quotes, string).` と書きます。そのファイルの、そこから下で効きます。

## 変える
| したいこと | 述語 |
|---|---|
| アトム ⇔ 1 文字のリスト | `atom_chars/2` |
| アトム ⇔ 文字コードのリスト | `atom_codes/2` |
| アトム ⇔ 数 | `atom_number/2` |
| アトム ⇔ 文字列 | `atom_string/2` |
| 文字列 ⇔ 数 | `number_string/2` |
| 文字 ⇔ 文字コード | `char_code/2` |
| 項 ⇔ アトム | `term_to_atom/2` |

```
?- atom_chars(東京, L).
L = [東,京].
?- atom_number('42', X).
X = 42.
?- atom_number(abc, X).
false.
?- term_to_atom(f(X, 1+2), A).
A = 'f(_G32,1+2)'.
```

## 切る・つなぐ
```
?- atom_length(東京都, N).
N = 3.
?- atom_concat(東京, 都, X).
X = 東京都.
?- atomic_list_concat([a, b, 1], '-', X).
X = 'a-b-1'.
?- atomic_list_concat(L, ',', 'aka,ao,ki').
L = [aka,ao,ki].
?- sub_atom(hello, 1, 3, _, S).
S = ell.
?- split_string("a, b , c", ",", " ", L).
L = ["a","b","c"].
?- upcase_atom(hello, X).
X = 'HELLO'.
```

`sub_atom/5` は「前の文字数・長さ・後の文字数」のどれが分からなくても、さがしてくれます。

```
?- sub_atom(banana, B, 2, _, na).
B = 2 ;
B = 4
```

## `format` で形をととのえる
```
?- format("~w は ~d 円です~n", [りんご, 120]).
りんご は 120 円です
true.
?- format("~a|~t~w~10||~n", [abc, 42]).
abc|    42|
true.
?- format("~2f ~e ~D~n", [3.14159, 1.5, 1234567]).
3.14 1.500000e+00 1,234,567
true.
```

| 書き方 | 意味 |
|---|---|
| `~w` | ふつうに書く |
| `~q` | 読みなおせる形で書く（`'A b'` のように `'` を付ける） |
| `~p` | `print/1` で書く |
| `~a` | アトム |
| `~d`・`~D` | 整数。`~D` は 3 けたごとに `,` |
| `~2f`・`~e`・`~g` | 小数 |
| `~s` | 文字コードのリストや文字列 |
| `~c` | 文字コード 1 つ |
| `~8r` | 8 進数など |
| `~n`・`~~` | 改行・`~` |
| `~t`・`~10\|`・`~10+` | すき間をのばす・10 文字目まで・前のくぎりから 10 文字 |
| `~i`・`~*c` | 1 つ飛ばす・回数を引数で決める |

結果を画面でなく値でもらうには、`format(atom(A), …)` と書きます。

```
?- format(atom(A), "~w-~w", [a, 1]).
A = 'a-1'.
?- with_output_to(string(S), (write(a), write(b))).
S = "ab".
```
