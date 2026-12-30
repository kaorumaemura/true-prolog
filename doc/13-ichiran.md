# 13 述語の一覧

使える述語の全部です。`append/2,3` は「引数が 2 個のものと 3 個のもの」、`digits//1` は DCG の規則です。`clpfd`・`complex`・`dcg` のほかは、呼ぶだけで使えます。

## 流れ
| 述語 | 意味 |
|---|---|
| `,/2` `;/2` `->/2` `*->/2` | かつ・または・もし・もし（答えを全部使う） |
| `true/0` `otherwise/0` `fail/0` `false/0` | 成功（2 つ）・失敗（2 つ） |
| `\+/1` `not/1` | 成り立たない |
| `call/1〜64` `apply/2` | ゴールを呼ぶ（引数を足せる）・引数をリストで足して呼ぶ |
| `once/1` `ignore/1` `forall/2` | 1 回だけ・失敗しても進む・全部で成り立つ |
| `between/3` `repeat/0` | 数を順に・何回でも |
| `catch/3` `throw/1` | エラーを受けとる・投げる |
| `setup_call_cleanup/3` `setup_call_catcher_cleanup/4` `call_cleanup/2` | あとしまつ付きで呼ぶ |
| `halt/0,1` `at_halt/1` | 終わる・終わるときに動かす |
| `limit/2` `offset/2` `call_nth/2` | 最初の n 個・n 個とばす・n 番目 |
| `order_by/2` `distinct/1,2` `reduced/1` | 順番をつける・重なりをのぞく（2 つ） |
| `>>/2〜9` `//2〜9` `is_lambda/1` | 名前のない述語・外の変数を共有する印・それか調べる |

## 項を調べる・くらべる
| 述語 | 意味 |
|---|---|
| `var/1` `nonvar/1` `ground/1` | 変数・変数でない・中に変数がない |
| `atom/1` `atomic/1` `callable/1` `compound/1` | アトム・分けられない・ゴールになれる・複合項 |
| `number/1` `integer/1` `float/1` `rational/1,3` | 数・整数・小数・整数か分数（分子と分母も） |
| `string/1` `is_list/1` `is_stream/1` `attvar/1` | 文字列・リスト・ストリーム・属性つき変数 |
| `cyclic_term/1` `acyclic_term/1` | 自分を中にふくむ・ふくまない |
| `=/2` `\=/2` `unify_with_occurs_check/2` `unifiable/3` | 合わせる・合わない・循環を作らずに合わせる・合わせるための組 |
| `==/2` `\==/2` `@</2` `@=</2` `@>/2` `@>=/2` `compare/3` | 形のまま同じか・順番 |
| `=@=/2` `\=@=/2` `variant/2` | 変数の名前だけちがう同じ形か |
| `?=/2` `same_term/2` | もう決まっているか・同じ場所のものか |
| `subsumes_term/2` `subsumes/2` `subsumes_chk/2` `term_subsumer/3` | 片方がもう片方をふくむ形か・両方をふくむ形を作る |

## 項を作る・分ける
| 述語 | 意味 |
|---|---|
| `functor/3` `arg/3` `=../2` | 名前と数・n 番目の引数・リストとの変換 |
| `compound_name_arity/3` `compound_name_arguments/3` | 同じ。引数 0 個の複合項も扱える |
| `copy_term/2,3` `copy_term_nat/2` `duplicate_term/2` | 変数を新しくして写す（3 は制約も取り出す・nat は属性なし） |
| `term_variables/2,3` `term_attvars/2` `nonground/2` `term_singletons/2` | 中の変数・属性つき変数・どれか 1 つの変数・1 回だけの変数 |
| `setarg/3` `nb_setarg/3` | 引数を書きかえる（後もどりでもどる・もどらない） |
| `numbervars/1,3` `varnumbers/2,3` `varnumbers_names/3` `max_var_number/3` | 変数に番号を付ける・もとにもどす・いちばん大きい番号 |
| `term_to_atom/2` `term_string/2,3` `atom_to_term/3` `read_term_from_atom/3` | 文字との変換 |
| `term_hash/2` `term_size/2` `term_factorized/3` | ハッシュ・大きさ・同じ部分をまとめる |
| `is_most_general_term/1` `most_general_goal/2` | 引数が全部ちがう変数か・その形を作る |
| `same_functor/2,3,4` `mapargs/3` | 名前と数が同じか・引数の 1 つずつに |
| `mapsubterms/3` `mapsubterms_var/3` `foldsubterms/4,5` | 中の全部の項に・ためながら |
| `sub_term/2` `sub_var/2` `sub_term_shared_variables/3` | 中の項・中の変数・外と共有する変数 |
| `contains_term/2` `contains_var/2` `free_of_term/2` `free_of_var/2` | ふくむか・ふくまないか |
| `occurrences_of_term/3` `occurrences_of_var/3` | 出てくる回数 |

