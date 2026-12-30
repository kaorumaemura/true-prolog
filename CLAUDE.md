# true-prolog（次郎が作る新しい Prolog。C と Prolog。2026-12-27〜）

- 仕様: ISO/IEC 13211-1:1995 + Cor.1〜3。ISO にないものは SWI-Prolog に合わせる。第 2 部（モジュール）は使わない
- ほかの Prolog（N-Prolog・SWI・Ciao）のコードは写さない。答えと速さだけくらべる
- **公開ずみ**（12-28。https://kaorumaemura.github.io/true-prolog/ ）。push したものはすぐ公開されるので、上げる前に個人的なことが入っていないか調べる。ライセンスは **MIT**（12-28 に作者が「おすすめで」と決めた。`LICENSE`）
- コミットは「コミットしてアップして」と言われてから。GitHub は `kaorumaemura/true-prolog`（公開）

## 使い方
`make` → `./tpl [ファイル]`（`-q` 静かに、`-g ゴール`、`-t halt`）。`make test` = 前の答えとくらべる。速さは `bench/README.md`

## 段階
| 段階 | 中身 | 様子 |
|---|---|---|
| 1 | 核・読み取り・表示・基本の述語・速さの測定 | できた（12-27） |
| 2 | ISO の残り（入出力・エラー）、GC、消した節と findall のメモリ回収 | できた（12-27）。構文の適合テスト 366 問 OK |
| 3 | 高速化: 第 1 引数の索引、命令の融合、テストで始まる節は選択点をあとで作る（`TRY_`） | できた（12-27） |
| 4 | SWI の機能（モジュール・文字列・clpfd・循環する項・cleanup・tabling・ライブラリ） | できた（12-28）。ないもの: スレッド・dict・csv・settings・persistency・http など（`use_module` すると existence_error） |
| 5 | マニュアルと公開。GitHub のホームページ（Pages）で紹介し、ほかの処理系とのベンチマークも載せる。**マニュアルもホームページに加える**（作者の指示 12-27。**完成してから**） | マニュアル `doc/`（13 章）ができた（12-28）。ホームページは `site/`（作る道具・見た目・速さの数）→ `docs/`（できたページ）。12-28 に公開した |

## 中身
`tp.h` 共通 ／ `term.c` 項・ユニファイ・比較・記録 ／ `arith.c` 計算（GMP）／ `stream.c` 入出力・演算子 ／ `edit.c` 質問の画面の行の編集と履歴（矢印キー。readline は使わない）／ `read.c` ／ `write.c` ／ `compile.c` 節 → 命令 ／ `engine.c` 命令を動かす ／ `gc.c` ごみ集め ／ `index.c` 節の一覧と索引 ／ `builtins.c` 組み込み述語 ／ `cyclic.c` 循環する項と変種の表 ／ `table.c` tabling ／ `sys.c` ファイル・時刻など ／ `lib/` ライブラリ（`INDEX.pl` は make が作る。知らない述語を呼ぶとここから自動で読む） ／ `boot.pl` Prolog で書いた部分（C に埋めこむ）

