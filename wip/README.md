# 書きかけ（2026-12-27）。まだビルドしていない・試していない
- `cyclic.c` = 循環項 + 変種の表（tabling の土台）。`src/` に置く
- `step.py` = `src/term.c`・`tp.h`・`main.c`・`engine.c`・`Makefile` への変更（リポジトリの一番上で `python3 wip/step.py`）
- まだない物: `src/sys.c`（ファイル操作など）、engine.c の `resume_goal()`（`$pending` のあと元のゴールへ戻る）、boot.pl の `$undef`・`$scc`・`$pending`・`$unknown`・`$vt_*`
- `must.txt` = must_be のテスト（SWI とまだ違う）。`exports.pl`・`miss.pl` = SWI とくらべて足りない述語を出す（miss.pl の中のパスを直して使う）