## 数
| 述語 | 意味 |
|---|---|
| `is/2` | 計算する（[4 章](04-keisan.md)） |
| `=:=/2` `=\=/2` `</2` `=</2` `>/2` `>=/2` | 計算してくらべる |
| `:=/2` | 複素数の計算をする（`library(complex)`。[4 章](04-keisan.md)） |
| `succ/2` `plus/3` | 1 つ上・足し算（逆向きも） |
| `divmod/4` `nth_integer_root_and_remainder/4` | 商とあまり・n 乗根とあまり |
| `random/1,3` `random_between/3` `set_random/1` | 0 から 1 の小数・範囲の中（3 は上をふくまない）・種を決める |
| `random_member/2` `random_select/3` `random_permutation/2` `random_subseq/3` | リストから 1 つ・取り出す・まぜる・一部 |
| `random_perm2/4` `random_numlist/4` `randseq/3` `randset/3` | 2 つをまぜる・範囲から選ぶ・重ならない n 個（まぜて・並べて） |
| `maybe/0,1,2` | 半分・決めた割合で成功 |
| `setrand/1` `getrand/1` | 種を決める・（使えない。エラーになる） |

## アトムと文字
| 述語 | 意味 |
|---|---|
| `atom_length/2` `atom_concat/3` `sub_atom/5` | 長さ・つなぐ・一部 |
| `atom_chars/2` `atom_codes/2` `char_code/2` | 文字・文字コードとの変換 |
| `atom_number/2` `number_chars/2` `number_codes/2` `name/2` | 数との変換 |
| `atomic_list_concat/2,3` `split_string/4` | つなぐ・区切る |
| `upcase_atom/2` `downcase_atom/2` | 大文字・小文字に |
| `normalize_space/2` | 空白を 1 つずつにそろえる |
| `sub_atom_icasechk/3` `wildcard_match/2,3` | 大文字小文字を気にせずさがす・`*` や `?` で合わせる |
| `char_type/2` `code_type/2` | 文字の種類 |
| `is_alnum/1` `is_alpha/1` `is_ascii/1` `is_cntrl/1` `is_csym/1` `is_csymf/1` `is_digit/1,3` `is_endfile/1` `is_endline/1` `is_graph/1` `is_lower/1` `is_newline/1` `is_newpage/1` `is_paren/2` `is_period/1` `is_print/1` `is_punct/1` `is_quote/1` `is_space/1` `is_upper/1` `is_white/1` | 文字コードの種類を調べる |
| `to_lower/2` `to_upper/2` `upper_lower/2` | 文字コードの大文字・小文字 |
| `term_to_atom/2` `gensym/2` `reset_gensym/0,1` | 項をアトムに・新しい名前を作る・番号をもどす |

## 文字列
| 述語 | 意味 |
|---|---|
| `string_length/2` `string_concat/3` `sub_string/5` | 長さ・つなぐ・一部 |
| `string_chars/2` `string_codes/2` `string_to_atom/2` `atom_string/2` `number_string/2` `text_to_string/2` | 変換 |
| `string_code/3` `get_string_code/3` | n 番目の文字コード |
| `string_upper/2` `string_lower/2` | 大文字・小文字に |
| `atomics_to_string/2,3` | つなぐ |
| `string_lines/2` `indent_lines/3,4` `dedent_lines/3` | 行に分ける・行の頭に足す・そろえて減らす |
| `interpolate_string/4` | `{名前}` を値に置きかえる |
| `base64/2,3` `base64url/2` | base64 との変換（`//` の形もある） |