## つまずいたところ
- 例外から戻るときは catch の環境を捨てる（`M.E = b->e[0]`）
- スタックの上限で例外を投げるときは、`throw_term` の中だけ上限を下げる（下げないと無限に投げて落ちる）
- ASan は `--param asan-stack=0 -DCSTACK=1073741824` を付ける（付けないと動かないほど遅い）
- 上限: ヒープ 4GB、環境・トレイル・選択点 各 2GB。使いきると resource_error
- GC（`gc.c`）は述語の入り口だけで動く。CALL 命令のうしろに「あとで使う Y」のビット表があり、続きのアドレスの直前の語がその長さ。きびしいテストは `-DGCMIN=64` でビルドする
- 消した節は、その述語をくり返し中の選択点がないと分かるまで外さない（論理更新。`index.c` の `sweep`）
- ユーザーが `append/3` などを作ると、中の動きは元の定義を使いつづける（`user_owns`）
- 目標は「いちばん正確（ISO）で、いちばん速い」。`--iso` で SWI の拡張（`\\e`・`2'1`・`_` 入りの数など）を止める
- `run()` の中の変数をふやすと全体が遅くなる（レジスタが足りなくなる）。めったに使わない状態は static に置く
- 循環項: 速い処理が長引いたときだけ循環か調べ（`give_up`）、遅い処理 `cyc_*` でやり直す
- cut で消えた cleanup は、次の呼び出しか `!` のすぐあとに走る（`M.nwk` の `PENDF`）。例外のときは `run_clean`
- tabling は線形（答えが増えなくなるまでくり返す）。節は `'名前 tabled'` に名前を変えて入れる。中身のモジュールは読みこみ中のもの
- `lib/` に足したら `tests/mkindex.pl` の一覧にも書く
- `make test` は全部を同時に動かす。答えを保存する `tests/run.sh save` は、SWI とくらべてから
- 長いプログラムの試験: `tests/long/run.sh`（1 本ずつ。`swi` を付けると SWI とくらべる）。12-28 に SWI 付属の clpb・clpfd（7,900 行）を読みこんで同じ答えになった
- 12-28 に見つけた大きな不具合: 同じ変数が中と外の項にあると `copy_term`・`findall`・`assertz` の写しがこわれた（`rec` が印のついたセルを直接読んだ）。`tests/copy.pl` で見はる
- ラズパイ 5 でも全部 OK（12-28。`~/tpl-test/`。GMP のヘッダーは `apt-get download` で広げただけで、入れてはいない）
- `f(a:-b)`・`1e10`・`\\c`・`100 000`・`=>`・`:- if`・`goal_expansion` は SWI に合わせた拡張（読み方の拡張は `--iso` で止まる）
- `arg/3` は直接命令（`ARG_`・`ARG_U`。12-28）。番号が変数などのときだけ、`WAKE_` と同じ形でレジスタを環境に退避して本物の `arg/3` を呼ぶ（`argsave`）。テストは `tests/arg.pl`
- `run()` は命令の置き場所だけで 5〜13% 速さが変わる。`-falign-labels=32 -fno-crossjumping` でそろえた。速さは前の版と**交互に**何回か測って、いちばん速い時間でくらべる
- 2 段目の索引（12-28。`index.c` の `deep_key`）: 第 1 引数がリストや構造のとき、先頭 48 個の中身のハッシュで節をさがす。同じ関数子の節が 8 個以上で、どの節にも変数がないときだけ作る。`run()` のふつうの道には判定を足さず、`ix_first`・`ix_next`・`look_miss` の中だけで使う。テストは `tests/index.pl`（ランダム）
- `Clause` のよく使う項目は `code[]` のすぐ前に置く（はなすと `count` が 2 割おそくなった）
- 分数（12-28。`K_RAT`）: `1r3`・`rdiv`・`rational`・`rationalize`・`numerator`・`denominator`。SWI に合わせた。`--iso` では `1r3` を読まない。`2^(-1)` は 0.5（SWI と同じ。12-28 作者が決めた）、`--iso` では ISO どおりエラー。`prefer_rationals` は false のまま変えられない。`tests/rat.py` で Python の Fraction とくらべる。SWI 付属の simplex が動く
- まだない: dict、スレッド
- 複素数（12-30。`lib/complex.pl`）: `Z := (1+2*i)*(3-i)`。C は変えていない。`:=` は前からある演算子（800）。`clpfd` と同じで自動では読まない（`INDEX.pl` に入れない）。負の実数の角度はいつも π（−0.0 でも）。`tests/complex.py` で Python とくらべる
- `occurs_check`（12-28）: `true`・`error` のとき、自分で書いた節だけ、頭に 2 回出る変数を分けて体のはじめの `=/2` にし（`lin`）、`=/2` は `uni` を呼ぶ。`run()` は変えていない。ライブラリの中では調べない
- `write_term` の `max_depth` は `wt`（深さ `wdep`）、`variable_names` は `'$varname'(名前)` を入れて書く（質問の画面も同じ）
- 学ぶページ（12-28。段の分け方は次郎が決めた）: `learn/` = 入門 4・初級 7・中級 7・上級 6・応用 10 課。`:::` で囲むと「答えを見る」。例は `doc/check.py` がマニュアルといっしょに確かめる
- 学ぶページは、ほかの本（Bratko・Art of Prolog など）の文章・例題・図・章立てを使わず、全部新しく書く。`hon.html` は全部をまとめた印刷用
- ホームページ: `doc/`・`learn/`・`site/` を直したら `python3 site/build.py`。`docs/` は手で直さない。GitHub Pages は main の `/docs` から出している（push すると変わる）
- マニュアル `doc/`: 例の画面は本物。直したら `python3 doc/check.py`（端末と同じ形で動かしてくらべる。`fill 章` で答えを書きなおす → 目で確かめる）。述語を足したら 13 章にも書く（書かないと check がちがいを出す）
- 起動の引数（12-28。`$scan`）: 最初のファイルのあとは、本当にある `.pl` だけ読み、残りは `argv`。`#!` のあるファイルは残りを全部わたす。`[user]` は `$load_file1` に `user` をわたす。`listing` のために、自分で書いた節（ライブラリのほか）は元の形も持つ（`fl_src`）。質問の画面の名前と制約は `$answer`。テストは `tests/cmdline.sh`
- 12-28 に直した不具合: 端末で `;` が効かなかった（`$eol`）。属性つき変数を使ったあとに足した節で、`clause`・`listing`・`retract` の頭と体の変数が切れていた（`compile_clause` で `sbody` も写す。`tests/attclause.pl`）。`tests/` はパイプで動かすので、画面のことは `doc/check.py` で見る
- clpfd のランダム試験: `./tpl -q tests/clpfd_rand.pl -g "go(1,2000)" -t halt`（`-g` がないと何も動かない）
- `tests/arith.py` は計算の答えを Python で確かめる（SWI にたよらない）
- `edit.c`（12-29）: 端末の `user_input` を `sgetc` が読むときだけ動く（`TERM` が `dumb`・空のとき、パイプのときは前のまま `getc`）。履歴に入るのは `$hist(1)`〜`$hist(0)` の間（`$query`）に読んだ行だけで、ファイルには残さない。端末は 1 行読むたびに元の設定にもどす
- `edit.c` の折り返しは、行の始まりからの位置で計算する。カーソルの列は `sput` → `edit_out` が数える。行の終わりにふつうに 1 字打ったときは、その字だけを出す（`doc/check.py` は画面の文字をそのままくらべるので、くずさない）。テストは `tests/edit.py`
- `trace`（12-29。`lib/trace.pl`）: Prolog で書いた解釈系で質問を動かす。質問の画面の `$ask` が `$trace`（off・creep・leap）を見て `trace:top` に回す。節は `$ref_src`（自分で書いた静的な節）と `clause/2` から取り、元の形のない述語（ライブラリ）は中に入らずに呼ぶ。メタ述語の引数は `trace:sub`・`trace:closure` で包む。`tests/trace.sh` はほかの試験の質問を全部 trace の中でも動かしてくらべる（`trace:top` の道と、とちゅうの `trace` の道の 2 通り）
- プログラムのとちゅうの `trace`: (1) `trace` を書いた節は、翻訳のとき後ろのゴールを `( $trace_on -> $trace_rest(後ろ) ; 後ろ )` にする（`module.c` の `trace_body`。カットのある所で分ける。元の形 `src` はそのまま）。(2) `M.trap` が立っている間は、`run` の `enter` の遅い道（`hlim = heap+1`）で、プログラムのゴールを `$trace_rest` に回す（`trapped`）。速い道には何も足していない。解釈系の中は `$trace_in` = yes で `M.trap` = 0。C の組み込み（`BCALL`・`is` など）は `enter` を通らないので (2) では見えない
- `trace` のキーは `edit_key`（1 キーで進む。`TERM` が `dumb` のときなどは 1 行読む）。道すじ `g` は `$trace_up`（`b_setval`）。ゴールの引数に入れると `bagof` の変数がくるうので、別に持つ
