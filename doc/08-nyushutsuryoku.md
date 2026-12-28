# 8 入出力

## 画面に書く
| 述語 | `'A b'` | `"ab"`（文字列） | 改行 |
|---|---|---|---|
| `write/1` | `A b` | `ab` | なし |
| `writeln/1` | `A b` | `ab` | あり |
| `print/1`・`writeq/1` | `'A b'` | `"ab"` | なし |
| `write_canonical/1` | `'A b'` | `"ab"` | なし |

```
?- write('A b'), nl, writeq('A b'), nl.
A b
'A b'
true.
?- writeq(f(X, 'B', [1,2|T], -(1), 1 - 2)), nl.
f(_G51,'B',[1,2|_G52],- (1),1-2)
true.
?- write_canonical([a, 1+2]), nl.
[a,+(1,2)]
true.
?- write_term([1,2,3,4,5,6,7,8,9], [max_depth(4)]), nl.
[1,2,3|...]
true.
?- write_term(f(X, 'B', Y), [quoted(true), variable_names(['X'=X, 'Y'=Y])]), nl.
f(X,'B',Y)
true.
```

`format` は [3 章](03-moji.md)にあります。

## ファイル
```prolog
kaku :- setup_call_cleanup(open('memo.txt', write, S),
                           ( writeln(S, ichi), writeln(S, 'ni san') ),
                           close(S)).

yomu(L) :- setup_call_cleanup(open('memo.txt', read, S), gyou(S, L), close(S)).

gyou(S, L) :- read_line_to_string(S, X),
    ( X == end_of_file -> L = [] ; L = [X|T], gyou(S, T) ).
```

```
?- kaku, yomu(L).
L = ["ichi","ni san"].
?- kaku, read_file_to_string('memo.txt', S, []).
S = "ichi\nni san\n".
?- open('nai.txt', read, S).
Error: source_sink `'nai.txt'' does not exist
```

| 述語 | 動き |
|---|---|
| `open/3` | `read`（読む）・`write`（新しく書く）・`append`（つづきに書く） |
| `close/1` | 閉じる。`setup_call_cleanup/3` と組にすると、エラーでも閉じる |
| `read/1`・`read_term/2` | 項を 1 つ読む。終わりは `end_of_file` |
| `get_char/1`・`peek_char/1` | 1 文字読む・のぞく |
| `read_line_to_string/2` | 1 行を文字列で |
| `read_file_to_string/3`・`read_file_to_terms/3` | 全部をまとめて |

- どれも、最初の引数にストリームを足した形があります（`read/2`・`get_char/2`・`write/2`・`nl/1` など）
- エラーの表示は `user_error` に書きます（`format(user_error, "…", [])`）
- バイトのまま読み書きするときは `open(F, read, S, [type(binary)])` と `get_byte/2`・`put_byte/2`

## ファイルとフォルダを調べる
```
?- file_base_name('/home/pi/a.pl', B), file_directory_name('/home/pi/a.pl', D).
B = 'a.pl',
D = '/home/pi'.
?- file_name_extension(B, E, 'a.pl').
B = a,
E = pl.
?- exists_file('nai.txt').
false.
```

| 述語 | 動き |
|---|---|
| `exists_file/1`・`exists_directory/1` | あるか |
| `directory_files/2` | 中の名前の一覧 |
| `make_directory/1`・`rename_file/2` | 作る・名前を変える |
| `delete_file/1`・`delete_directory/1` | 消す（元にもどせません） |
| `working_directory/2` | 今のフォルダを見る・変える |
| `shell/1`・`shell/2` | シェルのコマンドを動かす |
| `getenv/2` | 環境変数 |

## 色を付ける
```text
?- ansi_format([bold, fg(red)], "~w", [akai]).
```

端末のときだけ色が付き、ファイルに書くときは付きません。

## 時刻
```
?- format_time(atom(A), '%Y-%m-%d %H:%M', 0).
A = '1970-01-01 09:00'.
?- day_of_the_week(date(2026,12,28), D).
D = 1.
```

- `format_time/3` は、パソコンの地域の時刻で表します（上は日本のとき）
- `get_time/1` は今の時刻（1970 年からの秒）です
- 曜日は月曜が 1、日曜が 7 です
- `sleep/1` は、その秒だけ待ちます