## リスト
| 述語 | 意味 |
|---|---|
| `append/2,3` `length/2` `reverse/2` `flatten/2` | つなぐ・長さ・逆・中のリストを開く |
| `member/2` `memberchk/2` `select/3,4` `selectchk/3,4` | 入っている・取り出す（4 は入れかえ） |
| `nth0/3,4` `nth1/3,4` `last/2` `nextto/3` `prefix/2` | n 番目・最後・となり・頭の部分 |
| `delete/3` `exclude/3` `include/3` `partition/4,5` | 消す・合うものを消す・合うものだけ・分ける |
| `sum_list/2` `sumlist/2,3` `max_list/2` `min_list/2` | 合計・最大・最小（`sumlist/3` は中で使うもの） |
| `max_member/2,3` `min_member/2,3` | 項の順番でいちばん上・下 |
| `numlist/3` `permutation/2` `subseq/3` `clumped/2` | 数のリスト・並べかえ全部・選び方全部・つづく同じものを数える |
| `list_to_set/2` `is_set/1` `subset/2` `subtract/3` `intersection/3` `union/3` | 集まりとして扱う |
| `same_length/2` `proper_length/2` | 同じ長さ・きちんとしたリストの長さ |
| `maplist/2〜7` `convlist/3` | 1 つずつに・成功したものだけ |
| `foldl/4〜7` `foldr/4` `scanl/4〜7` | 左から・右からまとめる・とちゅうも残す |
| `sort/2,4` `msort/2` `predsort/3` `keysort/2` | 並べかえ |
| `pairs_keys_values/3` `pairs_keys/2` `pairs_values/2` `transpose_pairs/2` | `名前-値` の組 |
| `map_list_to_pairs/3` `group_pairs_by_key/2` | 計算した名前を付ける・同じ名前をまとめる |

## 答えを集める
| 述語 | 意味 |
|---|---|
| `findall/3,4` `bagof/3` `setof/3` | 集める（[5 章](05-list.md)） |
| `^/2` | `bagof`・`setof` で「分けない変数」の印 |
| `aggregate_all/3,4` `aggregate/3,4` | 数える・合計・最大・最小（`all` は `findall`、なしは `bagof` のように動く） |
| `foreach/2` | 答えの全部でゴールを成り立たせる |

## 表・集まり
| 述語 | 意味 |
|---|---|
| `empty_assoc/1` `list_to_assoc/2` `ord_list_to_assoc/2` `is_assoc/1` | 表を作る・調べる |
| `put_assoc/4` `get_assoc/3,5` `del_assoc/4` | 入れる・引く（5 は書きかえも）・消す |
| `assoc_to_list/2` `assoc_to_keys/2` `assoc_to_values/2` `gen_assoc/3` | 全部を出す・順に |
| `max_assoc/3` `min_assoc/3` `del_max_assoc/4` `del_min_assoc/4` `map_assoc/2,3` | 端のもの・端を消す・全部の値に |
| `rb_new/1` `rb_empty/1` `list_to_rbtree/2` `ord_list_to_rbtree/2` `is_rbtree/1` `rb_size/2` | 木の表を作る・調べる・数 |
| `rb_insert/4` `rb_insert_new/4` `rb_lookup/3` `rb_in/3` | 入れる・新しいときだけ・引く・順に |
| `rb_update/4,5` `rb_apply/4` `rb_delete/3,4` `rb_del_min/4` `rb_del_max/4` | 書きかえる・消す |
| `rb_min/3` `rb_max/3` `rb_next/4` `rb_previous/4` | 端・となり |
| `rb_visit/2` `rb_keys/2` `rb_map/2,3` `rb_partial_map/4` `rb_fold/4` `rb_clone/3` | 全部を出す・全部に・まとめる・同じ形の空の木 |
| `empty_heap/1` `singleton_heap/3` `list_to_heap/2` `heap_to_list/2` `heap_size/2` `is_heap/1` | 小さい順に取り出す入れ物 |
| `add_to_heap/4` `get_from_heap/4` `min_of_heap/3,5` `peek_at_heap/3` `delete_from_heap/4` `merge_heaps/3` | 入れる・取り出す・見る（5 は 2 つ）・消す・合わせる |
| `list_to_ord_set/2` `is_ordset/1` `ord_empty/1` `ord_memberchk/2` | 並んだリストの集まり |
| `ord_union/2,3,4` `ord_intersection/2,3,4` `ord_subtract/3` `ord_symdiff/3` | 和・共通・差・片方だけ |
| `ord_add_element/3` `ord_insert/3` `ord_del_element/3` `ord_selectchk/3` | 足す（2 つ）・消す・取り出す |
| `ord_subset/2` `ord_disjoint/2` `ord_intersect/2,3` `ord_seteq/2` | ふくむ・重ならない・重なる・同じ |
| `empty_nb_set/1` `add_nb_set/2,3` `gen_nb_set/2` `nb_set_to_list/2` `size_nb_set/2` | 後もどりしても消えない集まり |
| `vertices_edges_to_ugraph/3` `vertices/2` `edges/2` | グラフを作る・点・線 |
| `add_vertices/3` `del_vertices/3` `add_edges/3` `del_edges/3` `connect_ugraph/3` | 点や線を足す・消す・始まりの点を足してつなぐ |
| `neighbours/3` `neighbors/3` `reachable/3` `transitive_closure/2` | となり・行ける所・行ける所を全部線に |
| `top_sort/2` `ugraph_layers/2` `transpose_ugraph/2` `complement/2` `compose/3` `ugraph_union/3` | 順番に並べる・段に分ける・逆向き・反対・つなぐ・合わせる |

