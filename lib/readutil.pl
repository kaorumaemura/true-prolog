:- module(readutil,[read_file_to_codes/3,read_file_to_string/3,read_file_to_terms/3,read_line_to_codes/2,read_line_to_codes/3,read_line_to_string/2,read_stream_to_codes/2,read_stream_to_codes/3]).
:- set_prolog_flag(double_quotes,string).
read_line_to_string(S,L) :- '$read_line'(S,L0,E), ( E =:= -1, L0 == "" -> L = end_of_file ; cr(L0,L1), L = L1 ).
cr(S,T) :- string_length(S,N), ( N > 0, N1 is N-1, sub_string(S,N1,1,0,C), string_codes(C,[13]) -> sub_string(S,0,N1,_,T) ; T = S ).
read_line_to_codes(S,L) :- '$read_line'(S,L0,E), ( E =:= -1, L0 == "" -> L = -1 ; cr(L0,L1), string_codes(L1,L) ).
read_line_to_codes(S,L,T) :- '$read_line'(S,L0,E), string_codes(L0,C), ( E =:= -1 -> append(C,T,L) ; append(C,[E|T],L) ).
read_stream_to_codes(S,L) :- read_stream_to_codes(S,L,[]).
read_stream_to_codes(S,L,T) :- '$read_n'(S,-1,X), string_codes(X,C), append(C,T,L).
file(F,G,S) :- setup_call_cleanup(open(F,read,S),G,close(S)).
read_file_to_codes(F,L,O) :- file(F,read_stream_to_codes(S,L0),S), ( O = tail(T) -> true ; is_list(O), memberchk(tail(T),O) -> true ; T = [] ), append(L0,T,L).
read_file_to_string(F,X,_) :- file(F,'$read_n'(S,-1,X0),S), X = X0.
read_file_to_terms(F,L,O) :- ( is_list(O), memberchk(tail(T),O) -> true ; T = [] ), file(F,terms(S,L0,T),S), L = L0.
terms(S,L,T) :- read(S,X), ( X == end_of_file -> L = T ; L = [X|L1], terms(S,L1,T) ).
