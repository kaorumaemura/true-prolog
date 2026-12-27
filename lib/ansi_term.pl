:- module(ansi_term,[ansi_format/3]).
ansi_format(At,F,A) :- current_output(S), ( stream_property(S,tty(true)) -> ( is_list(At) -> L = At ; L = [At] ), findall(C,(member(X,L),code(X,C)),Cs), atomic_list_concat(Cs,;,P), format('\e[~wm',[P]), format(F,A), write('\e[0m') ; format(F,A) ).
code(bold,1).
code(faint,2).
code(italic,3).
code(underline,4).
code(fg(C),N) :- col(C,K), N is 30+K.
code(bg(C),N) :- col(C,K), N is 40+K.
code(hfg(C),N) :- col(C,K), N is 90+K.
code(hbg(C),N) :- col(C,K), N is 100+K.
col(C,K) :- nth0(K,[black,red,green,yellow,blue,magenta,cyan,white],C), !.