## 節を足す・消す・調べる
| 述語 | 意味 |
|---|---|
| `assertz/1,2` `asserta/1,2` `assert/1,2` | 足す（2 は番号ももらう） |
| `retract/1` `retractall/1` `erase/1` `abolish/1` | 消す |
| `clause/2,3` `instance/2` | 節の中身を見る・番号から見る |
| `listing/1` `portray_clause/1` | 節を書き出す |
| `dynamic/1,2` `discontiguous/1` `multifile/1` | 述語の性質を決める |
| `volatile/1` `thread_local/1` `noprofile/1` | SWI-Prolog のための名前（`thread_local` は `dynamic` と同じ） |
| `copy_predicate_clauses/2` | 節を全部写す |
| `current_predicate/1,2` `predicate_property/2` | ある述語・その性質 |
| `recorda/2,3` `recordz/2,3` `recorded/2,3` `current_key/1` | 名前を付けて記録する |
| `nb_setval/2` `nb_getval/2` `b_setval/2` `b_getval/2` `nb_current/2` `nb_delete/1` | グローバル変数 |
| `flag/3` `set_flag/2` `get_flag/2` | 数えるための変数 |
| `table/1` `untable/1` `abolish_all_tables/0` `current_table/2` `tnot/1` | tabling（[6 章](06-oboeru.md)）・表を使う否定 |

## 読みこみ・モジュール
| 述語 | 意味 |
|---|---|
| `consult/1` `./2` `reconsult/1` `load_files/2` | 読みこむ |
| `ensure_loaded/1` `include/1` `initialization/1,2` | まだなら読む・その場に入れる・読んだあとに動かす |
| `module/1` `use_module/1,2` `reexport/1,2` `autoload/1,2` | モジュール（[11 章](11-module.md)） |
| `import/1` `import_module/2` `current_module/1` `module_property/2` | モジュールを調べる・つなぐ |
| `meta_predicate/1` `module_transparent/1` `context_module/1` `strip_module/3` `@/2` | ゴールを受けとる述語のため |
| `exists_source/1,2` `prolog_load_context/2` | そのファイルがあるか・読みこみ中の場所 |
| `expand_term/2` `expand_goal/2` `dcg_translate_rule/2` | 読んだ項の変換 |
| `op/3` `current_op/3` `char_conversion/2` `current_char_conversion/2` | 演算子・文字の置きかえ |
| `encoding/1` `public/1` `set_module/1` `redefine_system_predicate/1` `license/1,2` `style_check/1` `set_prolog_gc_thread/1` `set_prolog_stack/2` | SWI-Prolog のための名前（何もしない） |

## 書く
| 述語 | 意味 |
|---|---|
| `write/1,2` `writeln/1,2` `print/1,2` `writeq/1,2` `write_canonical/1,2` | 項を書く（[8 章](08-nyushutsuryoku.md)） |
| `write_term/2,3` `write_length/3` | 細かく決めて書く・書いた長さ |
| `nl/0,1` `tab/1,2` `put_char/1,2` `put_code/1,2` `put_byte/1,2` | 改行・空白・1 文字・1 バイト |
| `format/1,2,3` `sformat/2,3` `with_output_to/2` | 形をととのえる・文字列に・書いたものを値に |
| `format_time/3` `ansi_format/3` | 時刻の形・色 |
| `print_message/2` `message_to_codes/3` | お知らせやエラーを出す・文字に |
| `flush_output/0,1` | たまった分をすぐ書く |

