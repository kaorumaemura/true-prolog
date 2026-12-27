% old names
:- module(backcomp,['C'/3,checklist/2,concat/3,concat_atom/2,concat_atom/3,displayq/1,displayq/2,display/1,display/2,merge/3,merge_set/3,setup_and_call_cleanup/3,string_to_list/2,sublist/3,substring/4,write_ln/1,free_variables/2,hash_term/2,on_exception/3,raise_exception/1,genarg/3,prolog_flag/2,atomic_concat/3,unknown/2,proper_list/1]).
:- meta_predicate checklist(1,?), sublist(1,?,?), setup_and_call_cleanup(0,0,0), on_exception(?,0,0).
'C'([X|S],X,S).
checklist(G,L) :- maplist(G,L).
concat(A,B,C) :- atomic_list_concat([A,B],C).
atomic_concat(A,B,C) :- atomic_list_concat([A,B],C).
concat_atom(L,R) :- atomic_list_concat(L,R).
concat_atom(L,S,R) :- atomic_list_concat(L,S,R).
displayq(T) :- write_term(T,[quoted(true),ignore_ops(true)]).
displayq(S,T) :- write_term(S,T,[quoted(true),ignore_ops(true)]).
display(T) :- write_term(T,[ignore_ops(true)]).
display(S,T) :- write_term(S,T,[ignore_ops(true)]).
merge(A,B,C) :- append(A,B,D), msort(D,C).
merge_set(A,B,C) :- append(A,B,D), sort(D,C).
setup_and_call_cleanup(S,G,C) :- setup_call_cleanup(S,G,C).
string_to_list(S,L) :- ( nonvar(S) -> string_codes(S,L) ; string_codes(S,L) ).
sublist(G,L,R) :- include(G,L,R).
substring(S,B,L,R) :- B0 is B-1, sub_string(S,B0,L,_,R).
write_ln(T) :- writeln(T).
free_variables(T,V) :- term_variables(T,V).
hash_term(T,H) :- term_hash(T,H).
on_exception(E,G,R) :- catch(G,E,R).
raise_exception(E) :- throw(E).
genarg(N,T,A) :- arg(N,T,A).
prolog_flag(F,V) :- current_prolog_flag(F,V).
unknown(O,N) :- current_prolog_flag(unknown,O), set_prolog_flag(unknown,N).
proper_list(L) :- is_list(L).
