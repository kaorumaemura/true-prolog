# 4 計算

計算は `is` でします。`=` は計算をしません。

```
?- X is 2 + 3 * 4.
X = 14.
?- X = 2 + 3.
X = 2+3.
?- 1 + 2 =:= 3.
true.
```

## 大きい整数
整数に大きさの決まりはありません。

```
?- X is 2 ** 100.
X = 1267650600228229401496703205376.
?- X is 100 mod 7, Y is -7 // 2, Z is -7 div 2.
X = 2,
Y = -3,
Z = -4.
?- nth_integer_root_and_remainder(2, 50, R, M).
R = 7,
M = 1.
```

| 割り算 | 意味 | `-7` と `2` |
|---|---|---|
| `/` | 割り切れれば整数、ちがえば小数 | `-3.5` |
| `//` | 0 の方に丸める | `-3` |
| `div` | 小さい方に丸める | `-4` |
| `rem` | `//` のあまり | `-1` |
| `mod` | `div` のあまり | `1` |

```
?- A is -7 / 2, B is -7 // 2, C is -7 div 2, D is -7 rem 2, E is -7 mod 2.
A = -3.5,
B = -3,
C = -4,
D = -1,
E = 1.
?- X is 6 / 2.
X = 3.
```

## 分数
`1r3` は「3 分の 1」です。小数とちがって、正確です。

```
?- X is 1r3 + 1r6.
X = 1r2.
?- X is 1 rdiv 3.
X = 1r3.
?- X is 0.1 + 0.2.
X = 0.30000000000000004.
?- X is 1r10 + 2r10.
X = 3r10.
?- X is rationalize(0.25), Y is rational(0.1).
X = 1r4,
Y = 3602879701896397r36028797018963968.
?- X is 10 rdiv 4, N is numerator(X), D is denominator(X), F is float(X).
X = 5r2,
N = 5,
D = 2,
F = 2.5.
```

`rationalize` は見た目の短い分数、`rational` は中の値と同じ分数です。

## べき乗
```
?- X is 2 ^ 10.
X = 1024.
?- X is 2 ^ (-1).
X = 0.5.
?- X is 2r3 ^ (-2).
X = 9r4.
?- X is 2 ** 0.5.
X = 1.4142135623730951.
```

`--iso` を付けて起動すると、`2 ^ (-1)` は規格どおりエラーになります。

## 計算の関数
| 種類 | 関数 |
|---|---|
| 四則 | `+` `-` `*` `/` `//` `div` `mod` `rem` `rdiv` `^` `**` |
| 大小・符号 | `min` `max` `abs` `sign` `copysign` `succ` |
| 丸める | `round` `truncate` `floor` `ceiling` `integer` `float` `float_integer_part` `float_fractional_part` |
| 根・対数 | `sqrt` `exp` `log` `log2`、`log(底, X)` |
| 三角 | `sin` `cos` `tan` `asin` `acos` `atan` `atan2`、`atan(Y, X)` |
| 双曲線 | `sinh` `cosh` `tanh` `asinh` `acosh` `atanh` |
| 整数 | `gcd` `lcm` `msb` `popcount` `getbit` |
| ビット | `/\` `\/` `xor` `\` `<<` `>>` |
| 分数 | `rational` `rationalize` `numerator` `denominator` |
| 乱数 | `random(N)`（0 から N-1）、`random`、`random_float` |
| 特別な関数 | `erf` `erfc` `lgamma` `nexttoward` |
| 決まった値 | `pi` `e` `inf` `nan` `epsilon` `max_tagged_integer` `min_tagged_integer` |
| 時間 | `cputime` `realtime` |

```
?- X is gcd(12, 18), Y is lcm(4, 6), Z is msb(1000).
X = 6,
Y = 12,
Z = 9.
?- X is round(2.5), Y is truncate(-2.5), Z is floor(-2.5).
X = 3,
Y = -2,
Z = -3.
?- X is 5 /\ 3, Y is 5 \/ 3, Z is 5 xor 3, W is 1 << 10.
X = 1,
Y = 7,
Z = 6,
W = 1024.
?- X is sqrt(2), Y is pi.
X = 1.4142135623730951,
Y = 3.141592653589793.
```

三角の関数の角度はラジアンです。30 度は `30 * pi / 180` と書きます。

## 複素数
`library(complex)` を読みこむと、`:=` で複素数の計算ができます。`i` が虚数単位です。自動では読みこまれません。

```
?- use_module(library(complex)).
true.
?- Z := (1+2*i)*(3-i).
Z = 5+5*i.
?- Z := (1+2*i)/(3-4*i).
Z = -0.2+0.4*i.
?- Z := (1+i)^10.
Z = 32*i.
?- Z := sqrt(-4).
Z = 2.0*i.
?- Z := i^i.
Z = 0.20787957635076193.
?- X := 3+4*i, R := abs(X), C := conj(X).
X = 3+4*i,
R = 5.0,
C = 3-4*i.
?- Z := 1/(100 + 2*pi*50*0.1*i).
Z = 0.009101698376462753-0.0028593828754685537*i.
```

答えは `5+5*i` のような項なので、次の式にそのまま使えます。虚部が 0 のときは、ふつうの数になります。

| 種類 | 使えるもの |
|---|---|
| 四則・べき乗 | `+` `-` `*` `/` `^` `**`（べきは複素数でもよい） |
| 部分 | `re`（実部）`im`（虚部）`abs`（大きさ）`arg`（角度）`conj`（共役） |
| 関数 | `sqrt` `exp` `log` `sin` `cos` |

ほかの関数は、`is` と同じようにふつうの数だけに使えます。答えがいくつもあるもの（`sqrt`・`log`・べき乗）は、角度を -π から π の間にとったときの 1 つだけを返します。

## くらべる
| 書き方 | 意味 |
|---|---|
| `=:=` `=\=` `<` `=<` `>` `>=` | 計算してからくらべる |
| `==` `\==` | 計算しないで、同じ形かくらべる |
| `@<` `@=<` `@>` `@>=` | どんな項でも順番をつけてくらべる |

「以下」は `=<` です（`<=` ではありません）。

## よくあるエラー
```
?- X is a + 1.
Error: (is)/2: Type error: `evaluable' expected, found `a/0'
?- X is Y + 1.
Error: (is)/2: Arguments are not sufficiently instantiated
?- X is 1 / 0.
Error: (is)/2: Arithmetic: evaluation error: zero_divisor
```