## 読む・ストリーム
| 述語 | 意味 |
|---|---|
| `read/1,2` `read_term/2,3` | 項を読む |
| `get_char/1,2` `get_code/1,2` `get_byte/1,2` `peek_char/1,2` `peek_code/1,2` `peek_byte/1,2` | 1 つ読む・のぞく |
| `read_line_to_string/2` `read_line_to_codes/2,3` `read_string/3,5` | 1 行・長さや区切りで |
| `read_stream_to_codes/2,3` `read_file_to_string/3` `read_file_to_codes/3` `read_file_to_terms/3` | 全部 |
| `phrase_from_file/2,3` | ファイルを DCG で読む |
| `open/3,4` `close/1,2` `open_string/2` | 開く・閉じる・文字列をファイルのように |
| `current_input/1` `current_output/1` `set_input/1` `set_output/1` | 今の入出力 |
| `stream_property/2` `set_stream/2` `set_stream_position/2` `at_end_of_stream/0,1` | 性質・位置・終わりか |
| `line_count/2` `line_position/2` `character_count/2` | 行・けた・文字の数 |
| `copy_stream_data/2` `prompt/2` `prompt1/1` | 残りを全部写す・（`prompt` は何もしない） |

## ファイル・システム
| 述語 | 意味 |
|---|---|
| `exists_file/1` `exists_directory/1` `access_file/2` `same_file/2` | あるか・使えるか・同じか |
| `file_base_name/2` `file_directory_name/2` `file_name_extension/3` `directory_file_path/3` | 名前を分ける・作る |
| `absolute_file_name/2,3` `is_absolute_file_name/1` `expand_file_name/2` | 全部の道・`*` を開く |
| `directory_files/2` `make_directory/1` `delete_directory/1` `working_directory/2` `chdir/1` | フォルダ |
| `delete_file/1` `rename_file/2` `size_file/2` `time_file/2` `tmp_file/2` `tmp_file_stream/3` | ファイル |
| `shell/1,2` `getenv/2` `setenv/2` `unsetenv/1` `sleep/1` | コマンド・環境変数・待つ |
| `get_time/1` `stamp_date_time/3` `date_time_stamp/2` `parse_time/2,3` | 時刻と日付の変換 |
| `date_time_value/3` `day_of_the_week/2` `day_of_the_year/2` | 日付の一部・曜日・何日目 |
| `statistics/2` `time/1` | 使った時間など・ゴールの時間 |
| `garbage_collect/0` `garbage_collect_atoms/0` `garbage_collect_clauses/0` `trim_stacks/0` | すぐに片づける |
| `current_prolog_flag/2` `set_prolog_flag/2` `create_prolog_flag/3` | 設定（[12 章](12-kimari.md)） |
| `thread_self/1` `with_mutex/2` `version/0` | スレッドのかわり（いつも `main`・そのまま呼ぶ）・何もしない |

## エラーと調べもの
| 述語 | 意味 |
|---|---|
| `must_be/2` `is_of_type/2` `current_type/3` `is_list_or_partial/1` | 種類を確かめる |
| `type_error/2` `domain_error/2` `existence_error/2,3` `permission_error/3` `instantiation_error/1` `uninstantiation_error/1` `representation_error/1` `resource_error/1` `syntax_error/1` | 決まったエラーを投げる |
| `assertion/1` | 成り立たなければエラー |
| `trace/0` `notrace/0` `tracing/0` | 1 歩ずつ動かす・やめる・今そうか（[2 章](02-program.md)） |
| `spy/1` `nospy/1` `nospyall/0` `debug/0` `nodebug/0` | 見はる述語を決める・はずす・全部はずす・見はりながら動かす・やめる |
| `debug/1,3` `nodebug/1` `debugging/0,1,2` `list_debug_topics/0` `debug_message_context/1` | 話題ごとに書き出す・出すか決める |
| `option/2,3` `select_option/3,4` `merge_options/3` `meta_options/3` | オプションのリスト |
| `main/0` `argv_options/3` | 自分で書いた `main`（引数 1 個）を呼んで終わる・引数を分ける |

## 属性つき変数
| 述語 | 意味 |
|---|---|
| `dif/2` `freeze/2` `frozen/2` `when/2` | ちがう・待って動かす（[10 章](10-seiyaku.md)） |
| `put_attr/3` `get_attr/3` `del_attr/2` `put_attrs/2` `get_attrs/2` `del_attrs/1` | 印を付ける・見る・消す |
| `call_residue_vars/2` | 呼んだあとに残った属性つき変数 |

## DCG
| 述語 | 意味 |
|---|---|
| `phrase/2,3` `call_dcg/3` | 規則で読む（[9 章](09-dcg.md)） |

`library(dcg/basics)`:

