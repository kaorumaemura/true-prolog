:- module(strings,[dedent_lines/3,indent_lines/3,indent_lines/4,interpolate_string/4,string_lines/2]).
:- set_prolog_flag(double_quotes,string).
string_lines(S,L) :- ( var(S) -> must_be(list,L), atomics_to_string(L,"\n",S) ; split_string(S,"\n","",L0), ( append(L1,[""],L0) -> L = L1 ; L = L0 ) ).
indent_lines(P,S,T) :- indent_lines(nonblank,P,S,T).
nonblank(L) :- split_string(L,""," \t",[X]), X \== "".
:- meta_predicate indent_lines(1,?,?,?).
indent_lines(G,P,S,T) :- split_string(S,"\n","",L), maplist(ind(G,P),L,M), atomics_to_string(M,"\n",T).
ind(G,P,L,M) :- ( call(G,L) -> string_concat(P,L,M) ; M = L ).
dedent_lines(S,T,_) :- split_string(S,"\n","",L), findall(N,(member(X,L),nonblank(X),lead(X,N)),Ns), ( Ns == [] -> K = 0 ; min_list(Ns,K) ), maplist(ded(K),L,M), atomics_to_string(M,"\n",T).
lead(X,N) :- string_codes(X,C), ld(C,0,N).
ld([C|T],N0,N) :- ( C == 32 ; C == 9 ), !, N1 is N0+1, ld(T,N1,N).
ld(_,N,N).
ded(K,X,Y) :- string_length(X,N), ( N >= K -> sub_string(X,K,_,0,Y) ; Y = "" ).
interpolate_string(S,T,M,_) :- string_codes(S,C), ip(C,M,D), string_codes(T,D).
ip([],_,[]).
ip([0'{|C],M,D) :- append(N,[0'}|R],C), atom_codes(A,N), memberchk(A=V,M), !, format(codes(D,D1),'~w',[V]), ip(R,M,D1).
ip([X|C],M,[X|D]) :- ip(C,M,D).
