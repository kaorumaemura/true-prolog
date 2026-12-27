:- module(ctypes,[is_alnum/1,is_alpha/1,is_ascii/1,is_cntrl/1,is_csym/1,is_csymf/1,is_digit/1,is_digit/3,is_endfile/1,is_endline/1,is_graph/1,is_lower/1,is_newline/1,is_newpage/1,is_paren/2,is_period/1,is_print/1,is_punct/1,is_quote/1,is_space/1,is_upper/1,is_white/1,to_lower/2,to_upper/2,upper_lower/2]).
is_alnum(C) :- code_type(C,alnum).
is_alpha(C) :- code_type(C,alpha).
is_ascii(C) :- integer(C), C >= 0, C < 128.
is_cntrl(C) :- code_type(C,cntrl).
is_csym(C) :- code_type(C,csym).
is_csymf(C) :- code_type(C,csymf).
is_digit(C) :- code_type(C,digit).
is_digit(C,B,W) :- must_be(between(2,36),B), code_type(C,alnum), '$tolower'(C,D), ( D >= 0'0, D =< 0'9 -> W is D-0'0 ; D >= 0'a, D =< 0'z, W is D-0'a+10 ), W < B.
is_endfile(-1).
is_endline(C) :- integer(C), C >= 10, C =< 13.
is_graph(C) :- code_type(C,graph).
is_lower(C) :- code_type(C,lower).
is_newline(10).
is_newpage(12).
is_paren(0'(,0')).
is_paren(0'[,0']).
is_paren(0'{,0'}).
is_period(C) :- memberchk(C,".?!").
is_print(C) :- code_type(C,print).
is_punct(C) :- code_type(C,punct).
is_quote(C) :- memberchk(C,"'\"`").
is_space(C) :- code_type(C,space).
is_upper(C) :- code_type(C,upper).
is_white(C) :- code_type(C,white).
to_lower(U,L) :- '$tolower'(U,L).
to_upper(L,U) :- '$toupper'(L,U).
upper_lower(U,L) :- ( nonvar(U) -> code_type(U,upper), '$tolower'(U,L) ; code_type(L,lower), '$toupper'(L,U) ).