| 規則 | 意味 |
|---|---|
| `integer//1` `float//1` `number//1` `digit//1` `digits//1` | 数・数字 |
| `xinteger//1` `xdigit//1` `xdigits//1` | 16 進数 |
| `blank//0` `blanks//0` `white//0` `whites//0` `blanks_to_nl//0` | 空白 |
| `nonblank//1` `nonblanks//1` `string//1` `string_without//2` `remainder//1` | 文字の並び |
| `csym//1` `csyms//0` `alpha_to_lower//1` `prolog_symbol//1` `prolog_var_name//1` | 名前の文字・小文字にして・記号・変数の名前 |
| `atom//1` `eol//0` `eos//0` | アトムを書く・行の終わり・全部の終わり |

`library(dcg/high_order)`: `sequence//2,3,5`（並び）・`optional//2`（あれば）・`foreach//2,3`（答えの数だけ）

## 整数の制約（`library(clpfd)`）
| 述語 | 意味 |
|---|---|
| `#=/2` `#\=/2` `#</2` `#=</2` `#>/2` `#>=/2` | 式の関係 |
| `#\/1` `#/\/2` `#\//2` `#\/2` `#==>/2` `#<==/2` `#<==>/2` | でない・かつ・または・どちらか片方・ならば・逆・同じ |
| `in/2` `ins/2` | 範囲 |
| `label/1` `labeling/2` `indomain/1` | 値を決める |
| `all_different/1` `all_distinct/1` `sum/3` `scalar_product/4` | 全部ちがう・合計・重みつきの合計 |
| `lex_chain/1` `chain/2` `tuples_in/2` `element/3` `global_cardinality/2,3` | 辞書の順・大小の順・組の中から・n 番目・それぞれの個数 |
| `circuit/1` `cumulative/1,2` `serialized/2` `disjoint2/1` `automaton/3` | ひと回り・仕事の重なり・重ならない仕事・重ならない四角・状態の移りかわり |
| `transpose/2` `zcompare/3` | 縦と横を入れかえる・くらべた答えを制約に |
| `fd_var/1` `fd_inf/2` `fd_sup/2` `fd_size/2` `fd_dom/2` `fd_degree/2` | 残っている範囲を調べる |

## 項をプログラムとして扱う
| 述語 | 意味 |
|---|---|
| `comma_list/2` `semicolon_list/2` `mkconj/3` `mkdisj/3` | `(a,b)` や `(a;b)` とリスト・つなぐ |
| `pi_head/2` `head_name_arity/3` `extend_goal/3` `is_control_goal/1` `is_predicate_indicator/1` | `名前/数` と頭・引数を足す・調べる |

## 古い書き方のため
新しいプログラムでは、右の述語を使います。

| 述語 | かわり |
|---|---|
| `see/1` `seen/0` `seeing/1` `tell/1` `told/0` `telling/1` `append/1` | `open/3`・`close/1`・`set_input/1` など |
| `put/1,2` `get/1` `get0/1,2` `skip/1` `ttyflush/0` | `put_char/1`・`get_char/1` など |
| `display/1,2` `displayq/1,2` `write_ln/1` | `write_canonical/1`・`writeln/1` |
| `concat/3` `concat_atom/2,3` `atomic_concat/3` `string_to_list/2` `substring/4` | `atom_concat/3`・`atomic_list_concat/2`・`string_codes/2`・`sub_string/5` |
| `checklist/2` `sublist/3` `merge/3` `merge_set/3` `proper_list/1` | `maplist/2`・`include/3`・`msort/2`・`sort/2`・`is_list/1` |
| `free_variables/2` `hash_term/2` `genarg/3` `C/3` | `term_variables/2`・`term_hash/2`・`arg/3`・`phrase/3` |
| `on_exception/3` `raise_exception/1` `setup_and_call_cleanup/3` | `catch/3`・`throw/1`・`setup_call_cleanup/3` |
| `prolog_flag/2` `unknown/2` | `current_prolog_flag/2`・`set_prolog_flag/2` |
| `atom_to_chars/2` `number_to_chars/2` `read_from_chars/2` `write_to_chars/2` `format_to_chars/3` `with_output_to_chars/2` `open_chars_stream/2` | `atom_codes/2`・`format/3`・`with_output_to/2` など |
| `read_from_codes/2` `write_to_codes/2` `write_term_to_codes/3` `format_to_codes/3` `with_output_to_codes/2` `open_codes_stream/2` | 同じ |
