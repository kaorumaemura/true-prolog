:- module(edinburgh,[reconsult/1,see/1,seen/0,seeing/1,tell/1,told/0,telling/1,append/1,put/1,put/2,get/1,get0/1,get0/2,skip/1,ttyflush/0]).
see(F) :- ( nonvar(F), F = '$stream'(_) -> set_input(F) ; F == user -> set_input(user_input) ; catch(stream_property(S,file_name(F)),_,fail), stream_property(S,input) -> set_input(S) ; open(F,read,S), set_input(S) ).
seen :- current_input(S), close(S), set_input(user_input).
seeing(S) :- current_input(S).
tell(F) :- to(F,write).
append(F) :- to(F,append).
to(F,M) :- ( nonvar(F), F = '$stream'(_) -> set_output(F) ; F == user -> set_output(user_output) ; stream_property(S,file_name(F)), stream_property(S,output) -> set_output(S) ; open(F,M,S), set_output(S) ).
told :- current_output(S), close(S), set_output(user_output).
telling(S) :- current_output(S).
put(C) :- X is C, put_code(X).
put(S,C) :- X is C, put_code(S,X).
get0(C) :- get_code(C).
get0(S,C) :- get_code(S,C).
get(C) :- get_code(X), ( X == 32 -> get(C) ; X =\= -1, X < 33 -> get(C) ; C = X ).
skip(C) :- ( atom(C) -> char_code(C,X) ; X = C ), repeat, get_code(Y), ( Y == X ; Y == -1 ), !.
ttyflush :- flush_output(user_output).
reconsult(F) :- consult(F).
