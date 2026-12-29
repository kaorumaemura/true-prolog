% true-prolog: part of system written in Prolog
'$and'(A,B,C) :- '$body'(A,C), '$body'(B,C).
'$or'(A,_,C) :- '$body'(A,C).
'$or'(_,B,C) :- '$body'(B,C).
'$ite'(I,T,_,C) :- call(I), !, '$body'(T,C).
'$ite'(_,_,E,C) :- '$body'(E,C).
'$soft'(I,T,E,C) :- ( call(I) *-> '$body'(T,C) ; '$body'(E,C) ).
'$then'(I,T,C) :- call(I), !, '$body'(T,C).
'$softthen'(I,T,C) :- call(I), '$body'(T,C).
'$not'(G) :- call(G), !, fail.
'$not'(_).
true.
otherwise.
fail :- fail.
false :- fail.
(A,B) :- call((A,B)).
(A;B) :- call((A;B)).
(A->B) :- call((A->B)).
(A*->B) :- call((A*->B)).
\+ G :- \+ call(G).
once(G) :- call(G), !.
ignore(G) :- ( call(G) -> true ; true ).
not(G) :- \+ call(G).
apply(G,L) :- G =.. L0, append(L0,L,L1), H =.. L1, call(H).
forall(C,A) :- \+ ( call(C), \+ call(A) ).
repeat.
repeat :- repeat.
call_cleanup(G,C) :- setup_call_cleanup(true,G,C).
% '$scc' leaves a choice point. when it is cut or left by an exception, the engine calls '$wakeup' with '$cl'(C)
setup_call_cleanup(S,G,C) :- setup_call_catcher_cleanup(S,G,_,C).
setup_call_catcher_cleanup(S,G,W,C) :- '$scc_on', once(S), '$must'(callable,C), '$scc_run'(G,'$cl'(_,W,C)).
'$scc_run'(G,R) :- '$scc'(R), '$choice'(B0), call(G), '$choice'(B1), ( B0 == B1, arg(1,R,exit), !, '$nop' ; B0 \== B1 ).
'$nop'.	% call: cleanup runs here
'$scc'(_).
'$scc'('$cl'(_,W,C)) :- W = fail, call(C), fail.
halt :- halt(0).

% ---- errors
'$type_error'(T,V) :- throw(error(type_error(T,V),_)).
'$dom_error'(T,V) :- throw(error(domain_error(T,V),_)).
'$inst_error' :- throw(error(instantiation_error,_)).
must_be(T,X) :- ( '$type_ok'(T,X) -> true ; '$not_type'(T,X) ).
is_of_type(T,X) :- '$type_ok'(T,X), !.
'$type_ok'(T,_) :- var(T), !, '$inst_error'.
'$type_ok'(integer,X) :- integer(X).
'$type_ok'(atom,X) :- atom(X).
'$type_ok'(atomic,X) :- atomic(X).
'$type_ok'(callable,X) :- callable(X).
'$type_ok'(var,X) :- var(X).
'$type_ok'(boolean,X) :- ( X == true ; X == false ), !.
'$type_ok'(list,X) :- is_list(X).
'$type_ok'(proper_list,X) :- is_list(X).
'$type_ok'(list(T),X) :- is_list(X), '$all_type'(X,T).
'$type_ok'(nonneg,X) :- integer(X), X >= 0.
'$type_ok'(positive_integer,X) :- integer(X), X > 0.
'$type_ok'(negative_integer,X) :- integer(X), X < 0.
'$type_ok'(between(L,H),X) :- ( integer(L), integer(H) -> integer(X) ; number(X) ), X >= L, X =< H.
'$type_ok'(oneof(L),X) :- nonvar(X), memberchk(X,L).
'$type_ok'(any,_).
'$type_ok'(nonvar,X) :- nonvar(X).
'$type_ok'(number,X) :- number(X).
'$type_ok'(float,X) :- float(X).
'$type_ok'(rational,X) :- rational(X).
'$type_ok'(compound,X) :- compound(X).
'$type_ok'(constant,X) :- atomic(X).
'$type_ok'(symbol,X) :- atom(X).
'$type_ok'(string,X) :- string(X).
'$type_ok'(ground,X) :- ground(X).
'$type_ok'(cyclic,X) :- cyclic_term(X).
'$type_ok'(acyclic,X) :- acyclic_term(X).
'$type_ok'(pair,X) :- nonvar(X), X = _-_.
'$type_ok'(char,X) :- atom(X), atom_length(X,1).
'$type_ok'(code,X) :- integer(X), X >= 0, X =< 0x10ffff.
'$type_ok'(chars,X) :- is_list(X), '$all_type'(X,char).
'$type_ok'(codes,X) :- is_list(X), '$all_type'(X,code).
'$type_ok'(text,X) :- ( atom(X) ; string(X) ; '$type_ok'(chars,X) ; '$type_ok'(codes,X) ), !.
'$type_ok'(encoding,X) :- atom(X), memberchk(X,[utf8,octet,ascii,iso_latin_1,text,unicode_be,unicode_le,utf16be,utf16le,wchar_t]).
'$type_ok'(type,X) :- nonvar(X), '$clause_type'(X).
'$clause_type'(T) :- functor(T,N,A), memberchk(N/A,[integer/0,atom/0,atomic/0,callable/0,var/0,boolean/0,list/0,proper_list/0,list/1,nonneg/0,positive_integer/0,negative_integer/0,between/2,oneof/1,any/0,nonvar/0,number/0,float/0,rational/0,
   compound/0,constant/0,symbol/0,string/0,ground/0,cyclic/0,acyclic/0,pair/0,char/0,code/0,chars/0,codes/0,text/0,encoding/0,type/0]).
'$all_type'([],_).
'$all_type'([X|T],Ty) :- '$type_ok'(Ty,X), !, '$all_type'(T,Ty).
'$not_type'(T,X) :- \+ '$clause_type'(T), !, throw(error(existence_error(type,T),X)).
'$not_type'(var,X) :- !, throw(error(uninstantiation_error(X),_)).
'$not_type'(cyclic,X) :- !, '$dom_error'(cyclic_term,X).
'$not_type'(acyclic,X) :- !, '$dom_error'(acyclic_term,X).
'$not_type'(_,X) :- var(X), !, '$inst_error'.
'$not_type'(ground,_) :- !, '$inst_error'.
'$not_type'(list,X) :- !, '$not_list'(X,list).
'$not_type'(list(T),X) :- !, '$not_elem'(X,T).
'$not_type'(chars,X) :- !, '$not_elem'(X,char).
'$not_type'(codes,X) :- !, '$not_elem'(X,code).
'$not_type'(T,X) :- '$type_error'(T,X).
'$not_list'(X,T) :- '$partial'(X) -> '$inst_error' ; '$type_error'(T,X).
'$not_elem'(X,T) :- ( is_list(X) -> member(E,X), \+ '$type_ok'(T,E), !, '$not_type'(T,E) ; '$not_list'(X,list(T)) ).
'$must'(integer,X) :- !, ( integer(X) -> true ; var(X) -> '$inst_error' ; '$type_error'(integer,X) ).
'$must'(nonneg,X) :- !, '$must'(integer,X), ( X >= 0 -> true ; '$type_error'(not_less_than_zero,X) ).
'$must'(positive_integer,X) :- !, '$must'(integer,X), ( X > 0 -> true ; '$type_error'(not_less_than_one,X) ).
'$must'(callable,X) :- !, ( callable(X) -> true ; var(X) -> '$inst_error' ; '$type_error'(callable,X) ).
'$must'(atom,X) :- !, ( atom(X) -> true ; var(X) -> '$inst_error' ; '$type_error'(atom,X) ).
'$must'(var,X) :- !, ( var(X) -> true ; throw(error(uninstantiation_error(X),_)) ).
'$must'(boolean,X) :- !, ( var(X) -> '$inst_error' ; (X == true ; X == false) -> true ; '$type_error'(bool,X) ).
'$must'(list,X) :- !, ( is_list(X) -> true ; '$type_error'(list,X) ).
'$must'(_,_).
type_error(T,V) :- '$type_error'(T,V).
domain_error(T,V) :- '$dom_error'(T,V).
instantiation_error(_) :- '$inst_error'.
% list or partial list
'$plist'(L) :- '$len'(L,_,T), ( var(T) -> true ; T == [] ).
'$chk_list'(L) :- '$partial'(L) -> true ; '$type_error'(list,L).
'$partial'(L) :- var(L), !.
'$partial'([]).
'$partial'([_|T]) :- '$partial'(T).

% ---- all solutions
findall(T,G,L) :- findall(T,G,L,[]).
findall(T,G,L,E) :- '$chk_list'(L), '$fa_new'(K), '$fa_run'(K,T,G), '$fa_get'(K,L0,E), L = L0.
'$fa_run'(K,T,G) :- call(G), '$fa_add'(K,T), fail.
'$fa_run'(_,_,_).
aggregate_all(S,_,_) :- var(S), !, '$inst_error'.
aggregate_all(count,G,N) :- !, findall(x,G,L), length(L,N).
aggregate_all(sum(E),G,S) :- !, findall(E,G,L), sum_list(L,S).
aggregate_all(bag(E),G,L) :- !, findall(E,G,L).
aggregate_all(set(E),G,S) :- !, findall(E,G,L), sort(L,S).
aggregate_all(max(E,W),G,max(M,V)) :- !, findall(E-W,G,L), L = [H|T], '$agg_w'(T,H,1,M-V).
aggregate_all(min(E,W),G,min(M,V)) :- !, findall(E-W,G,L), L = [H|T], '$agg_w'(T,H,-1,M-V).
aggregate_all(max(E),G,M) :- !, findall(E,G,L), L = [H|T], M0 is H, '$agg_max'(T,M0,M).
aggregate_all(min(E),G,M) :- !, findall(E,G,L), L = [H|T], M0 is H, '$agg_min'(T,M0,M).
aggregate_all(S,G,R) :- '$agg_tmpl'(S,T), findall(T,G,L), '$agg_list'(S,L,R).
% template to collect, and the result from collected list
'$agg_tmpl'(S,_) :- var(S), !, '$inst_error'.
'$agg_tmpl'(count,x) :- !.
'$agg_tmpl'(sum(E),E) :- !.
'$agg_tmpl'(max(E),E) :- !.
'$agg_tmpl'(min(E),E) :- !.
'$agg_tmpl'(max(E,W),E-W) :- !.
'$agg_tmpl'(min(E,W),E-W) :- !.
'$agg_tmpl'(bag(E),E) :- !.
'$agg_tmpl'(set(E),E) :- !.
'$agg_tmpl'(S,T) :- compound(S), S =.. [F|As], maplist('$agg_tmpl',As,Ts), T =.. [F|Ts].
'$agg_list'(count,L,N) :- !, length(L,N).
'$agg_list'(sum(_),L,S) :- !, sum_list(L,S).
'$agg_list'(bag(_),L,L) :- !.
'$agg_list'(set(_),L,S) :- !, sort(L,S).
'$agg_list'(max(_),L,M) :- !, L = [H|T], M0 is H, '$agg_max'(T,M0,M).
'$agg_list'(min(_),L,M) :- !, L = [H|T], M0 is H, '$agg_min'(T,M0,M).
'$agg_list'(max(_,_),L,max(M,W)) :- !, L = [H|T], '$agg_w'(T,H,1,M-W).
'$agg_list'(min(_,_),L,min(M,W)) :- !, L = [H|T], '$agg_w'(T,H,-1,M-W).
'$agg_list'(S,L,R) :- L \== [], S =.. [F|As], '$agg_cols'(As,1,L,Rs), R =.. [F|Rs].
'$agg_cols'([],_,_,[]).
'$agg_cols'([S|Ss],I,L,[R|Rs]) :- findall(X,(member(T,L),arg(I,T,X)),C), '$agg_list'(S,C,R), I1 is I+1, '$agg_cols'(Ss,I1,L,Rs).
'$agg_w'([],M,_,M).
'$agg_w'([X-W|T],M0-W0,S,M) :- ( S*X > S*M0 -> '$agg_w'(T,X-W,S,M) ; '$agg_w'(T,M0-W0,S,M) ).
'$agg_max'([],M,M).
'$agg_max'([X|T],M0,M) :- M1 is max(X,M0), '$agg_max'(T,M1,M).
'$agg_min'([],M,M).
'$agg_min'([X|T],M0,M) :- M1 is min(X,M0), '$agg_min'(T,M1,M).
'$strip'(G,G,V,V) :- var(G), !.
'$strip'(M:G,G1,V0,V1) :- nonvar(G), G = _:_, !, M = M, '$strip'(G,G1,V0,V1).
'$strip'(M:G,G1,V0,V1) :- nonvar(G), G = V^G2, !, '$strip'(M:G2,G1,[V|V0],V1).
'$strip'(V^G,G1,V0,V1) :- !, '$strip'(G,G1,[V|V0],V1).
'$strip'(G,G,V,V).
bagof(T,G,L) :-
    '$chk_list'(L), '$strip'(G,G1,[],Ex), term_variables(T-Ex,TV), term_variables(G1,GV), '$free'(GV,TV,FV),
    ( var(G1) -> '$inst_error' ; callable(G1) -> true ; '$type_error'(callable,G1) ),
    ( FV == [] -> findall(T,G1,L0), L0 \== [], L = L0
    ; W =.. [v|FV], findall(W-T,G1,L0), L0 \== [], keysort(L0,L1), '$bag'(L1,W,L) ).
'$free'([],_,[]).
'$free'([V|Vs],T,F) :- ( '$memq'(V,T) -> F = F1 ; F = [V|F1] ), '$free'(Vs,T,F1).
'$memq'(X,[Y|T]) :- ( X == Y -> true ; '$memq'(X,T) ).
'$bag'(L0,W,L) :- L0 = [W1-T1|R], '$pick'(R,W1,Ts,Rest), '$bag1'(Rest,W1,[T1|Ts],W,L).
'$bag1'([],W1,L1,W,L) :- !, W = W1, L = L1.
'$bag1'(_,W1,L1,W,L) :- W = W1, L = L1.
'$bag1'(Rest,_,_,W,L) :- '$bag'(Rest,W,L).
'$pick'([],_,[],[]).
'$pick'([W-T|R],W1,Ts,Rest) :- ( '$variant'(W,W1) -> W = W1, Ts = [T|Ts1], '$pick'(R,W1,Ts1,Rest) ; Rest = [W-T|R1], '$pick'(R,W1,Ts,R1) ).
'$variant'(A,B) :- A == B, !.
'$variant'(A,B) :- copy_term(A,A1), copy_term(B,B1), '$numv'(A1), '$numv'(B1), A1 == B1.
'$numv'(T) :- term_variables(T,V), '$numv'(V,0).
'$numv'([],_).
'$numv'(['$VARN'(N)|T],N) :- N1 is N+1, '$numv'(T,N1).
A =@= B :- '$variant'(A,B).
A \=@= B :- \+ '$variant'(A,B).
setof(T,G,L) :- '$chk_list'(L), bagof(T,G,L0), sort(L0,L).
_^G :- call(G).

% ---- database
clause(H,B) :- '$clause'(H,B,_).
retract(C) :- '$strip_module'(C,user,M,C1), ( nonvar(C1), C1 = (H:-B) -> true ; H = C1, B = true ), ( M == user -> '$retract'(H,B) ; '$retract'(M:H,B) ).
'$retract'(H,B) :- ( var(H) -> '$inst_error' ; true ),
    '$strip_module'(H,user,_,H1), ( callable(H1), '$pred'(H,K,_), K \== dynamic, K \== undefined -> functor(H1,N,A), throw(error(permission_error(modify,static_procedure,N/A),_)) ; true ),
    '$clause'(H,B,R), '$erase'(R).
dynamic(L0) :- '$strip_module'(L0,user,M,L1), ( nonvar(L1), L1 = as(L,_) -> true ; L = L1 ), '$each_pi'(M:L,'$dynamic').
'$colon'(M,G) :- call(M:G).
@(G,M) :- call(M:G).
discontiguous(_).
multifile(_).
module_transparent(_).
meta_predicate(L) :- '$strip_module'(L,user,M,S), '$meta_list'(S,M).
'$meta_list'(V,_) :- var(V), !, '$inst_error'.
'$meta_list'((A,B),M) :- !, '$meta_list'(A,M), '$meta_list'(B,M).
'$meta_list'([],_) :- !.
'$meta_list'([A|B],M) :- !, '$meta_list'(A,M), '$meta_list'(B,M).
'$meta_list'(H,M) :- '$meta'(M:H).
'$each_pi'(L,_) :- var(L), !, '$inst_error'.
'$each_pi'([],_) :- !.
'$each_pi'([A|B],G) :- !, '$each_pi'(A,G), '$each_pi'(B,G).
'$each_pi'(M:L,G) :- ( var(L) ; L = [_|_] ; L = (_,_) ; L == [] ), !, '$each_pi'(L,'$in_mod'(M,G)).
'$each_pi'((A,B),G) :- !, '$each_pi'(A,G), '$each_pi'(B,G).
'$each_pi'(P,G) :- call(G,P).
'$in_mod'(M,G,P) :- call(G,M:P).
current_predicate(P0) :- '$strip_module'(P0,user,M,P), ( var(P) -> true ; P = _/_ -> true ; '$type_error'(predicate_indicator,P0) ), P = N/A,
    ( var(N) -> true ; atom(N) -> true ; '$type_error'(predicate_indicator,P0) ), ( var(A) -> true ; integer(A) -> true ; '$type_error'(predicate_indicator,P0) ),
    ( atom(N), integer(A) -> A >= 0, functor(H,N,A), '$pred'(M:H,K,C), K \== builtin, C > 0 ; '$preds'(M,L), member(P,L), functor(H,N,A), '$pred'(M:H,_,C), C > 0 ).
current_predicate(N,H0) :- '$strip_module'(H0,user,M,H), ( nonvar(H) -> functor(H,N,A), current_predicate(M:N/A) ; current_predicate(M:N/A), functor(H,N,A) ).
predicate_property(H0,P) :- '$strip_module'(H0,user,M,H), ( callable(H), '$pred'(M:H,undefined,_), functor(H,FN,FA), '$autolib'(FN,FA,Lib) -> '$use_file'(library(Lib),M,[FN/FA]) ; true ), ( var(H) -> '$preds'(M,L), member(N/A,L), functor(H,N,A) ; true ), '$pred'(M:H,K,C), K \== undefined,
    ( '$pprop'(K,C,P) ; P = meta_predicate(S), '$get_meta'(M:H,T), atom_chars(T,Cs), functor(H,N,_), '$meta_args'(Cs,As), S =.. [N|As] ; P = exported, functor(H,N,A), '$mod_file'(M,_,Ex), memberchk(N/A,Ex) ).
'$meta_args'([],[]).
'$meta_args'([C|T],[A|R]) :- ( char_type(C,digit(D)) -> A = D ; C == (/) -> A = (//) ; A = C ), '$meta_args'(T,R).
'$pprop'(_,_,defined).
'$pprop'(builtin,_,built_in).
'$pprop'(builtin,_,static).
'$pprop'(static,_,static).
'$pprop'(dynamic,_,dynamic).
'$pprop'(K,C,number_of_clauses(C)) :- K \== builtin.

clause(H,B,R) :- ( nonvar(R) -> '$ref_src'(R,H0,B0), '$strip_module'(H,user,M,H1), ( M == user -> H1 = H0 ; H0 = M:H1 ), B = B0 ; '$clause'(H,B,P), '$cref'(P,R) ).
assertz(C,R) :- assertz(C), '$last_ref'(R).
asserta(C,R) :- asserta(C), '$last_ref'(R).
assert(C,R) :- assertz(C), '$last_ref'(R).
instance(R,T) :- '$ref_src'(R,H,B), ( H = '$recorded'(_,_,V) -> T = V ; T = (H:-B) ).
:- '$dynamic'('$recorded'/3).
'$reckey'(K,N,A) :- ( var(K) -> '$inst_error' ; compound(K) -> functor(K,N,A) ; N = K, A = 0 ).
recordz(K,V) :- recordz(K,V,_).
recordz(K,V,R) :- '$reckey'(K,N,A), assertz('$recorded'(N,A,V)), '$last_ref'(R).
recorda(K,V) :- recorda(K,V,_).
recorda(K,V,R) :- '$reckey'(K,N,A), asserta('$recorded'(N,A,V)), '$last_ref'(R).
recorded(K,V) :- ( var(K) -> '$clause'('$recorded'(N,A,V),true,_), functor(K,N,A) ; '$reckey'(K,N,A), '$clause'('$recorded'(N,A,V),true,_) ).
recorded(K,V,R) :- ( var(K) -> true ; '$reckey'(K,N,A) ), '$clause'('$recorded'(N,A,V),true,P), '$cref'(P,R), ( var(K) -> functor(K,N,A) ; true ).
current_key(K) :- findall(N/A,'$clause'('$recorded'(N,A,_),true,_),L0), sort(L0,L), member(N/A,L), functor(K,N,A).
:- '$dynamic'('$flags'/2).
flag(K,O,N) :- ( '$flags'(K,O0) -> true ; O0 = 0 ), O = O0, V is N, retractall('$flags'(K,_)), assertz('$flags'(K,V)).
get_flag(K,V) :- ( '$flags'(K,V0) -> V = V0 ; V = 0 ).
set_flag(K,V) :- retractall('$flags'(K,_)), assertz('$flags'(K,V)).
nb_current(K,V) :- ( atom(K) -> true ; '$gvars'(L), member(K,L) ), catch(nb_getval(K,V0),_,fail), V = V0.
copy_predicate_clauses(F,T) :- '$strip_module'(F,user,M,FN/A), '$strip_module'(T,user,M2,TN/A), functor(H,FN,A), H =.. [_|As], H2 =.. [TN|As], ( clause(M:H,B), assertz((M2:H2:-B)), fail ; true ).
compound_name_arity(T,N,A) :- ( compound(T) -> functor(T,N,A) ; var(T) -> functor(T,N,A) ; '$type_error'(compound,T) ).
compound_name_arguments(T,N,As) :- ( compound(T) -> T =.. [N|As] ; var(T) -> T =.. [N|As] ; '$type_error'(compound,T) ).
nonground(T,V) :- term_variables(T,[V0|_]), V = V0.
is_most_general_term(T) :- ( is_list(T) -> L = T ; T =.. [_|L] ), '$all_type'(L,var), sort(L,S), length(L,N), length(S,N).
name(X,L) :- ( nonvar(X) -> atom_codes(X,L) ; atom_codes(A,L), ( catch(atom_number(A,N),_,fail) -> X = N ; X = A ) ).
call_dcg(G,S0,S) :- '$dcg_body'(G,A,B,Bd), A = S0, B = S, call(Bd).
at_halt(G) :- '$strip_module'(G,user,M,G1), ( nb_current_('$at_halt',L) -> true ; L = [] ), append(L,[M:G1],L1), nb_setval('$at_halt',L1).
nb_current_(K,V) :- catch('$nb_get'(K,V),_,fail).
halt(C) :- '$must'(integer,C), ( nb_current_('$at_halt',L), L \== [] -> nb_setval('$at_halt',[]), '$run_all'(L) ; true ), '$halt'(C).
'$run_all'([]).
'$run_all'([G|T]) :- ( catch(G,_,true) -> true ; true ), '$run_all'(T).
set_random(X) :- ( X = seed(S) -> ( integer(S) -> '$seed'(S) ; '$seed'(random) ) ; '$dom_error'(set_random_option,X) ).
shell(C) :- shell(C,0).
version.
style_check(_).
encoding(_).
set_module(_).
license(_).
license(_,_).
noprofile(_).
'$hide'(_).
redefine_system_predicate(_).
set_prolog_gc_thread(_).
expand_goal(G,G1) :- '$curmod'(M), '$gx_mods'(M,Ms), '$gx'(G,Ms,G1).
garbage_collect_atoms.
garbage_collect_clauses.
trim_stacks.
set_prolog_stack(_,_).
prolog_load_context(K,V) :- ( K = source ; K = file ; K = directory ; K = module ; K = dialect ), '$plc'(K,V).
'$plc'(source,P) :- nb_getval('$path',P), P \== [].
'$plc'(file,P) :- nb_getval('$path',P), P \== [].
'$plc'(directory,D) :- nb_getval('$path',P), P \== [], file_directory_name(P,D).
'$plc'(module,M) :- '$curmod'(M).
'$plc'(dialect,swi).
public(_).
volatile(_).
thread_local(L) :- dynamic(L).
dynamic(L,_) :- dynamic(L).
with_mutex(_,G) :- once(G).
thread_self(main).
call_residue_vars(G,Vs) :- call(G), term_attvars(G,Vs).
print_message(K,T) :- ( '$pred'(message_hook(_,_,_),X,_), X \== undefined, catch(user:message_hook(T,K,[]),_,fail) -> true ; '$pmsg'(K,T) ), !.
'$pmsg'(error,T) :- !, ( T = format(F,A) -> write(user_error,'Error: '), format(user_error,F,A), nl(user_error) ; '$print_error'(T) ).
'$pmsg'(warning,T) :- !, write(user_error,'Warning: '), ( T = format(F,A) -> format(user_error,F,A) ; T = error(E,_) -> '$msgf'(E) ; writeq(user_error,T) ), nl(user_error).
'$pmsg'(_,_).
message_to_codes(T,_,C) :- format(codes(C),'~q',[T]).

% ---- tabling. path(X,Y) :- '$tabled'(M,path(X,Y),'path tabled'(X,Y),Modes). see table.c
:- '$dynamic'('$tabled_pred'/4).
table(L) :- '$strip_module'(L,user,M,S), '$table'(S,M).
'$table'(V,_) :- var(V), !, '$inst_error'.
'$table'([],_) :- !.
'$table'([A|B],M) :- !, '$table'(A,M), '$table'(B,M).
'$table'((A,B),M) :- !, '$table'(A,M), '$table'(B,M).
'$table'(M:S,_) :- !, '$table'(S,M).
'$table'((S as O),M) :- !, '$tbl_opts'(O), '$table'(S,M).
'$table'(N//A0,M) :- !, '$must'(integer,A0), A is A0+2, '$table'(N/A,M).
'$table'(N/A,M) :- !, '$must'(atom,N), '$must'(integer,A), functor(H,N,A), '$table1'(M,H,[]).
'$table'(H0,M) :- '$must'(callable,H0), functor(H0,N,A), functor(H,N,A), H0 =.. [_|Ms], ( '$modes'(Ms,Ms1), \+ '$all_index'(Ms1) -> '$table1'(M,H,Ms1) ; '$table1'(M,H,[]) ).
'$tbl_opts'((A,B)) :- !, '$tbl_opts'(A), '$tbl_opts'(B).
'$tbl_opts'(O) :- ( memberchk(O,[subsumptive,variant]) -> true ; '$dom_error'(table_option,O) ).
'$modes'([],[]).
'$modes'([A|T],[B|R]) :- ( var(A) -> B = index ; A == index -> B = index ; A == (-) -> B = first ; A = lattice(P) -> '$mode_pi'(P,3,G), B = lattice(G) ; A = po(P) -> '$mode_pi'(P,2,G), B = po(G) ; memberchk(A,[first,last,min,max,sum]) -> B = A ; '$dom_error'(tabled_mode,A) ), '$modes'(T,R).
'$mode_pi'(P,A,N) :- ( P = N0/A0 -> A0 == A, N = N0 ; atom(P) -> N = P ; compound(P), functor(P,N,A) ).
'$all_index'([]).
'$all_index'([index|T]) :- '$all_index'(T).
'$table1'(M,H,Ms) :- functor(H,N,A), retractall('$tabled_pred'(N,A,M,_)), atom_concat(N,' tabled',N1), assertz('$tabled_pred'(N,A,M,N1)), H =.. [_|As], I =.. [N1|As],
    '$dynamic'(M:N1/A), ( M == user -> '$add'((H:-'$tabled'(M,H,I,Ms))) ; '$add'((M:H:-'$tabled'(M,H,I,Ms))) ).
'$tbl_rename'(C,M,C1) :- ( C = (H:-B) -> true ; H = C, B = true ), ( nonvar(H), H = M1:H1 -> true ; M1 = M, H1 = H ), callable(H1), functor(H1,N,A), '$tabled_pred'(N,A,M1,N1), !, H1 =.. [_|As], H2 =.. [N1|As], C1 = M:(M1:H2:-B).
'$tabled'(M,H,I,[]) :- !, term_variables(H,Vs), V =.. [v|Vs], '$tbl_call'(M-H,K,E), ( E =:= 1 -> '$tbl_eval'(K,M:I,'$tbl_add'(K,V)) ; true ), '$tbl_ans'(K,T), '$vt_term'(T,_,V).
'$tabled'(M,H,I,Ms) :- H =.. [F|As], '$split_modes'(As,Ms,Ix,Vals,Mo), G =.. [F|Ix], length(Vals,N), length(Fresh,N), '$put_modes'(As,Ms,Fresh,Bs), I =.. [IF|_], I1 =.. [IF|Bs],
    term_variables(Ix,Vs), V =.. [v|Vs], '$tbl_call'(M-G,K,E), ( E =:= 1 -> '$tbl_eval'(K,M:I1,'$tbl_mode'(K,V,Fresh,Mo,M)) ; true ), '$tbl_ans'(K,T), '$vt_term'(T,J,V), '$vt_get'(T,J,Vals).
'$split_modes'([],[],[],[],[]).
'$split_modes'([A|As],[M|Ms],I,V,O) :- ( M == index -> I = [A|I1], V = V1, O = O1 ; I = I1, V = [A|V1], O = [M|O1] ), '$split_modes'(As,Ms,I1,V1,O1).
'$put_modes'([],[],[],[]).
'$put_modes'([A|As],[M|Ms],F,[B|Bs]) :- ( M == index -> B = A, F1 = F ; F = [B|F1] ), '$put_modes'(As,Ms,F1,Bs).
'$tbl_eval'(K,G,Add) :- '$tbl_start'(K,P), catch('$tbl_loop'(K,P,G,Add),E,('$tbl_abort'(K,P),throw(E))).
'$tbl_loop'(K,P,G,Add) :- '$tbl_changed'(C), '$tbl_pass'(G,Add), '$tbl_end'(K,P,C,Again), ( Again =:= 1 -> '$tbl_loop'(K,P,G,Add) ; true ).
'$tbl_pass'(G,Add) :- call(G), call(Add), fail.
'$tbl_pass'(_,_).
'$tbl_mode'(K,V,New,Mo,M) :- '$tbl_ans'(K,T), '$vt_add'(T,V,J,N), ( N =:= 1 -> '$vt_set'(T,J,New), '$tbl_changed'(x) ; '$vt_get'(T,J,Old), '$tbl_join'(Mo,Old,New,M,Upd), ( Upd =@= Old -> true ; '$vt_set'(T,J,Upd), '$tbl_changed'(x) ) ).
'$tbl_join'([],[],[],_,[]).
'$tbl_join'([O|Os],[A|As],[B|Bs],M,[C|Cs]) :- '$tbl_join1'(O,A,B,M,C), '$tbl_join'(Os,As,Bs,M,Cs).
'$tbl_join1'(first,A,_,_,A).
'$tbl_join1'(last,_,B,_,B).
'$tbl_join1'(min,A,B,_,C) :- ( '$std_less'(B,A) -> C = B ; C = A ).
'$tbl_join1'(max,A,B,_,C) :- ( '$std_less'(A,B) -> C = B ; C = A ).
'$tbl_join1'(sum,A,B,_,C) :- C is A+B.
'$tbl_join1'(lattice(P),A,B,M,C) :- G =.. [P,A,B,C0], ( call(M:G) -> C = C0 ; C = A ).
'$tbl_join1'(po(P),A,B,M,C) :- G =.. [P,A,B], ( call(M:G) -> C = B ; C = A ).
'$std_less'(A,B) :- ( number(A), number(B) -> A < B ; A @< B ).
abolish_all_tables :- '$tbl_reset'.
tnot(G0) :- '$strip_module'(G0,user,M,G), functor(G,N,A), ( '$tabled_pred'(N,A,M,_) -> true ; throw(error(permission_error(tnot,non_tabled_procedure,N/A),_)) ), \+ \+ ( call(M:G) -> true ; true ),
    '$tbl_calls'(T), '$vt_find'(T,M-G,K), ( '$tbl_done'(K) -> \+ call(M:G) ; throw(error(representation_error(non_stratified_negation),_)) ).
untable(L) :- '$strip_module'(L,user,M,N/A), retractall('$tabled_pred'(N,A,M,_)).
current_table(G0,T) :- '$strip_module'(G0,user,M,G), '$tbl_calls'(C), '$vt_term'(C,T,M-G).

% ---- atoms
atom_concat(A,B,C) :- ( var(A) ; var(B) ), !, ( var(C) -> '$inst_error' ; true ), '$split'(C,A,B).
atom_concat(A,B,C) :- '$concat'(A,B,C).
atomic_list_concat(L,R) :- '$cat'(L,'',R).
'$cat'([],A,A).
'$cat'([X|T],A,R) :- ( var(X) -> '$inst_error' ; '$concat'(A,X,A1) ), '$cat'(T,A1,R).
atomic_list_concat(L,S,R) :- is_list(L), ground(L), !, '$cat_sep'(L,S,L1), '$cat'(L1,'',R).
atomic_list_concat(L,S,R) :- S \== '', '$split_sep'(R,S,L0), L = L0.
'$cat_sep'([],_,[]).
'$cat_sep'([X],_,[X]) :- !.
'$cat_sep'([X|T],S,[X,S|R]) :- '$cat_sep'(T,S,R).
term_variables(T,V,E) :- term_variables(T,V0), append(V0,E,V).
subsumes_term(G,S) :- \+ \+ ( term_variables(S,V1), unify_with_occurs_check(G,S), term_variables(V1,V2), V1 == V2 ).
numbervars(T,S,E) :- term_variables(T,V), '$nv'(V,S,E).
'$nv'([],E,E).
'$nv'(['$VAR'(N)|T],N,E) :- N1 is N+1, '$nv'(T,N1,E).

% ---- strings
string_concat(A,B,C) :- ( var(A) ; var(B) ), !, ( var(C) -> '$inst_error' ; true ), '$ssplit'(C,A,B).
string_concat(A,B,C) :- '$sconcat'(A,B,C).
string_length(S,N) :- atom_length(S,N).
string_chars(S,L) :- ( nonvar(S) -> '$text'(S,T), atom_chars(T,L) ; '$text'(L,S) ).
string_codes(S,L) :- ( nonvar(S) -> '$text'(S,T), atom_codes(T,L) ; '$text'(L,S) ).
string_to_atom(S,A) :- ( nonvar(S) -> '$text_atom'(S,A) ; '$text'(A,S) ).
atom_string(A,S) :- ( nonvar(A) -> '$text'(A,T), ( var(S) -> S = T ; '$text'(S,T) ) ; '$text_atom'(S,A) ).
text_to_string(T,S) :- '$text'(T,S).
string_code(I,S,C) :- ( var(I) -> string_length(S,N), between(1,N,I), '$string_code'(I,S,C) ; '$string_code'(I,S,C) ).
get_string_code(I,S,C) :- string_length(S,N), ( I >= 1, I =< N -> '$string_code'(I,S,C) ; '$dom_error'(string_index,I) ).
term_string(T,S) :- ( nonvar(S) -> '$strparse'(S,T0,_), T = T0 ; format(string(S),'~q',[T]) ).
term_string(T,S,O) :- ( nonvar(S) -> '$strparse'(S,T0,N), T = T0, ( memberchk(variable_names(N0),O) -> N0 = N ; true ) ; with_output_to(string(S),write_term(T,[quoted(true)|O])) ).
atom_to_term(A,T,B) :- ( var(A) -> '$inst_error' ; '$strparse'(A,T0,N), T = T0, B = N ).
sformat(S,F) :- sformat(S,F,[]).
sformat(S,F,A) :- format(string(S),F,A).
atomics_to_string(L,S) :- atomic_list_concat(L,A), '$text'(A,S).
atomics_to_string(L,Sep,S) :- atomic_list_concat(L,Sep,A), '$text'(A,S).
char_type(C,T) :- ( nonvar(C) -> '$must_char'(C), char_code(C,X), '$ctype1'(T,X,char) ; '$ctype_all'(T,X), '$ctype1'(T,X,char), char_code(C,X) ).
code_type(C,T) :- ( var(C) -> '$ctype_all'(T,C), '$ctype1'(T,C,code) ; integer(C) -> '$ctype1'(T,C,code) ; '$must_char'(C), char_code(C,X), '$ctype1'(T,X,code) ).
'$ctype_all'(T,X) :- ( nonvar(T), ( T = digit(W) ; T = xdigit(W) ) -> between(0,127,X) ; between(0,1114111,X) ).
'$ctype1'(T,X,K) :- var(T), !, member(T,[alnum,alpha,csym,csymf,ascii,white,cntrl,space,end_of_line,lower,upper,punct,graph,print,period,quote,newline,digit(_),xdigit(_),lower(_),upper(_),to_lower(_),to_upper(_)]), '$ctype1'(T,X,K).
'$ctype1'(digit,X,_) :- !, X >= 0'0, X =< 0'9.
'$ctype1'(digit(W),X,_) :- !, X >= 0'0, X =< 0'9, W is X-0'0.
'$ctype1'(xdigit(W),X,_) :- !, ( X >= 0'0, X =< 0'9 -> W is X-0'0 ; X >= 0'a, X =< 0'f -> W is X-87 ; X >= 0'A, X =< 0'F, W is X-55 ).
'$ctype1'(lower(U),X,K) :- !, '$ctype'(X,lower), '$toupper'(X,Y), '$ctype_ch'(K,Y,U).
'$ctype1'(upper(L),X,K) :- !, '$ctype'(X,upper), '$tolower'(X,Y), '$ctype_ch'(K,Y,L).
'$ctype1'(to_lower(L),X,K) :- !, '$tolower'(X,Y), '$ctype_ch'(K,Y,L).
'$ctype1'(to_upper(U),X,K) :- !, '$toupper'(X,Y), '$ctype_ch'(K,Y,U).
'$ctype1'(T,X,_) :- ( atom(T) -> true ; '$dom_error'(char_type,T) ), '$ctype'(X,T).
'$ctype_ch'(code,Y,Y).
'$ctype_ch'(char,Y,C) :- char_code(C,Y).

% ---- numbers
between(L,H,X) :- '$must'(integer,L), ( H == inf -> true ; H == infinite -> true ; '$must'(integer,H) ),
    ( integer(X) -> X >= L, ( integer(H) -> X =< H ; true ) ; var(X) -> ( integer(H) -> L =< H, '$between'(L,H,X) ; '$from'(L,X) ) ; '$type_error'(integer,X) ).
'$between'(L,H,X) :- L == H, !, X = L.
'$between'(L,_,L).
'$between'(L,H,X) :- L1 is L+1, '$between'(L1,H,X).
'$from'(L,L).
'$from'(L,X) :- L1 is L+1, '$from'(L1,X).
succ(X,Y) :- var(X), !, '$must'(integer,Y), ( Y < 0 -> '$type_error'(not_less_than_zero,Y) ; Y > 0, X is Y-1 ).
succ(X,Y) :- '$must'(integer,X), ( X < 0 -> '$type_error'(not_less_than_zero,X) ; true ), ( var(Y) -> true ; '$must'(integer,Y) ), Y is X+1.
divmod(X,Y,Q,R) :- Q is X div Y, R is X mod Y.
plus(X,Y,Z) :- var(Z), !, Z is X+Y.
plus(X,Y,Z) :- var(Y), !, Y is Z-X.
plus(X,Y,Z) :- X is Z-Y.

% ---- attributed variables
'$wake'(L,G) :- '$wakeup'(L), '$goal'(G).
'$wakeup'([]).
'$wakeup'([wakeup(A,V)|T]) :- '$wake_att'(A,V), '$wakeup'(T).
'$wake_att'([],_).
'$wake_att'('$cl'(X,W,C),V) :- ( V = exception(_) -> X = V ; var(X) -> X = ! ; true ), ( W = X, call(C) -> true ; true ).
'$wake_att'(att(M,A,R),V) :- '$uhook'(M,A,V), '$wake_att'(R,V).
'$uhook'(freeze,G,V) :- !, ( attvar(V) -> ( get_attr(V,freeze,G2) -> put_attr(V,freeze,'$and'(G,G2)) ; put_attr(V,freeze,G) ) ; '$run_frozen'(G) ).
'$uhook'('$susp',L,_) :- !, '$run_susp'(L).
'$uhook'(M,A,V) :- M:attr_unify_hook(A,V).
'$run_frozen'('$and'(A,B)) :- !, '$run_frozen'(A), '$run_frozen'(B).
'$run_frozen'(G) :- call(G).
'$run_susp'([]).
'$run_susp'([s(D,G)|T]) :- ( var(D) -> D = done, call(G) ; true ), '$run_susp'(T).
'$suspend'([],_,_).
'$suspend'([V|T],D,G) :- ( nonvar(V) -> true ; get_attr(V,'$susp',L) -> append(L,[s(D,G)],L1), put_attr(V,'$susp',L1) ; put_attr(V,'$susp',[s(D,G)]) ), '$suspend'(T,D,G).
put_attr(V,M,A) :- '$must'(atom,M), ( attvar(V) -> get_attrs(V,L0), '$put_att'(L0,M,A,L), '$put_attrs'(V,L) ; '$put_attrs'(V,att(M,A,[])) ).
'$put_att'([],M,A,att(M,A,[])).
'$put_att'(att(N,B,R),M,A,L) :- ( N == M -> L = att(M,A,R) ; L = att(N,B,R1), '$put_att'(R,M,A,R1) ).
get_attr(V,M,A) :- get_attrs(V,L), '$get_att'(L,M,A).
'$get_att'(att(N,B,R),M,A) :- ( N == M -> A = B ; '$get_att'(R,M,A) ).
del_attr(V,M) :- '$must'(atom,M), ( attvar(V) -> get_attrs(V,L0), '$del_att'(L0,M,L), '$put_attrs'(V,L) ; true ).
'$del_att'([],_,[]).
'$del_att'(att(N,B,R),M,L) :- ( N == M -> L = R ; L = att(N,B,R1), '$del_att'(R,M,R1) ).
put_attrs(V,L) :- '$put_attrs'(V,L).
del_attrs(V) :- ( attvar(V) -> '$put_attrs'(V,[]) ; true ).
freeze(V,G) :- '$must'(callable,G), ( nonvar(V) -> call(G) ; get_attr(V,freeze,G0) -> put_attr(V,freeze,'$and'(G0,G)) ; put_attr(V,freeze,G) ).
frozen(T,G) :- term_attvars(T,Vs), copy_term(Vs,Vs1,Gs), Vs = Vs1, '$conj'(Gs,G).
'$conj'([],true).
'$conj'([G|T],C) :- ( T == [] -> C = G ; C = (G,C1), '$conj'(T,C1) ).
dif(X,Y) :- unifiable(X,Y,U), !, ( U = [A=B|_] -> '$suspend'([A,B],_,dif(X,Y)) ; fail ).
dif(_,_).
when(C,G) :- '$must'(callable,G), '$when_ok'(C), '$when'(C,G).
'$when_ok'(C) :- var(C), !, '$inst_error'.
'$when_ok'(nonvar(_)) :- !.
'$when_ok'(ground(_)) :- !.
'$when_ok'(?=(_,_)) :- !.
'$when_ok'((A,B)) :- !, '$when_ok'(A), '$when_ok'(B).
'$when_ok'((A;B)) :- !, '$when_ok'(A), '$when_ok'(B).
'$when_ok'(C) :- '$dom_error'(when_condition,C).
'$when'(nonvar(X),G) :- ( nonvar(X) -> call(G) ; '$suspend'([X],_,'$when'(nonvar(X),G)) ).
'$when'(ground(T),G) :- term_variables(T,L), ( L = [V|_] -> '$suspend'([V],_,'$when'(ground(T),G)) ; call(G) ).
'$when'(?=(X,Y),G) :- ( ?=(X,Y) -> call(G) ; unifiable(X,Y,[A=B|_]), '$suspend'([A,B],_,'$when'(?=(X,Y),G)) ).
'$when'((A,B),G) :- '$when'(A,'$when'(B,G)).
'$when'((A;B),G) :- '$when'(A,'$when_or'(D,(A;B),G)), ( D == done -> true ; '$when'(B,'$when_or'(D,(A;B),G)) ).
'$when_or'(D,_,G) :- ( D == done -> true ; D = done, call(G) ).
copy_term(T,C,Gs) :- term_attvars(T,Vs), ( Vs == [] -> Gs = [], copy_term(T,C) ; findall(T-G,('$att_goals'(Vs,G,[]),'$del_all'(Vs)),[C-Gs]) ).
'$del_all'([]).
'$del_all'([V|T]) :- del_attrs(V), '$del_all'(T).
'$att_goals'([],L,L).
'$att_goals'([V|T],L0,L) :- ( get_attrs(V,A) -> '$att_goals'(A,V,L0,L1) ; L0 = L1 ), '$att_goals'(T,L1,L).
'$att_goals'([],_,L,L).
'$att_goals'(att(M,A,R),V,L0,L) :- '$att_goal'(M,A,V,L0,L1), !, '$att_goals'(R,V,L1,L).
'$att_goal'(freeze,G,V,L0,L) :- !, '$frozen'(G,V,L0,L).
'$att_goal'('$susp',S,_,L0,L) :- !, '$susp_goals'(S,L0,L).
'$att_goal'(M,_,V,L0,L) :- '$pred'(M:attribute_goals(_,_,_),K,_), K \== undefined, M:attribute_goals(V,L0,L), !.
'$att_goal'(M,A,V,[put_attr(V,M,A)|L],L).
'$frozen'('$and'(A,B),V,L0,L) :- !, '$frozen'(A,V,L0,L1), '$frozen'(B,V,L1,L).
'$frozen'(G,V,[freeze(V,G)|L],L).
'$susp_goals'([],L,L).
'$susp_goals'([s(D,G)|T],L0,L) :- ( D == done -> L0 = L1 ; D = done, '$susp_goal'(G,L0,L1) ), '$susp_goals'(T,L1,L).
'$susp_goal'(dif(X,Y),L0,L) :- !, unifiable(X,Y,U), ( U = [A=B] -> ( ( var(X) ; var(Y) ) -> L0 = [dif(X,Y)|L] ; L0 = [dif(A,B)|L] ) ; '$pairs_eq'(U,As,Bs), A =.. [f|As], B =.. [f|Bs], L0 = [dif(A,B)|L] ).
'$susp_goal'('$when'(_,G),L,L) :- '$when_done'(G), !.
'$susp_goal'('$when'(C,G),[when(C1,G1)|L],L) :- !, '$when_goal'(G,C,C1,G1).
'$susp_goal'(G,[G|L],L).
'$when_done'(G) :- ( G = '$when'(_,G1) -> '$when_done'(G1) ; G = '$when_or'(D,_,_), D == done ).
'$when_goal'('$when'(B,G),A,(A,C),G1) :- !, '$when_goal'(G,B,C,G1).
'$when_goal'('$when_or'(done,C,G),_,C,G1) :- !, G1 = G.
'$when_goal'(G,C,C,G).
'$pairs_eq'([],[],[]).
'$pairs_eq'([A=B|T],[A|As],[B|Bs]) :- '$pairs_eq'(T,As,Bs).
b_setval(K,V) :- '$must'(atom,K), '$gvar'(G), put_attr(G,K,V).
b_getval(K,V) :- nb_getval(K,V).
nb_setval(K,V) :- '$nb_set'(K,V), '$gvar'(G), ( attvar(G) -> del_attr(G,K) ; true ).
nb_setarg(I,T,V) :- '$nb_setarg'(I,T,V), '$gvar'(G), ( attvar(G) -> get_attrs(G,As), '$nb_sync'(As,T) ; true ).
'$nb_sync'(att(K,V,R),T) :- !, ( nonvar(V), V = '$nbc'(N,T1), same_term(T1,T), '$nb_ver'(K,N) -> '$nb_upd'(K,T) ; '$nb_sync'(R,T) ).
'$nb_sync'(_,_).
% compound value is copied once and kept with '$nbc'(Version,Term), so that setarg/3 on it is seen by next nb_getval/2
nb_getval(K,V) :- '$must'(atom,K), '$gvar'(G), ( attvar(G), get_attr(G,K,V0), ( nonvar(V0), V0 = '$nbc'(N,T) -> '$nb_ver'(K,N), V1 = T ; V1 = V0 ) -> V = V1 ; '$nb_get1'(K,V0), ( compound(V0) -> '$nb_ver'(K,N), put_attr(G,K,'$nbc'(N,V0)) ; true ), V = V0 ).
'$nb_get1'(K,V) :- catch('$nb_get'(K,V0),E,true), ( var(E) -> V = V0 ; '$pred'(exception(_,_,_),D,_), D \== undefined, user:exception(undefined_global_variable,K,A), A == retry -> '$nb_get'(K,V) ; throw(E) ).

% ---- lists
append([],L,L).
append([H|T],L,[H|R]) :- append(T,L,R).
append(Ls,L) :- '$appendl'(Ls,L).
'$appendl'([],[]).
'$appendl'([L|Ls],R) :- append(L,R1,R), '$appendl'(Ls,R1).
member(X,[Y|T]) :- '$member'(T,X,Y).
'$member'(_,X,X).
'$member'([Y|T],X,_) :- '$member'(T,X,Y).
memberchk(X,L) :- member(X,L), !.
length(L,N) :- ( var(N) -> true ; integer(N) -> ( N < 0 -> '$dom_error'(not_less_than_zero,N) ; true ) ; '$type_error'(integer,N) ),
    '$len'(L,K,T), ( T == [] -> N = K ; integer(N) -> M is N-K, '$mklist'(M,T) ; T == N -> throw(error(resource_error(infinite_list),_)) ; '$length'(T,K,N) ).
'$length'([],N,N).
'$length'([_|T],K,N) :- K1 is K+1, '$length'(T,K1,N).
reverse(L,R) :- '$rev'(L,[],R).
'$rev'([],R,R).
'$rev'([H|T],A,R) :- '$rev'(T,[H|A],R).
nth0(I,L,E) :- integer(I), !, I >= 0, '$nth'(I,L,E).
nth0(I,L,E) :- '$idx'(I), '$nthv'(L,E,0,I).
'$idx'(I) :- ( var(I) -> true ; '$type_error'(integer,I) ).
nth1(I,L,E) :- integer(I), !, I >= 1, I0 is I-1, '$nth'(I0,L,E).
nth1(I,L,E) :- '$idx'(I), '$nthv'(L,E,1,I).
'$nth'(0,[E|_],E) :- !.
'$nth'(I,[_|T],E) :- I1 is I-1, '$nth'(I1,T,E).
'$nthv'([H|T],E,B,I) :- '$nthv'(T,H,E,B,I).
'$nthv'(_,H,H,B,B).
'$nthv'([H|T],_,E,B,I) :- B1 is B+1, '$nthv'(T,H,E,B1,I).
nth0(I,L,E,R) :- integer(I), !, must_be(nonneg,I), '$nthr'(I,L,E,R).
nth0(I,L,E,R) :- '$idx'(I), '$nthrv'(L,E,R,0,I).
nth1(I,L,E,R) :- integer(I), !, must_be(positive_integer,I), I0 is I-1, nth0(I0,L,E,R).
nth1(I,L,E,R) :- nth0(I0,L,E,R), I is I0+1.
'$nthr'(0,[E|T],E,T) :- !.
'$nthr'(I,[H|T],E,[H|R]) :- I1 is I-1, '$nthr'(I1,T,E,R).
'$nthrv'([H|T],H,T,B,B).
'$nthrv'([H|T],E,[H|R],B,I) :- B1 is B+1, '$nthrv'(T,E,R,B1,I).
last([X],Y) :- !, X = Y.
last([_|T],X) :- last(T,X).
sum_list(L,S) :- '$sum'(L,0,S).
sumlist(L,S) :- '$sum'(L,0,S).
'$sum'([],S,S).
'$sum'([X|T],A,S) :- A1 is A+X, '$sum'(T,A1,S).
max_list([H|T],M) :- '$agg_max'(T,H,M).
min_list([H|T],M) :- '$agg_min'(T,H,M).
max_member(M,L) :- '$maxm'(L,M).
'$maxm'([H|T],M) :- '$maxm'(T,H,M).
'$maxm'([],M,M).
'$maxm'([H|T],A,M) :- ( H @> A -> '$maxm'(T,H,M) ; '$maxm'(T,A,M) ).
min_member(M,[H|T]) :- '$minm'(T,H,M).
'$minm'([],M,M).
'$minm'([H|T],A,M) :- ( H @< A -> '$minm'(T,H,M) ; '$minm'(T,A,M) ).
numlist(L,H,R) :- '$must'(integer,L), '$must'(integer,H), ( L > H -> R = [] ; '$numl'(L,H,R) ).
'$numl'(H,H,R) :- !, R = [H].
'$numl'(L,H,[L|T]) :- L1 is L+1, '$numl'(L1,H,T).
select(X,[X|T],T).
select(X,[H|T],[H|R]) :- select(X,T,R).
selectchk(X,L,R) :- select(X,L,R), !.
select(X,Xs,Y,Ys) :- '$select4'(Xs,X,Y,Ys).
'$select4'([X|T],X,Y,[Y|T]).
'$select4'([H|T],X,Y,[H|T2]) :- '$select4'(T,X,Y,T2).
exclude(_,[],[]).
exclude(P,[X|T],R) :- ( call(P,X) -> R = R1 ; R = [X|R1] ), exclude(P,T,R1).
include(_,[],[]).
include(P,[X|T],R) :- ( call(P,X) -> R = [X|R1] ; R = R1 ), include(P,T,R1).
partition(_,[],[],[]).
partition(P,[X|T],I,E) :- ( call(P,X) -> I = [X|I1], E = E1 ; I = I1, E = [X|E1] ), partition(P,T,I1,E1).
subtract([],_,[]).
subtract([X|T],L,R) :- ( memberchk(X,L) -> R = R1 ; R = [X|R1] ), subtract(T,L,R1).
intersection([],_,[]).
intersection([X|T],L,R) :- ( memberchk(X,L) -> R = [X|R1] ; R = R1 ), intersection(T,L,R1).
union([],L,L).
union([X|T],L,R) :- ( memberchk(X,L) -> R = R1 ; R = [X|R1] ), union(T,L,R1).
delete([],_,[]).
delete([X|T],E,R) :- ( X \= E -> R = [X|R1] ; R = R1 ), delete(T,E,R1).
permutation(L,P) :- ( is_list(L) -> true ; is_list(P) -> length(P,N), length(L,N) ; true ), '$perm'(L,P).
'$perm'([],[]).
'$perm'(L,[H|T]) :- select(H,L,R), '$perm'(R,T).
list_to_set(L,S) :- '$lts'(L,[],S).
'$lts'([],_,[]).
'$lts'([X|T],Seen,S) :- ( '$memq'(X,Seen) -> S = S1 ; S = [X|S1] ), '$lts'(T,[X|Seen],S1).
sumlist(L,A,S) :- '$sum'(L,A,S).
flatten(L,F) :- '$flat'(L,[],F0), !, F = F0.
'$flat'(V,T,[V|T]) :- var(V), !.
'$flat'([],T,T) :- !.
'$flat'([H|R],T,F) :- !, '$flat'(H,F1,F), '$flat'(R,T,F1).
'$flat'(A,T,[A|T]).
pairs_keys_values([],[],[]).
pairs_keys_values([K-V|T],[K|Ks],[V|Vs]) :- pairs_keys_values(T,Ks,Vs).
pairs_keys([],[]).
pairs_keys([K-_|T],[K|Ks]) :- pairs_keys(T,Ks).
pairs_values([],[]).
pairs_values([_-V|T],[V|Vs]) :- pairs_values(T,Vs).
maplist(G,L) :- '$ml'(L,G).
'$ml'([],_).
'$ml'([A|As],G) :- call(G,A), '$ml'(As,G).
maplist(G,L,M) :- '$ml'(L,M,G).
'$ml'([],[],_).
'$ml'([A|As],[B|Bs],G) :- call(G,A,B), '$ml'(As,Bs,G).
maplist(G,L,M,N) :- '$ml'(L,M,N,G).
'$ml'([],[],[],_).
'$ml'([A|As],[B|Bs],[C|Cs],G) :- call(G,A,B,C), '$ml'(As,Bs,Cs,G).
maplist(G,L,M,N,O) :- '$ml'(L,M,N,O,G).
'$ml'([],[],[],[],_).
'$ml'([A|As],[B|Bs],[C|Cs],[D|Ds],G) :- call(G,A,B,C,D), '$ml'(As,Bs,Cs,Ds,G).
foldl(G,L,A,B) :- '$fl'(L,G,A,B).
'$fl'([],_,A,A).
'$fl'([X|T],G,A,B) :- call(G,X,A,A1), '$fl'(T,G,A1,B).
foldl(G,L,M,A,B) :- '$fl'(L,M,G,A,B).
'$fl'([],[],_,A,A).
'$fl'([X|T],[Y|U],G,A,B) :- call(G,X,Y,A,A1), '$fl'(T,U,G,A1,B).
predsort(P,L,S) :- length(L,N), ( N == 0 -> S = [] ; '$psort'(P,N,L,_,S) ).
'$psort'(P,2,[A,B|L],L,R) :- !, call(P,D,A,B), '$psort2'(D,A,B,R).
'$psort'(_,1,[A|L],L,[A]) :- !.
'$psort'(P,N,L,E,R) :- N1 is N//2, N2 is N-N1, '$psort'(P,N1,L,L1,R1), '$psort'(P,N2,L1,E,R2), '$pmerge'(P,R1,R2,R).
'$psort2'(<,A,B,[A,B]).
'$psort2'(=,A,_,[A]).
'$psort2'(>,A,B,[B,A]).
'$pmerge'(_,[],R,R) :- !.
'$pmerge'(_,R,[],R) :- !.
'$pmerge'(P,[A|As],[B|Bs],R) :- call(P,D,A,B), '$pmerge'(D,P,A,B,As,Bs,R).
'$pmerge'(<,P,A,B,As,Bs,[A|R]) :- '$pmerge'(P,As,[B|Bs],R).
'$pmerge'(=,P,A,_,As,Bs,R) :- '$pmerge'(P,[A|As],Bs,R).
'$pmerge'(>,P,A,B,As,Bs,[B|R]) :- '$pmerge'(P,[A|As],Bs,R).

% ---- operators, flags
op(P,T,N) :- '$must'(integer,P), '$must'(atom,T), ( P >= 0, P =< 1200 -> true ; '$dom_error'(operator_priority,P) ),
    ( memberchk(T,[xfx,xfy,yfx,fy,fx,xf,yf]) -> true ; '$dom_error'(operator_specifier,T) ), '$op_list'(N,P,T).
'$op_list'(N,_,_) :- var(N), !, '$inst_error'.
'$op_list'([],P,T) :- !, '$op1'([],P,T).
'$op_list'([H|R],P,T) :- !, '$op_all'([H|R],P,T).
'$op_list'(N,P,T) :- '$op1'(N,P,T).
'$op_all'(L,_,_) :- var(L), !, '$inst_error'.
'$op_all'([],_,_) :- !.
'$op_all'([H|R],P,T) :- !, '$op1'(H,P,T), '$op_all'(R,P,T).
'$op_all'(L,_,_) :- '$type_error'(list,L).
'$op1'(N,P,T) :- '$must'(atom,N),
    ( N == (',') -> throw(error(permission_error(modify,operator,N),_)) ; true ),
    ( N == '|', ( \+ memberchk(T,[xfx,xfy,yfx]) ; P > 0, P < 1001 ) -> throw(error(permission_error(create,operator,N),_)) ; true ),
    ( ( N == [] ; N == {} ) -> throw(error(permission_error(create,operator,N),_)) ; true ),
    '$optype'(N,_,I,Po),
    ( ( T == xf ; T == yf ), I > 0, P > 0 -> throw(error(permission_error(create,operator,N),_)) ; true ),
    ( memberchk(T,[xfx,xfy,yfx]), Po > 0, P > 0 -> throw(error(permission_error(create,operator,N),_)) ; true ), '$op'(P,T,N).
current_op(P,T,N) :- ( var(P) -> true ; integer(P), P >= 0, P =< 1200 -> true ; '$dom_error'(operator_priority,P) ),
    ( var(T) -> true ; memberchk(T,[xfx,xfy,yfx,fy,fx,xf,yf]) -> true ; '$dom_error'(operator_specifier,T) ),
    ( var(N) -> true ; atom(N) -> true ; '$type_error'(atom,N) ), '$ops'(L), member(op(P,T,N),L).
current_prolog_flag(F,V) :- ( var(F) -> true ; atom(F) -> true ; '$type_error'(atom,F) ), '$flagv'(F,V).
'$flagv'(bounded,false).
'$flagv'(prefer_rationals,false).
'$flagv'(rational_syntax,compatibility).
'$flagv'(max_arity,65535).
'$flagv'(integer_rounding_function,toward_zero).
'$flagv'(max_tagged_integer,V) :- V is max_tagged_integer.
'$flagv'(min_tagged_integer,V) :- V is min_tagged_integer.
'$flagv'(char_conversion,V) :- '$flag'(4,N), '$nth'(N,[off,on],V).
'$flagv'(debug,off).
'$flagv'(F,V) :- '$uflag'(F,V).
'$flagv'(argv,V) :- nb_getval('$argv',V).
'$flagv'(version,90209).
'$flagv'(occurs_check,V) :- '$flag'(2,N), '$nth'(N,[false,true,error],V).
'$flagv'(iso,V) :- '$flag'(3,N), '$nth'(N,[false,true],V).
'$flagv'(double_quotes,V) :- '$flag'(0,N), '$nth'(N,[codes,chars,atom,string],V).
'$flagv'(unknown,V) :- '$flag'(1,N), '$nth'(N,[error,fail],V).
set_prolog_flag(F,V) :- ( ( var(F) ; var(V) ) -> '$inst_error' ; atom(F) -> true ; '$type_error'(atom,F) ), '$setflag'(F,V).
:- '$dynamic'('$uflag'/2).
:- assertz('$uflag'(generate_debug_info,true)), assertz('$uflag'(optimise,false)), assertz('$uflag'(verbose_load,silent)), assertz('$uflag'(verbose,silent)), assertz('$uflag'(verbose_autoload,false)), assertz('$uflag'(autoload,true)), assertz('$uflag'(last_call_optimisation,true)), assertz('$uflag'(toplevel_var_size,1000)), assertz('$uflag'(answer_write_options,[quoted(true),portray(true),max_depth(10),spacing(next_argument)])), assertz('$uflag'(print_write_options,[portray(true),numbervars(true)])), assertz('$uflag'(character_escapes,true)), assertz('$uflag'(gc,true)), assertz('$uflag'(warn_override_implicit_import,true)), assertz('$uflag'(xref,false)), assertz('$uflag'(encoding,utf8)), assertz('$uflag'(optimise_unify,true)).
create_prolog_flag(F,V,O) :- '$must'(atom,F), ( '$uflag'(F,_), is_list(O), memberchk(keep(true),O) -> true ; retractall('$uflag'(F,_)), assertz('$uflag'(F,V)) ).
'$setflag'(F,V) :- '$uflag'(F,_), !, retractall('$uflag'(F,_)), assertz('$uflag'(F,V)).
'$setflag'(double_quotes,V) :- !, ( nth0(N,[codes,chars,atom,string],V) -> '$flag'(0,N) ; '$dom_error'(flag_value,double_quotes+V) ).
'$setflag'(unknown,V) :- !, ( nth0(N,[error,fail],V) -> '$flag'(1,N) ; '$dom_error'(flag_value,unknown+V) ).
'$setflag'(occurs_check,V) :- !, ( nth0(N,[false,true,error],V) -> '$flag'(2,N) ; '$dom_error'(flag_value,occurs_check+V) ).
'$setflag'(char_conversion,V) :- !, ( nth0(N,[off,on],V) -> '$flag'(4,N) ; '$dom_error'(flag_value,char_conversion+V) ).
'$setflag'(iso,V) :- !, ( nth0(N,[false,true],V) -> '$flag'(3,N) ; '$dom_error'(flag_value,iso+V) ).
'$setflag'(F,V) :- ( '$flagv'(F,_) -> ( F == debug -> ( memberchk(V,[on,off]) -> true ; '$dom_error'(flag_value,F+V) ) ; throw(error(permission_error(modify,flag,F),_)) ) ; V = V, '$dom_error'(prolog_flag,F) ).

% ---- input output
open(F,M,S) :- open(F,M,S,[]).
open(F,M,S,O) :- ( ( var(F) ; var(M) ) -> '$inst_error' ; true ), '$opt_list'(O),
    ( atom(M) -> true ; '$type_error'(atom,M) ), ( var(S) -> true ; throw(error(uninstantiation_error(S),_)) ),
    ( atom(F) -> true ; '$dom_error'(source_sink,F) ), ( memberchk(M,[read,write,append]) -> true ; '$dom_error'(io_mode,M) ),
    '$oopts'(O,[],A,0,B), '$open'(F,M,S,A,B).
'$opt_list'(O) :- ( '$partial'(O) -> ( is_list(O) -> true ; '$inst_error' ) ; '$type_error'(list,O) ).
'$oopts'([],A,A,B,B).
'$oopts'([H|T],A0,A,B0,B) :- ( var(H) -> '$inst_error' ; '$oopt'(H,A0,A1,B0,B1) -> true ; '$dom_error'(stream_option,H) ), '$oopts'(T,A1,A,B1,B).
'$oopt'(alias(X),_,X,B,B) :- '$must'(atom,X).
'$oopt'(type(X),A,A,B0,B) :- '$optv'(X,[text,binary],N), B is B0 /\ \ 1 \/ N.
'$oopt'(reposition(X),A,A,B0,B) :- '$optv'(X,[false,true],N), B is B0 /\ \ 2 \/ N*2.
'$oopt'(eof_action(X),A,A,B0,B) :- '$optv'(X,[eof_code,error,reset],N), B is B0 /\ 3 \/ N*4.
'$oopt'(encoding(_),A,A,B,B).
'$oopt'(bom(_),A,A,B,B).
'$oopt'(create(_),A,A,B,B).
'$optv'(X,L,N) :- ( var(X) -> '$inst_error' ; nth0(N,L,X) -> true ).
close(S,O) :- '$opt_list'(O), '$copts'(O), close(S).
'$copts'([]).
'$copts'([H|T]) :- ( var(H) -> '$inst_error' ; H = force(X), ( var(X) -> '$inst_error' ; ( X == true ; X == false ) ) -> true ; '$dom_error'(close_option,H) ), '$copts'(T).
stream_property(S,P) :- ( var(S) -> true ; S = '$stream'(_) -> true ; '$dom_error'(stream,S) ),
    ( var(P) -> true ; atom(P), memberchk(P,[input,output]) -> true ; compound(P), functor(P,N,1), memberchk(N,[mode,alias,file_name,type,reposition,eof_action,end_of_stream,position,tty]) -> true ; '$dom_error'(stream_property,P) ),
    ( var(S) -> '$streams'(L), member(S,L) ; true ), '$sprops'(S,Ps), member(P,Ps).
flush_output :- current_output(S), flush_output(S).
write(S,T) :- '$write'(S,T,4,1200).
writeq(S,T) :- '$write'(S,T,5,1200).
print(S,T) :- '$write'(S,T,5,1200).
writeln(T) :- write(T), nl.
writeln(S,T) :- write(S,T), nl(S).
write_canonical(T) :- write_canonical([],T).
write_canonical(S,T) :- '$write'(S,T,3,1200).
write_term(T,O) :- write_term([],T,O).
write_term(S,T,O) :- '$wopt'(O,0,F,1200,P), ( '$wnames'(O,[],L), L \== [] -> \+ \+ '$write_named'(S,T,F,P,L) ; '$write'(S,T,F,P) ).
'$wnames'([],L,L).
'$wnames'([H|T],L0,L) :- ( H = variable_names(L1) -> true ; L1 = L0 ), '$wnames'(T,L1,L).
'$write_named'(S,T,F,P,L) :- ( term_attvars(T-L,[]) -> C = T-L ; copy_term_nat(T-L,C) ), C = T1-L1, '$name_first'(L1), F1 is F\/16, '$write'(S,T1,F1,P).
'$name_first'([]).
'$name_first'([N=V|T]) :- ( var(V) -> V = '$varname'(N) ; true ), '$name_first'(T).
'$chk_names'(L,_) :- var(L), !, '$inst_error'.
'$chk_names'([],_) :- !.
'$chk_names'([H|T],A) :- ( var(H) ; H = (N=_), var(N) ), !, T = T, A = A, '$inst_error'.
'$chk_names'([N=_|T],A) :- atom(N), '$var_name'(N), !, '$chk_names'(T,A).
'$chk_names'(_,A) :- '$dom_error'(write_option,variable_names(A)).
'$var_name'(N) :- atom_codes(N,[C|T]), ( C == 0'_ -> true ; code_type(C,upper) ), \+ ( member(X,T), \+ code_type(X,csym) ), !.
'$wopt'(L,_,_,_,_) :- var(L), !, '$inst_error'.
'$wopt'([],F,F,P,P) :- !.
'$wopt'([H|T],F0,F,P0,P) :- !, ( var(H) -> '$inst_error' ; '$wopt1'(H,F0,F1,P0,P1) -> true ; '$dom_error'(write_option,H) ), '$wopt'(T,F1,F,P1,P).
'$wopt'(L,_,_,_,_) :- '$type_error'(list,L).
'$wopt1'(quoted(B),F,G,P,P) :- '$bit'(B,1,F,G).
'$wopt1'(ignore_ops(B),F,G,P,P) :- '$bit'(B,2,F,G).
'$wopt1'(numbervars(B),F,G,P,P) :- '$bit'(B,4,F,G).
'$wopt1'(priority(N),F,F,_,N).
'$wopt1'(cycles(_),F,F,P,P).
'$wopt1'(attributes(_),F,F,P,P).
'$wopt1'(fullstop(_),F,F,P,P).
'$wopt1'(nl(_),F,F,P,P).
'$wopt1'(variable_names(L),F,F,P,P) :- '$chk_names'(L,L).
'$wopt1'(partial(_),F,F,P,P).
'$wopt1'(quote_non_ascii(_),F,F,P,P).
'$wopt1'(brace_terms(_),F,F,P,P).
'$wopt1'(dotlists(_),F,F,P,P).
'$wopt1'(character_escapes(_),F,F,P,P).
'$wopt1'(module(_),F,F,P,P).
'$wopt1'(blobs(_),F,F,P,P).
'$wopt1'(portrayed(_),F,F,P,P).
'$wopt1'(no_lists(_),F,F,P,P).
'$wopt1'(max_depth(N),F,G,P,P) :- '$must'(integer,N), G is F/\255 \/ min(max(N,0),1000000)<<8.
'$wopt1'(portray(_),F,F,P,P).
'$wopt1'(spacing(_),F,F,P,P).
'$bit'(B,_,_,_) :- var(B), !, '$inst_error'.
'$bit'(true,N,F,G) :- G is F \/ N.
'$bit'(false,N,F,G) :- G is F /\ \ N.
put_char(C) :- ( var(C) -> '$inst_error' ; atom(C) -> '$put'(C) ; '$type_error'(character,C) ).
put_char(S,C) :- ( var(C) -> '$inst_error' ; atom(C) -> '$put'(S,C) ; '$type_error'(character,C) ).
put_code(C) :- '$must'(integer,C), '$put'(C).
put_code(S,C) :- '$must'(integer,C), '$put'(S,C).
put_byte(C) :- put_byte([],C).
put_byte(S,C) :- ( var(S) -> '$inst_error' ; var(C) -> '$inst_error' ; integer(C), C >= 0, C =< 255 -> '$put_byte'(S,C) ; '$type_error'(byte,C) ).
tab(N) :- '$tab'([],N).
tab(S,N) :- '$tab'(S,N).
get_code(C) :- '$in_code'(C), '$getc'([],C,0,0).
get_code(S,C) :- '$in_s'(S), '$in_code'(C), '$getc'(S,C,0,0).
peek_code(C) :- '$in_code'(C), '$getc'([],C,1,0).
peek_code(S,C) :- '$in_s'(S), '$in_code'(C), '$getc'(S,C,1,0).
get_char(C) :- '$in_char'(C), '$getc'([],X,0,0), '$c2c'(X,C).
get_char(S,C) :- '$in_s'(S), '$in_char'(C), '$getc'(S,X,0,0), '$c2c'(X,C).
peek_char(C) :- '$in_char'(C), '$getc'([],X,1,0), '$c2c'(X,C).
peek_char(S,C) :- '$in_s'(S), '$in_char'(C), '$getc'(S,X,1,0), '$c2c'(X,C).
get_byte(C) :- '$in_byte'(C), '$getc'([],C,0,1).
get_byte(S,C) :- '$in_s'(S), '$in_byte'(C), '$getc'(S,C,0,1).
peek_byte(C) :- '$in_byte'(C), '$getc'([],C,1,1).
peek_byte(S,C) :- '$in_s'(S), '$in_byte'(C), '$getc'(S,C,1,1).
'$in_s'(S) :- ( var(S) -> '$inst_error' ; true ).
'$in_code'(C) :- ( var(C) -> true ; integer(C) -> ( C >= -1, C =< 0x10ffff -> true ; throw(error(representation_error(in_character_code),_)) ) ; '$type_error'(integer,C) ).
'$in_char'(C) :- ( var(C) -> true ; C == end_of_file -> true ; atom(C), atom_length(C,1) -> true ; '$type_error'(in_character,C) ).
'$in_byte'(C) :- ( var(C) -> true ; integer(C), C >= -1, C =< 255 -> true ; '$type_error'(in_byte,C) ).
'$c2c'(-1,C) :- !, C = end_of_file.
'$c2c'(X,C) :- char_code(C,X).
is_stream(S) :- nonvar(S), S = '$stream'(_), catch('$sprops'(S,_),_,fail).
at_end_of_stream :- current_input(S), at_end_of_stream(S).
at_end_of_stream(S) :- '$in_s'(S), ( atom(S) -> stream_property(S1,alias(S)) ; S1 = S ), stream_property(S1,end_of_stream(E)), !, ( E == at ; E == past ), !.
at_end_of_stream(S) :- set_input(S), fail.
char_conversion(A,B) :- '$must_char'(A), '$must_char'(B), '$char_conv'(A,B).
'$must_char'(A) :- ( var(A) -> '$inst_error' ; atom(A), atom_length(A,1) -> true ; throw(error(representation_error(character),_)) ).
current_char_conversion(A,B) :- ( nonvar(A) -> '$must_char'(A), '$get_conv'(A,B) ; between(0,255,X), char_code(A,X), '$get_conv'(A,B0), B = B0 ).
read(T) :- '$read'([],T0,_,_,_,_), T = T0.
read(S,T) :- '$read'(S,T0,_,_,_,_), T = T0.
read_term(T,O) :- read_term([],T,O).
read_term(S,T,O) :- ( '$partial'(O) -> ( is_list(O) -> true ; '$inst_error' ) ; '$type_error'(list,O) ), '$read'(S,T0,N,_,Si,_), T = T0, term_variables(T0,V), '$ropt'(O,N,V,Si).
'$ropt'(L,_,_,_) :- var(L), !, '$inst_error'.
'$ropt'([],_,_,_) :- !.
'$ropt'(L,_,_,_) :- L \= [_|_], !, '$type_error'(list,L).
'$ropt'([H|T],N,V,S) :- ( var(H) -> '$inst_error' ; H = variable_names(X) -> X = N ; H = variables(X) -> X = V ; H = singletons(X) -> X = S ; true ), '$ropt'(T,N,V,S).
with_output_to(Spec,G) :- '$cap_on'(0), ( catch(G,E,true) -> true ; E = '$fail' ), '$cap_off'(A), ( nonvar(E) -> ( E == '$fail' -> fail ; throw(E) ) ; true ),
    ( Spec = atom(X) -> '$text_atom'(A,X) ; Spec = codes(X) -> atom_codes(A,X) ; Spec = codes(X,T) -> atom_codes(A,X0), append(X0,T,X) ; Spec = chars(X) -> atom_chars(A,X) ; Spec = string(X) -> X = A ; '$dom_error'(output_sink,Spec) ).
read_term_from_atom(A,T,_) :- '$parse'(A,T,_).

% ---- format
format(F) :- format(F,[]).
format(S,F,A) :- nonvar(S), ( S = atom(_) ; S = codes(_) ; S = codes(_,_) ; S = chars(_) ; S = string(_) ), !, with_output_to(S,format(F,A)).
format(S,F,A) :- current_output(O), set_output(S), ( catch(format(F,A),E,true) -> set_output(O), ( nonvar(E) -> throw(E) ; true ) ; set_output(O), fail ).
format(F,A) :- ( is_list(A) -> L = A ; L = [A] ), '$codes'(F,C), '$cap_on'(1), ( catch('$fmt'(C,L,[],0),E,true) -> true ; E = error(format(failed),_) ), '$cap_off'(T), ( nonvar(E) -> throw(E) ; write(T) ).
'$codes'(F,C) :- ( F == [] -> C = [] ; atomic(F) -> atom_codes(F,C) ; atom_codes(X,F), atom_codes(X,C) ).
'$fmt'([],A,_,_) :- !, ( A == [] -> true ; throw(error(format('too many arguments'),_)) ).
'$fmt'([0'~|T],A,P,L) :- !, '$fnum'(T,A,N,T1,A1), ( T1 = [C|T2] -> true ; throw(error(format('no directive'),_)) ), '$dir'(C,N,A1,A2,T2,P,P1,L,L1), '$fmt'(T2,A2,P1,L1).
'$fmt'([C|T],A,P,L) :- '$put'(C), '$fmt'(T,A,P,L).
'$fnum'([0'*|T],[N|A],N,T,A) :- !.
'$fnum'([0'`,C|T],A,C,T,A) :- !.
'$fnum'(T,A,N,T1,A) :- '$digs'(T,0,M,T1), ( T == T1 -> N = none ; N = M ).
'$digs'([C|T],A,N,R) :- C >= 0'0, C =< 0'9, !, B is A*10+C-0'0, '$digs'(T,B,N,R).
'$digs'(T,N,N,T).
'$def'(none,D,D) :- !.
'$def'(N,_,N).
'$dir'(0'w,_,[X|A],A,_,P,P,L,L) :- !, write(X).
'$dir'(0'p,_,[X|A],A,_,P,P,L,L) :- !, print(X).
'$dir'(0'q,_,[X|A],A,_,P,P,L,L) :- !, writeq(X).
'$dir'(0'a,_,[X|A],A,_,P,P,L,L) :- !, ( var(X) -> '$inst_error' ; write(X) ).
'$dir'(0'd,N,[X0|A],A,_,P,P,L,L) :- !, ( integer(X0) -> X = X0 ; var(X0) -> '$inst_error' ; X is X0, integer(X) -> true ; '$type_error'(integer,X0) ), '$def'(N,0,D), '$fmtd'(X,D,'').
'$dir'(0'D,N,[X|A],A,_,P,P,L,L) :- !, '$must'(integer,X), '$def'(N,0,D), '$fmtd'(X,D,',').
'$dir'(0'n,N,A,A,_,P,P,L,L) :- !, '$def'(N,1,K), '$times'(K,10).
'$dir'(0'c,N,[X|A],A,_,P,P,L,L) :- !, '$def'(N,1,K), '$times'(K,X).
'$dir'(0'r,N,[X|A],A,_,P,P,L,L) :- !, '$must'(integer,X), '$radix'(X,N,87).
'$dir'(0'R,N,[X|A],A,_,P,P,L,L) :- !, '$must'(integer,X), '$radix'(X,N,55).
'$dir'(0's,_,[X|A],A,_,P,P,L,L) :- !, '$codes'(X,C), '$puts'(C).
'$dir'(0'~,_,A,A,_,P,P,L,L) :- !, '$put'(0'~).
'$dir'(0'i,_,[_|A],A,_,P,P,L,L) :- !.
'$dir'(0'e,N,[X|A],A,_,P,P,L,L) :- !, '$def'(N,6,D), Y is float(X), '$ffloat'(Y,D,e,T), write(T).
'$dir'(0'f,N,[X|A],A,_,P,P,L,L) :- !, '$def'(N,6,D), Y is X, '$ffloat'(Y,D,f,T), write(T).
'$dir'(0'g,N,[X|A],A,_,P,P,L,L) :- !, '$def'(N,6,D), Y is float(X), '$ffloat'(Y,D,g,T), write(T).
'$dir'(0't,N,A,A,_,P,[C-Pos|P],L,L) :- !, '$def'(N,32,C), '$pos'(Pos).
'$dir'(0'|,N,A,A,_,P,[],_,L1) :- !, '$pos'(Pos), '$def'(N,Pos,To), '$column'(P,To,L1).
'$dir'(0'+,N,A,A,_,P,[],L,L1) :- !, '$def'(N,8,K), To is L+K, '$column'(P,To,L1).
'$dir'(C,_,A,_,_,_,_,_,_) :- memberchk(C,"wpqadDcrRsiefg"), A == [], !, throw(error(format('not enough arguments'),_)).
'$dir'(C,_,_,_,_,_,_,_,_) :- char_code(X,C), throw(error(existence_error(format_directive,X),_)).
'$times'(N,_) :- N =< 0, !.
'$times'(N,C) :- '$put'(C), M is N-1, '$times'(M,C).
'$puts'([]).
'$puts'([C|T]) :- '$put'(C), '$puts'(T).
'$pos'(P) :- current_output(S), '$stream_info'(S,_,P,_,_,_).
'$column'(P,To,To1) :- '$pos'(Pos), Pad is To-Pos, ( Pad =< 0 -> To1 = Pos ; To1 = To, '$fill'(P,Pad) ).
'$fill'([],Pad) :- !, '$times'(Pad,32).
'$fill'(P,Pad) :- '$fillpad'(P,Pad).
'$radix'(X,N,_) :- N == none, !, X = X, throw(error(format('no radix'),_)).
'$radix'(X,N,B) :- ( X < 0 -> '$put'(0'-), Y is -X ; Y = X ), '$rad'(Y,N,B,[],L), '$puts'(L).
'$rad'(X,N,B,A,L) :- D is X mod N, ( D < 10 -> C is D+48 ; C is D+B ), Y is X//N, ( Y =:= 0 -> L = [C|A] ; '$rad'(Y,N,B,[C|A],L) ).
'$fmtd'(X,D,Sep) :- ( X < 0 -> '$put'(0'-), Y is -X ; Y = X ), number_codes(Y,C), length(C,N),
    ( D =:= 0 -> '$group'(C,N,Sep) ; N > D -> K is N-D, '$cut'(K,C,A,B), '$group'(A,K,Sep), '$put'(0'.), '$puts'(B) ; Z is D-N, '$puts'("0."), '$times'(Z,0'0), '$puts'(C) ).
'$group'(C,_,'') :- !, '$puts'(C).
'$group'([],_,_).
'$group'([C|T],N,S) :- '$put'(C), M is N-1, ( M > 0, M mod 3 =:= 0 -> write(S) ; true ), '$group'(T,M,S).
'$cut'(0,L,[],L) :- !.
'$cut'(N,[H|T],[H|A],B) :- M is N-1, '$cut'(M,T,A,B).

% ---- DCG
dcg_translate_rule((H,PB-->B),(H1:-Bd)) :- !, '$dcg_nt'(H,S0,S,H1), '$dcg_body'(B,S0,S1,B1), '$dcg_term'(PB,S,S1,B2), Bd = (B1,B2).
dcg_translate_rule((H-->B),(H1:-B1)) :- ( var(H) -> '$inst_error' ; true ), '$dcg_nt'(H,S0,S,H1), '$dcg_body'(B,S0,S,B1).
'$dcg_nt'(H,S0,S,H1) :- ( callable(H) -> true ; '$type_error'(callable,H) ), H =.. L, append(L,[S0,S],L1), H1 =.. L1.
'$dcg_body'(V,S0,S,phrase(V,S0,S)) :- var(V), !.
'$dcg_body'(M:G,S0,S,M:G1) :- !, '$dcg_body'(G,S0,S,G1).
'$dcg_body'((A,B),S0,S,(A1,B1)) :- !, '$dcg_body'(A,S0,S1,A1), '$dcg_body'(B,S1,S,B1).
'$dcg_body'((A;B),S0,S,(A1;B1)) :- !, '$dcg_body'(A,S0,S,A1), '$dcg_body'(B,S0,S,B1).
'$dcg_body'((A|B),S0,S,(A1;B1)) :- !, '$dcg_body'(A,S0,S,A1), '$dcg_body'(B,S0,S,B1).
'$dcg_body'((A->B),S0,S,(A1->B1)) :- !, '$dcg_body'(A,S0,S1,A1), '$dcg_body'(B,S1,S,B1).
'$dcg_body'(\+A,S0,S,(\+A1,S0=S)) :- !, '$dcg_body'(A,S0,_,A1).
'$dcg_body'(!,S0,S,(!,S0=S)) :- !.
'$dcg_body'([],S0,S,S0=S) :- !.
'$dcg_body'({G},S0,S,(G,S0=S)) :- !.
'$dcg_body'(call(G),S0,S,call(G,S0,S)) :- !.
'$dcg_body'(G,S0,S,G1) :- G =.. [call|A], !, append(A,[S0,S],A1), G1 =.. [call|A1].
'$dcg_body'(L,S0,S,G) :- is_list(L), !, '$dcg_term'(L,S0,S,G).
'$dcg_body'(L,_,_,_) :- L = [_|_], !, '$type_error'(list,L).
'$dcg_body'(N,S0,S,G) :- '$dcg_nt'(N,S0,S,G).
'$dcg_term'(L,S0,S,S0=L1) :- append(L,S,L1).
phrase(G,L) :- phrase(G,L,[]).
phrase(G,L,R) :- ( var(G) -> '$inst_error' ; callable(G) -> true ; '$type_error'(callable,G) ), '$chk_list'(L), '$chk_list'(R), '$dcg_body'(G,S0,S,B), S0 = L, S = R, call(B).

% ---- autoload. the engine calls '$undef' for an unknown procedure
:- '$dynamic'('$auto'/3).
'$autolib'(N,A,L) :- ( '$auto'('$read',0,_) -> true ; '$read_index' ), '$auto'(N,A,L), !.
'$read_index' :- assertz('$auto'('$read',0,x)), '$libdir'(D), atom_concat(D,'/INDEX.pl',P), ( exists_file(P) -> open(P,read,S), '$flag'(3,I), '$flag'(3,0), '$ri'(S), '$flag'(3,I), close(S) ; true ).
'$ri'(S) :- read(S,T), ( T = auto(L,Ps) -> '$ri1'(Ps,L), '$ri'(S) ; true ).
'$ri1'([],_).
'$ri1'([N/A|T],L) :- assertz('$auto'(N,A,L)), '$ri1'(T,L).
'$undef'(M,G) :- functor(G,N,A), ( '$autolib'(N,A,L), '$use_file'(library(L),M,[N/A]), '$pred'(M:G,K,_), K \== undefined -> '$goal'(M:G) ; '$unknown'(M,G) ).
exists_source(F) :- catch('$file'(F,_),_,fail).
exists_source(F,P) :- catch('$file'(F,P),_,fail).
autoload(F) :- ( '$strip_module'(F,user,_,F1), catch('$file'(F1,_),_,fail) -> use_module(F) ; true ).
autoload(F,L) :- ( '$strip_module'(F,user,_,F1), catch('$file'(F1,_),_,fail) -> use_module(F,L) ; true ).
% ---- consult
:- '$dynamic'('$mod_file'/3).
:- '$dynamic'('$loaded'/2).
consult(L) :- '$strip_module'(L,user,M,L1), '$consult'(L1,M).
'$consult'(L,_) :- var(L), !, '$inst_error'.
'$consult'([],_) :- !.
'$consult'([H|T],M) :- !, '$consult'(H,M), '$consult'(T,M).
'$consult'(L,M) :- '$known_lib'(L), !, M = M.
'$consult'(F,M) :- '$file'(F,P), '$load_file'(P,M,Mod), ( Mod == M -> true ; '$mod_file'(Mod,_,Ex), '$import_all'(Ex,Mod,M) ).
'$load_file'(P,M,Mod) :- '$flag'(3,Iso), '$flag'(5,Src), ( '$libdir'(LD), sub_atom(P,0,_,_,LD) -> '$flag'(3,0), '$flag'(5,0), Dq1 = 0 ; Dq1 = keep ), ( catch('$load_file1'(P,M,Mod,Dq1),E,true) -> true ; true ), '$flag'(3,Iso), '$flag'(5,Src), ( nonvar(E) -> throw(E) ; true ).
'$load_file1'(P,M,Mod,Dq1) :- ( P == user -> S = user_input ; open(P,read,S), ( '$shebang'(S) -> true ; true ) ), '$cur_load'(Old), '$curmod'(OldM), '$flag'(0,Dq), ( Dq1 == 0 -> '$flag'(0,0) ; true ), nb_getval('$init',I0), nb_getval('$path',P0),
    '$load_id'(_), '$curmod'(M), nb_setval('$init',[]), nb_setval('$path',P), retractall('$loaded'(P,_)), assertz('$loaded'(P,M)),
    ( catch('$load'(S,P),E,true) -> true ; true ), ( P == user -> ( '$tty', line_position(user_output,Col), Col > 0 -> nl(user_output) ; true ) ; close(S) ), '$curmod'(Mod),
    '$load_id'(Old), ( nonvar(E) -> '$curmod'(OldM), '$flag'(0,Dq), nb_setval('$init',I0), nb_setval('$path',P0), throw(E) ; true ),
    nb_getval('$init',I), nb_setval('$init',[]), reverse(I,I1), '$inits'(I1),
    '$curmod'(OldM), '$flag'(0,Dq), nb_setval('$init',I0), nb_setval('$path',P0).
'$inits'([]).
'$inits'([G|T]) :- '$directive'(G,0), '$inits'(T).
[H|T] :- consult([H|T]).
ensure_loaded(F0) :- '$strip_module'(F0,user,M,F), ( '$known_lib'(F) -> true ; '$file'(F,P), '$loaded'(P,_) -> '$use'(P,M,all) ; '$consult'(F,M) ).
use_module(F0) :- '$strip_module'(F0,user,M,F), '$use_file'(F,M,all).
use_module(F0,I) :- '$strip_module'(F0,user,M,F), '$use_file'(F,M,I).
reexport(F0) :- reexport(F0,all).
reexport(F0,I) :- '$strip_module'(F0,user,M,F), '$use_file'(F,M,I), '$file'(F,P), '$loaded'(P,Mod), '$mod_file'(Mod,_,Ex0), '$exported'(I,Ex0,Ex1), '$mod_file'(M,Q,Ex), !, retractall('$mod_file'(M,_,_)), append(Ex,Ex1,Ex2), assertz('$mod_file'(M,Q,Ex2)).
'$exported'(all,L,L).
'$exported'(except(X),L,R) :- subtract(L,X,R).
'$exported'([],_,[]).
'$exported'([H|T],L,[H1|R]) :- ( H = (_/A as N) -> H1 = N/A ; H1 = H ), '$exported'(T,L,R).
'$use_file'(F,_,_) :- var(F), !, '$inst_error'.
'$use_file'([],_,_) :- !.
'$use_file'([H|T],M,I) :- !, '$use_file'(H,M,I), '$use_file'(T,M,I).
'$use_file'(F,_,_) :- '$known_lib'(F), !.
'$use_file'(F,M,I) :- '$mod_file'(F,_,Ex), atom(F), \+ catch('$file'(F,_),_,fail), !, '$import_list'(I,Ex,F,M).
'$use_file'(F,M,I) :- '$file'(F,P), ( '$loaded'(P,_) -> true ; '$load_file'(P,M,_) ), '$use'(P,M,I).
'$use'(P,M,I) :- '$loaded'(P,Mod), ( '$mod_file'(Mod,P,Ex) -> '$import_list'(I,Ex,Mod,M) ; true ).
'$import_list'(all,Ex,F,M) :- !, '$import_all'(Ex,F,M).
'$import_list'(except(X),Ex,F,M) :- !, subtract(Ex,X,Ex1), '$import_all'(Ex1,F,M).
'$import_list'([],_,_,_) :- !.
'$import_list'([H|T],Ex,F,M) :- !, '$import1'(H,F,M), '$import_list'(T,Ex,F,M).
'$import_list'(X,_,_,_) :- '$type_error'(list,X).
'$import_all'([],_,_).
'$import_all'([H|T],F,M) :- '$import1'(H,F,M), '$import_all'(T,F,M).
'$import1'(op(_,_,_),_,_) :- !.
'$import1'((N/A as N1),F,M) :- !, '$import'(M,F,N,N1,A).
'$import1'(N//A0,F,M) :- !, A is A0+2, '$import'(M,F,N,N,A).
'$import1'(N/A,F,M) :- '$import'(M,F,N,N,A).
import_module(M,user) :- '$mod_file'(M,_,_).
import(P0) :- '$strip_module'(P0,user,F,N/A), '$curmod'(M), '$import'(M,F,N,N,A).
current_module(M) :- ( atom(M) -> ( memberchk(M,[user,system]) -> true ; '$mod_file'(M,_,_) -> true ; '$preds'(M,L), L \== [] ) ; member(M,[user,system]) ; '$mod_file'(M,_,_) ).
module(M) :- '$must'(atom,M), '$curmod'(M).
module_property(M,P) :- '$mod_file'(M,F,Ex), ( P = file(F) ; P = exports(Ex) ).
context_module(M) :- '$curmod'(M).
strip_module(T,M,P) :- '$strip_module'(T,user,M,P).
% libraries whose predicates are all in the system
'$known_lib'(L) :- nonvar(L), L = library(X), atom(X), memberchk(X,[between,system,format,when,dif,tabling,arithmetic,statistics,freeze,attvar,apply_macros,iso_ext,listing,prolog_stack,quintus,dialect,shell,filesex,sort,portray_text,make,check,edit,prolog_source]).
'$lib_file'(X,P) :- '$libdir'(D), '$text_atom'(X,X1), atomic_list_concat([D,/,X1,'.pl'],P0), exists_file(P0), '$realpath'(P0,P).
include(F) :- '$file'(F,P), open(P,read,S), ( '$shebang'(S) -> true ; true ), ( catch('$load'(S,P),E,true) -> true ; true ), close(S), ( nonvar(E) -> throw(E) ; true ).
'$file'(user,user) :- !.
'$file'(F,_) :- var(F), !, '$inst_error'.
'$file'(library(X),P) :- '$path_name'(X,X1), '$lib_file'(X1,P), !.
'$file'(F,P) :- F \= library(_), ( atom(F) -> F1 = F ; string(F) -> '$text_atom'(F,F1) ; F = (_/_) -> '$path_name'(F,F1) ; '$type_error'(atom,F) ),
    ( nb_getval('$path',P0), P0 \== [], \+ sub_atom(F1,0,1,_,/), file_directory_name(P0,D), atomic_list_concat([D,/,F1],F2) ; F2 = F1 ),
    member(E,['','.pl','.pro','.prolog']), atom_concat(F2,E,P1), '$isfile'(P1), !, ( '$realpath'(P1,P) -> true ; P = P1 ).
'$file'(F,_) :- throw(error(existence_error(source_sink,F),_)).
'$path_name'(A/B,P) :- !, '$path_name'(A,A1), '$path_name'(B,B1), atomic_list_concat([A1,/,B1],P).
'$path_name'(A,A).
file_directory_name(F,D) :- atom_codes(F,C), ( append(X,[0'/|Y],C), \+ memberchk(0'/,Y) -> ( X == [] -> D = (/) ; atom_codes(D,X) ) ; D = '.' ).
file_base_name(F,B) :- atom_codes(F,C), ( append(_,[0'/|Y],C), \+ memberchk(0'/,Y) -> atom_codes(B,Y) ; atom_codes(B,C) ).
'$isfile'(P) :- exists_file(P), \+ catch(( open(P,read,S), peek_code(S,_), close(S), fail ),_,true).
'$load'(S,P) :- nb_getval('$if',I0), nb_setval('$if',[]), '$load0'(S,P), nb_getval('$if',I1), nb_setval('$if',I0), ( I1 == [] -> true ; '$print_error'(error(existence_error(directive,(:-endif)),_)) ).
% conditional compilation. '$if': list of on, off (no branch was taken yet), done
'$cond'((:-D),I) :- nonvar(D), '$cond1'(D,I).
'$cond1'(if(G),I) :- ( I = [X|_], X \== on -> Y = done ; '$cond_test'(G,Y) ), nb_setval('$if',[Y|I]).
'$cond1'(elif(G),[X|I]) :- ( X == off -> '$cond_test'(G,Y) ; Y = done ), nb_setval('$if',[Y|I]).
'$cond1'(else,[X|I]) :- ( X == off -> Y = on ; Y = done ), nb_setval('$if',[Y|I]).
'$cond1'(endif,[_|I]) :- nb_setval('$if',I).
'$cond_test'(G,Y) :- '$curmod'(M), ( catch(M:G,E,('$print_error'(E),fail)) -> Y = on ; Y = off ).
'$load0'(S,P) :- repeat, catch('$load1'(S,P,T),E,('$print_error'(E),T=x)), T == end_of_file, !.
'$load1'(S,P,T) :- ( P == user, '$tty' -> write(user_output,'|: '), flush_output(user_output) ; true ), '$read'(S,T,_,_,Si,L), ( T == end_of_file -> true ; nb_getval('$if',I), '$cond'(T,I) -> true ; nb_getval('$if',[X|_]), X \== on -> true ; '$singles'(Si,T,P,L), '$handle'(T,L) ).
'$begin_module'(M,Ex) :- '$must'(atom,M), '$must'(list,Ex), nb_getval('$path',P), retractall('$mod_file'(M,_,_)), assertz('$mod_file'(M,P,Ex)), retractall('$loaded'(P,_)), assertz('$loaded'(P,M)),
    '$curmod'(M), ( '$libdir'(D), sub_atom(P,0,_,_,D) -> '$sysmod'(M) ; true ), '$exp_ops'(Ex).
'$exp_ops'([]).
'$exp_ops'([H|T]) :- ( H = op(P,Y,N) -> op(P,Y,N) ; true ), '$exp_ops'(T).
'$singles'([],_,_,_) :- !.
'$singles'(_,(:-_),_,_) :- !.
'$singles'(Si,_,P,L) :- '$names'(Si,N), format(user_error,'Warning: ~w:~w: Singleton variables: ~w~n',[P,L,N]).
'$names'([],[]).
'$names'([N=_|T],[N|R]) :- '$names'(T,R).
'$handle'(T,L) :- '$curmod'(M), ( '$pred'(M:term_expansion(_,_),K,_), K \== undefined, catch(M:term_expansion(T,T1),_,fail) -> true ; '$pred'(term_expansion(_,_),K2,_), K2 \== undefined, catch(term_expansion(T,T1),_,fail) -> true ; T1 = T ), '$handle1'(T1,L).
'$handle1'(T,_) :- var(T), !, '$inst_error'.
'$handle1'([],_) :- !.
'$handle1'([A|B],L) :- !, '$handle1'(A,L), '$handle1'(B,L).
'$handle1'((:-module(M,Ex)),_) :- !, '$begin_module'(M,Ex).
'$handle1'((:-G0),L) :- !, '$curmod'(M), ( '$gx_mods'(M,Gx), Gx \== [] -> '$gx'(G0,Gx,G) ; G = G0 ), ( M == user -> '$directive'(G,L) ; '$directive'(M:G,L) ).
'$handle1'((?-G),L) :- !, '$directive'(G,L).
'$handle1'((H=>B),_) :- !, '$ssu'(H,B).
'$handle1'((H-->B),_) :- !, dcg_translate_rule((H-->B),C), '$handle1'(C,0).
'$handle1'(C0,_) :- '$curmod'(M), ( '$gx_mods'(M,Gx), Gx \== [] -> '$gx_clause'(C0,Gx,C) ; C = C0 ), ( '$tbl_rename'(C,M,C1) -> assertz(C1) ; '$add'(C) ).
% goal_expansion/2 of the module, user and system
'$gx_mods'(M,L) :- ( M \== user, '$has_gx'(M:goal_expansion(_,_)) -> L = [M|L1] ; L = L1 ), ( '$has_gx'(goal_expansion(_,_)) -> L1 = [user|L2] ; L1 = L2 ), ( '$has_gx'(system:goal_expansion(_,_)) -> L2 = [system] ; L2 = [] ).
'$has_gx'(G) :- '$pred'(G,K,_), K \== undefined.
'$gx_clause'(C,Ms,C1) :- ( nonvar(C), C = (H:-B) -> C1 = (H:-B1), '$gx'(B,Ms,B1) ; C1 = C ).
'$gx'(G,_,G) :- \+ callable(G), !.
'$gx'(G,Ms,G2) :- member(M,Ms), catch(M:goal_expansion(G,G1),_,fail), G1 \== G, !, '$gx'(G1,Ms,G2).
'$gx'(G,Ms,G1) :- '$gx_spec'(G,S), !, G =.. [F|As], S =.. [_|Ss], '$gx_args'(As,Ss,Ms,Bs), G1 =.. [F|Bs].
'$gx'(M:G,Ms,M:G1) :- atom(M), !, '$gx'(G,Ms,G1).
'$gx'(G,_,G).
'$gx_args'([],[],_,[]).
'$gx_args'([A|As],[S|Ss],Ms,[B|Bs]) :- ( S == 0 -> '$gx'(A,Ms,B) ; B = A ), '$gx_args'(As,Ss,Ms,Bs).
'$gx_spec'((_,_),x(0,0)). '$gx_spec'((_;_),x(0,0)). '$gx_spec'((_->_),x(0,0)). '$gx_spec'((_*->_),x(0,0)). '$gx_spec'(\+_,x(0)).
'$gx_spec'(once(_),x(0)). '$gx_spec'(ignore(_),x(0)). '$gx_spec'(call(_),x(0)). '$gx_spec'(findall(_,_,_),x(?,0,?)). '$gx_spec'(findall(_,_,_,_),x(?,0,?,?)). '$gx_spec'(forall(_,_),x(0,0)). '$gx_spec'(catch(_,_,_),x(0,?,0)). '$gx_spec'(aggregate_all(_,_,_),x(?,0,?)).
'$gx_spec'(setup_call_cleanup(_,_,_),x(0,0,0)). '$gx_spec'(call_cleanup(_,_),x(0,0)).
% Head, Guard => Body. single sided unification: head arguments are tested, not bound
:- '$dynamic'('$ssu_end'/4).
'$ssu'(H0,B) :- ( nonvar(H0), H0 = (H1,G) -> true ; H1 = H0, G = true ), '$curmod'(M0), ( nonvar(H1), H1 = M:H -> true ; M = M0, H = H1 ), '$must'(callable,H), functor(H,N,A), functor(H2,N,A), H =.. [_|As], H2 =.. [_|Vs],
    '$ssu_args'(As,Vs,[],true,T), '$ssu_and'(T,G,T1), '$ssu_and'(T1,!,T2), '$ssu_and'(T2,B,B2),
    ( '$ssu_end'(N,A,M,R) -> catch(erase(R),_,true), retractall('$ssu_end'(N,A,M,_)) ; true ), '$ssu_add'(M,(H2:-B2)), functor(H3,N,A), '$ssu_add'(M,(H3:-'$no_rule'(H3))), '$last_ref'(R1), assertz('$ssu_end'(N,A,M,R1)).
'$ssu_add'(M,C) :- '$curmod'(M0), ( M == M0 -> '$add'(C) ; C = (H:-B), '$add'((M:H:-B)) ).
'$ssu_and'(A,B,C) :- ( A == true -> C = B ; B == true -> C = A ; C = (A,B) ).
'$ssu_args'([],[],_,T,T).
'$ssu_args'([P|Ps],[V|Vs],Seen,T0,T) :- term_variables(P,Pv),
    ( var(P) -> ( '$memq'(P,Seen) -> '$ssu_and'(T0,V==P,T1) ; V = P, T1 = T0 )
    ; atomic(P) -> '$ssu_and'(T0,V==P,T1)
    ; P =.. [_|As], length(As,N), length(Pv,N), '$all_type'(As,var), \+ ( member(X,Pv), '$memq'(X,Seen) ) -> '$ssu_and'(T0,(nonvar(V),V=P),T1)
    ; '$ssu_and'(T0,'$ssu_match'(P,V,Seen),T1) ),
    append(Pv,Seen,S1), '$ssu_args'(Ps,Vs,S1,T1,T).
'$ssu_match'(P,V,Seen) :- subsumes_term(P-Seen,V-Seen), P = V.
'$no_rule'(H) :- throw(error(existence_error(matching_rule,H),_)).
'$directive'(G,L) :- ( catch(G,E,('$trap'(0),'$print_error'(E),E=E)) -> '$trap'(0) ; '$trap'(0), format(user_error,'Warning: line ~w: Goal (directive) failed: ~q~n',[L,G]) ), !.
initialization(G) :- nb_getval('$init',L), nb_setval('$init',[G|L]).
initialization(G,W) :- ( W == main -> nb_setval('$main_goal',[G]) ; W == now -> call(G) ; initialization(G) ).
load_files(F,_) :- consult(F).
expand_term(T,T2) :- ( '$pred'(term_expansion(_,_),K,_), K \== undefined, term_expansion(T,T1) -> true ; T1 = T ), ( nonvar(T1), T1 = (_-->_) -> dcg_translate_rule(T1,T2) ; T2 = T1 ).

% ---- listing
'$srcs'(P,R0,H,B) :- '$next_ref'(P,R0,R), ( '$ref_src'(R,H,B) ; '$srcs'(P,R,H,B) ).
listing(S) :- '$strip_module'(S,user,M,P), '$listing'(P,M).
'$listing'(N//A0,M) :- integer(A0), !, A is A0+2, '$listing'(N/A,M).
'$listing'(N/A,M) :- '$tabled_pred'(N,A,M,N1), !, format(':- table ~q.~n~n',[N/A]), functor(H1,N1,A), ( clause(M:H1,B), H1 =.. [_|As], H =.. [N|As], portray_clause((H:-B)), fail ; nl ).
'$listing'(N/A,M) :- functor(H,N,A), '$pred'(M:H,static,_), !, ( '$srcs'(M:H,0,H1,B), \+ B = '$no_rule'(_), ( H1 = _:H2 -> true ; H2 = H1 ), portray_clause((H2:-B)), fail ; nl ).
'$listing'(N/A,M) :- !, functor(H,N,A), ( '$pred'(M:H,dynamic,_) -> format(':- dynamic ~q.~n~n',[N/A]), ( clause(M:H,B), portray_clause((H:-B)), fail ; nl ) ; true ).
'$listing'(N,M) :- '$preds'(M,L), ( member(N/A,L), '$listing'(N/A,M), fail ; true ).
portray_clause(C) :- \+ \+ ( numbervars(C,0,_), '$pc'(C) ).
'$pc'((H:-true)) :- !, writeq(H), write('.'), nl.
'$pc'((H:-B)) :- !, writeq(H), write(' :-'), '$pb'(B,1,999), write('.'), nl.
'$pc'(H) :- writeq(H), write('.'), nl.
'$ind'(N) :- nl, K is N*4, tab(K).
'$pb'((A,B),N,_) :- !, '$pb'(A,N,999), write(','), '$pb'(B,N,1000).
'$pb'(G,N,_) :- ( G = (_;_) ; G = (_->_) ; G = (_*->_) ), !, '$ind'(N), write('(   '), '$pd'(G,N), '$ind'(N), write(')').
'$pb'(G,N,P) :- '$ind'(N), '$write'([],G,13,P).
'$pd'((A;B),N) :- !, '$pd'(A,N), '$ind'(N), write(';   '), '$pd'(B,N).
'$pd'((A->B),N) :- !, '$pi'(A,N), '$ind'(N), write('->  '), '$pi'(B,N).
'$pd'((A*->B),N) :- !, '$pi'(A,N), '$ind'(N), write('*-> '), '$pi'(B,N).
'$pd'(A,N) :- '$pi'(A,N).
'$pi'((A,B),N) :- !, '$pi'(A,N), write(','), N1 is N+1, '$pb'(B,N1,999).
'$pi'(G,N) :- ( G = (_;_) ; G = (_->_) ), !, N1 is N+1, write('(   '), '$pd'(G,N1), '$ind'(N1), write(')').
'$pi'(G,_) :- '$write'([],G,13,999).

% ---- files, text input, time
working_directory(O,N) :- '$cwd'(O0), O = O0, ( N == O -> true ; chdir(N) ).
access_file(F,M) :- ( M == none -> true ; memberchk(M-K,[read-4,write-2,append-2,execute-1,exist-0]) -> ( '$access'(F,K) -> true ; ( M == write ; M == append ), \+ exists_file(F), \+ exists_directory(F), file_directory_name(F,D), '$access'(D,2) ) ; '$dom_error'(io_mode,M) ), !.
is_absolute_file_name(F) :- sub_atom(F,0,1,_,/), !.
absolute_file_name(F,A) :- absolute_file_name(F,A,[]).
absolute_file_name(F0,A,O) :- ( is_list(F0), \+ is_list(O) -> F = A, A1 = F0, O1 = [] ; F = F0, A1 = A, O1 = O ), ( memberchk(extensions(Es),O1) -> true ; memberchk(file_type(prolog),O1) -> Es = ['.pl',''] ; memberchk(file_type(source),O1) -> Es = ['.pl',''] ; Es = [''] ),
    ( F = library(X) -> '$libdir'(D), '$path_name'(X,X1), atomic_list_concat([D,/,X1],P0) ; '$path_name'(F,P1), ( sub_atom(P1,0,1,_,/) -> P0 = P1 ; ( memberchk(relative_to(R),O1) -> atom_concat(R,/,D) ; '$cwd'(D) ), atom_concat(D,P1,P0) ) ),
    ( member(E0,Es), ( E0 == '' -> E = '' ; sub_atom(E0,0,1,_,'.') -> E = E0 ; atom_concat('.',E0,E) ), ( E \== '', sub_atom(P0,_,_,0,E) -> P2 = P0 ; atom_concat(P0,E,P2) ), '$file_ok'(O1,P2) -> '$canon'(P2,A1)
    ; memberchk(file_errors(fail),O1) -> fail ; ( memberchk(access(Ac),O1), Ac \== none ; memberchk(file_type(_),O1) ) -> throw(error(existence_error(source_sink,F),_)) ; '$canon'(P0,A1) ), !.
'$file_ok'(O,P) :- ( memberchk(access(M),O), M \== none -> access_file(P,M) ; true ), ( memberchk(file_type(directory),O) -> exists_directory(P) ; memberchk(file_type(prolog),O) -> '$is_file'(P) ; memberchk(file_type(source),O) -> '$is_file'(P) ; true ).
'$canon'(P,A) :- atomic_list_concat(L,/,P), '$canon1'(L,[],R), reverse(R,R1), atomic_list_concat(R1,/,A0), ( A0 == '' -> A = (/) ; A = A0 ).
'$canon1'([],R,R).
'$canon1'([X|T],R,S) :- ( X == '.' -> '$canon1'(T,R,S) ; X == '', R \== [] -> '$canon1'(T,R,S) ; X == '..', R = [_,Y|R1] -> '$canon1'(T,[Y|R1],S) ; '$canon1'(T,[X|R],S) ).
file_name_extension(B,E,F) :- ( nonvar(F), ( var(B) ; var(E) ) -> ( nonvar(E) -> ( sub_atom(E,0,1,_,'.') -> E1 = E ; atom_concat('.',E,E1) ), atom_concat(B0,E1,F), B = B0 ; '$last_dot'(F,B0,E0) -> B = B0, E = E0 ; B = F, E = '' )
    ; E == '' -> F = B ; ( sub_atom(E,0,1,_,'.') -> E1 = E ; atom_concat('.',E,E1) ), ( sub_atom(B,_,_,0,E1) -> F = B ; atom_concat(B,E1,F) ) ), !.
'$last_dot'(F,B,E) :- atom_codes(F,C), reverse(C,R), append(X,[0'.|Y],R), !, \+ memberchk(0'/,X), Y \== [], reverse(X,X1), reverse(Y,Y1), atom_codes(E,X1), atom_codes(B,Y1).
directory_file_path(D,F,P) :- ( sub_atom(D,_,1,0,/) -> atom_concat(D,F,P) ; atomic_list_concat([D,/,F],P) ).
same_file(A,B) :- ( A == B -> true ; '$realpath'(A,X), '$realpath'(B,X) ).
expand_file_name(P,L) :- ( sub_atom(P,0,1,_,~) -> getenv('HOME',H), sub_atom(P,1,_,0,R), atom_concat(H,R,P1) ; P1 = P ), ( member(C,[*,?,'[','{']), sub_atom(P1,_,_,_,C) -> file_directory_name(P1,D), file_base_name(P1,B), catch(directory_files(D,Fs),_,Fs = []), findall(X,(member(F,Fs),\+ sub_atom(F,0,1,_,'.'),wildcard_match(B,F),( sub_atom(P1,_,_,_,/) -> directory_file_path(D,F,X) ; X = F )),L0), sort(L0,L) ; L = [P1] ).
tmp_file(B,F) :- '$pid'(P), flag('$tmp',N,N+1), atomic_list_concat(['/tmp/swipl_',B,'_',P,'_',N],F).
tmp_file_stream(E,F,S) :- ( atom(E) -> true ; E = E ), tmp_file(tpl,F), open(F,write,S).
wildcard_match(P,S) :- atom_codes(P,Pc), atom_codes(S,Sc), '$wild'(Pc,Sc), !.
wildcard_match(P,S,O) :- ( memberchk(case_sensitive(false),O) -> downcase_atom(P,P1), downcase_atom(S,S1), wildcard_match(P1,S1) ; wildcard_match(P,S) ).
'$wild'([],[]).
'$wild'([0'*|P],S) :- !, ( '$wild'(P,S) ; S = [_|T], '$wild'([0'*|P],T) ).
'$wild'([0'?|P],[_|S]) :- !, '$wild'(P,S).
'$wild'([0'[|P],[C|S]) :- append(L,[0']|R],P), !, '$wset'(L,C), !, '$wild'(R,S).
'$wild'([0'{|P],S) :- append(L,[0'}|R],P), !, atom_codes(A,L), atomic_list_concat(As,',',A), member(X,As), atom_codes(X,Xc), append(Xc,R,P1), '$wild'(P1,S).
'$wild'([0'\\,C|P],[C|S]) :- !, '$wild'(P,S).
'$wild'([C|P],[C|S]) :- '$wild'(P,S).
'$wset'([A,0'-,B|T],C) :- !, ( C >= A, C =< B -> true ; '$wset'(T,C) ).
'$wset'([A|T],C) :- ( A == C -> true ; '$wset'(T,C) ).
line_count(S,N) :- '$stream_info'(S,N,_,_,_,_).
line_position(S,N) :- '$stream_info'(S,_,N,_,_,_).
character_count(S,N) :- ( stream_property(S,position('$position'(_,_,_,N0))) -> N = N0 ; N = 0 ).
set_stream(S,P) :- ( P = alias(A) -> '$set_alias'(S,A) ; true ).
read_string(S,L,X) :- ( integer(L) -> '$read_n'(S,L,X) ; '$read_n'(S,-1,X0), string_length(X0,L), X = X0 ).
read_string(S,Sep,Pad,E,X) :- '$codes'(Sep,Cs), '$rs'(S,Cs,L,E0), E = E0, string_codes(X0,L), ( E0 == -1, L == [] -> X = "" ; split_string(X0,"",Pad,[X]) ).
'$rs'(S,Cs,L,E) :- get_code(S,C), ( ( C == -1 ; memberchk(C,Cs) ) -> L = [], E = C ; L = [C|T], '$rs'(S,Cs,T,E) ).
copy_stream_data(A,B) :- get_code(A,C), ( C == -1 -> true ; put_code(B,C), copy_stream_data(A,B) ).
normalize_space(Out,T) :- '$text'(T,S), split_string(S," \t\n\r"," \t\n\r",L0), '$no_empty'(L0,L), atomic_list_concat(L,' ',A), format(Out,'~w',[A]).
'$no_empty'([],[]).
'$no_empty'([S|T],R) :- ( string_length(S,0) -> R = R1 ; R = [S|R1] ), '$no_empty'(T,R1).
sub_atom_icasechk(H,B,N) :- downcase_atom(H,H1), downcase_atom(N,N1), sub_atom(H1,B,_,_,N1), !.
write_length(T,N,O) :- with_output_to(string(S),write_term(T,O)), string_length(S,N).
prompt(O,O).
prompt1(_).
stamp_date_time(T0,D,Z) :- T is T0, S is floor(T), ( Z == 'UTC' -> K = 0 ; ( var(Z) ; Z == local ) -> K = 1 ; integer(Z) -> K = Z ; '$dom_error'(timezone,Z) ),
    ( integer(Z) -> S1 is S-Z, '$gmtime'(S1,0,Y,Mo,Da,H,Mi,Se,_,_,_), Off = Z, Zn = (-), Ds = (-) ; '$gmtime'(S,K,Y,Mo,Da,H,Mi,Se,Off,Zn,Ds0), ( K =:= 0 -> Ds = (-) ; Ds = Ds0 ) ), Sec is Se+(float(T)-S), D = date(Y,Mo,Da,H,Mi,Sec,Off,Zn,Ds), ( var(Z) -> Z = Zn ; true ).
date_time_stamp(D,T) :- ( D = date(Y,M,Da) -> H = 0, Mi = 0, S = 0, O = 0 ; D = date(Y,M,Da,H,Mi,S,O0,_,_), ( integer(O0) -> O = O0 ; O = 0 ) ), '$timegm'(Y,M,Da,H,Mi,T0), T is float(T0+S+O).
format_time(Out,F,T) :- ( number(T) -> stamp_date_time(T,D,local) ; T = date(Y,M,Da) -> D = date(Y,M,Da,0,0,0,0,'UTC',-) ; D = T ), D = date(Y1,M1,D1,H,Mi,S,O,Z,_), Si is floor(S), Ms is floor((S-Si)*1000), format(atom(Msa),'~`0t~d~3|',[Ms]), ( atom(Z), Z \== (-) -> Zn = Z ; Zn = '' ), ( integer(O) -> O1 = O ; O1 = 0 ),
    atom_codes(F,Fc), '$tf'(Fc,Msa,Fc1), atom_codes(F1,Fc1), '$strftime'(F1,Y1,M1,D1,H,Mi,Si,O1,Zn,A), format(Out,'~w',[A]).
'$tf'([],_,[]).
'$tf'([0'%,0'f|T],M,R) :- !, atom_codes(M,C), append(C,R1,R), '$tf'(T,M,R1).
'$tf'([0'%,0'3,0'f|T],M,R) :- !, '$tf'([0'%,0'f|T],M,R).
'$tf'([0'%,C|T],M,[0'%,C|R]) :- !, '$tf'(T,M,R).
'$tf'([C|T],M,[C|R]) :- '$tf'(T,M,R).

% ---- system
statistics(K,V) :- ( K == runtime -> '$stat'(runtime,T), V = [T,0] ; K == cputime -> '$stat'(cputime,V) ; K == process_cputime -> '$stat'(cputime,V) ; ( K == walltime ; K == real_time ) -> '$stat'(walltime,T), V = [T,0] ; '$stat'(K,V) ).
time(G) :- '$stat'(inferences,I0), '$stat'(cputime,T0), ( catch(G,E,true) -> R = yes ; R = no ), '$stat'(cputime,T1), '$stat'(inferences,I1),
    T is T1-T0, I is I1-I0-2, ( T > 0 -> Li is truncate(I/T) ; Li = 0 ), format(user_error,'% ~D inferences, ~3f CPU (~D Lips)~n',[I,T,Li]), ( nonvar(E) -> throw(E) ; R == yes ).

% ---- top level
'$print_error'(E) :- flush_output, '$msg'(E), flush_output(user_error).
'$msg'(E) :- var(E), !, format(user_error,'Error: unknown~n',[]).
'$msg'('$interrupt') :- !, format(user_error,'% interrupted~n',[]).
'$msg'(error(F,C)) :- !, ( nonvar(C), C = context(P,_), P = PN/_, \+ sub_atom(PN,0,1,_,'$') -> format(user_error,'Error: ~q: ',[P]) ; format(user_error,'Error: ',[]) ), '$msgf'(F), nl(user_error).
'$msg'(E) :- format(user_error,'Error: uncaught exception: ~q~n',[E]).
'$msgf'(F) :- var(F), !, write(user_error,unknown).
'$msgf'(existence_error(procedure,P)) :- !, format(user_error,'Unknown procedure ~q',[P]).
'$msgf'(existence_error(T,P)) :- !, format(user_error,'~w `~q'' does not exist',[T,P]).
'$msgf'(type_error(T,V)) :- !, format(user_error,'Type error: `~w'' expected, found `~q''',[T,V]).
'$msgf'(domain_error(T,V)) :- !, format(user_error,'Domain error: `~w'' expected, found `~q''',[T,V]).
'$msgf'(instantiation_error) :- !, write(user_error,'Arguments are not sufficiently instantiated').
'$msgf'(evaluation_error(E)) :- !, format(user_error,'Arithmetic: evaluation error: ~q',[E]).
'$msgf'(syntax_error(E)) :- !, format(user_error,'Syntax error: ~w',[E]).
'$msgf'(resource_error(E)) :- !, format(user_error,'Resource error: ~w',[E]).
'$msgf'(permission_error(A,T,C)) :- !, format(user_error,'No permission to ~w ~w `~q''',[A,T,C]).
'$msgf'(F) :- writeq(user_error,F).
'$main'(Args) :- nb_setval('$if',[]), nb_setval('$argv',[]), '$undef_on', nb_setval('$init',[]), nb_setval('$path',[]), nb_setval('$main_goal',[]), '$flag'(5,1),
    '$scan'(Args,none,Acts,Av), nb_setval('$argv',Av), nb_setval('$trace',off), nb_setval('$trace_in',no), '$acts'(Acts,true,Q), nb_getval('$main_goal',G), ( G = [G1] -> '$run_main'(G1) ; true ),
    ( Q == quiet -> true ; Q == halt -> halt ; format('true-prolog 0.1 (64 bit)~n',[]) ), '$top'.
% command line: options and files in the order of writing. the rest is for the program (flag argv).
% after the first file, only *.pl files are loaded. a file that begins with #! takes all the rest
'$scan'([],_,[],[]).
'$scan'(['--'|T],_,[],T) :- !.
'$scan'(['-q'|T],F,[quiet|A],R) :- !, '$scan'(T,F,A,R).
'$scan'(['--iso'|T],F,[iso|A],R) :- !, '$scan'(T,F,A,R).
'$scan'(['-g',G|T],F,[goal(G)|A],R) :- !, '$scan'(T,F,A,R).
'$scan'(['-t',halt|T],F,[halt|A],R) :- !, '$scan'(T,F,A,R).
'$scan'([H|T],none,[load(H)|A],R) :- !, ( H \== user, catch('$file'(H,P),_,fail) -> ( '$script'(P) -> A = [], R = T ; '$scan'(T,some,A,R) ) ; '$scan'(T,none,A,R) ).
'$scan'([H|T],F,[load(H)|A],R) :- '$pl_name'(H), exists_file(H), !, ( '$script'(H) -> A = [], R = T ; '$scan'(T,F,A,R) ).
'$scan'(R,_,[],R).
'$pl_name'(H) :- member(E,['.pl','.pro','.prolog']), sub_atom(H,_,_,0,E), !.
'$script'(P) :- open(P,read,S), ( '$shebang'(S) -> close(S) ; close(S), fail ).
'$acts'([],Q,Q).
'$acts'([H|T],Q0,Q) :- '$act'(H,Q0,Q1), !, '$acts'(T,Q1,Q).
'$act'(quiet,_,quiet).
'$act'(halt,_,halt).
'$act'(iso,Q,Q) :- '$flag'(3,1), op(0,xfx,=>), op(0,xfx,:=), op(0,fx,$), op(0,fx,[volatile,thread_local,thread_initialization]).
'$act'(goal(G),_,quiet) :- catch(( '$parse'(G,T0,_), call(T0) ),E,('$print_error'(E),halt(2))) -> true ; format(user_error,'Warning: goal failed: ~w~n',[G]), halt(1).
'$act'(load(F),Q,Q) :- catch(consult(F),E,'$print_error'(E)).
'$run_main'(G) :- catch(G,E,('$print_error'(E),halt(2))) -> halt ; format(user_error,'Warning: goal failed: ~q~n',[G]), halt(1).
'$top' :- repeat, catch('$query',E,('$trap'(0),'$print_error'(E),fail)), fail.
'$query' :- ( '$tty' -> nb_getval('$trace',T), ( T == off -> true ; T == creep -> write('[trace] ') ; write('[debug] ') ), write('?- '), flush_output ; true ), '$hist'(1), '$read'(user_input,G,N,_,_,_), '$hist'(0), ( G == end_of_file -> ( '$tty' -> nl ; true ), halt ; true ), ( '$tty' -> '$eol' ; true ), '$run'(G,N).
% drop the rest of the line after the query, so that '$more' waits for a new line
'$eol' :- '$getc'(user_input,C,1,0), ( C == 10 -> '$getc'(user_input,_,0,0) ; C == 0'% -> '$skip' ; ( C == 32 ; C == 9 ) -> '$getc'(user_input,_,0,0), '$eol' ; true ).
'$run'(G,N) :- '$choice'(C0), ( '$ask'(G,D), \+ \+ '$answer'(N), ( D == det -> write('.'), nl ; '$more' ) -> true ; write('false.'), nl ), C0 = C0, flush_output.
'$ask'(G,D) :- '$trap'(0), nb_setval('$trace_in',no), '$choice'(B0), ( '$traced'(G) -> trace:top(G) ; '$untraced'(G) ), '$choice'(B1), ( B0 == B1 -> D = det ; D = nondet ).
'$ask'(_,_) :- '$trap'(0), fail.
% the tracer is lib/trace.pl. when a program calls trace, '$trap' gives the next goals of the program to '$trace_rest' (engine.c, trace_body of module.c)
'$untraced'(G) :- '$choice'(B0), call(G), '$choice'(B1), ( '$trace_on' -> '$trap'(0), ( B0 == B1 -> true ; true ; nb_getval('$trace',T), T \== off, '$trap'(1), fail ) ; true ).
'$trace_rest'(G) :- trace:rest(G).
'$traced'(G) :- ( nb_getval('$trace',T), T \== off -> true ; '$has_trace'(G), \+ '$pred'(trace,dynamic,_), '$use_file'(library(trace),user,[trace/0]) ), !.
'$has_trace'(G) :- nonvar(G), G = (A,B), ( A == trace -> true ; '$has_trace'(A) -> true ; B == trace -> true ; '$has_trace'(B) ).
% one key for the tracer. in other cases than a usual terminal: a line
'$ask_key'(C) :- ( '$key'(C0) -> C = C0 ; '$first_char'(C) ).
'$first_char'(C) :- '$getc'(user_input,C0,0,0), ( ( C0 == 32 ; C0 == 9 ) -> '$first_char'(C) ; C = C0, ( C == 10 -> true ; C == -1 -> true ; '$skip' ) ).
'$refs'(P,R) :- '$refs'(P,0,R).
'$refs'(P,R0,R) :- '$next_ref'(P,R0,R1), ( \+ \+ ( '$ref_src'(R1,H,_), P = M:G, ( nonvar(H), H = _:G ; H = G ), M = M ), R = R1 ; '$refs'(P,R1,R) ).
'$visible'([],[]).
'$visible'([N=V|T],R) :- ( sub_atom(N,0,1,_,'_') -> R = R1 ; R = [N=V|R1] ), '$visible'(T,R1).
% variables are written with the names in the query. constraints that are left are written after the bindings
'$answer'(N0) :- term_attvars(N0,Vs), ( Vs == [] -> N = N0, Gs = [] ; copy_term(N0,N,Gs) ), '$visible'(N,N1), '$bound'(N1,B), '$name_vars'(N), ( B == [], Gs == [] -> write(true) ; '$pr'(B), ( B \== [], Gs \== [] -> write(','), nl ; true ), '$pr_goals'(Gs) ).
'$name_vars'([]).
'$name_vars'([N=V|T]) :- '$name_vars'(T), ( var(V) -> V = '$varname'(N) ; true ).
'$pr_goals'([]).
'$pr_goals'([G|T]) :- '$no_mod'(G,G1), '$write'([],G1,21,999), ( T == [] -> true ; write(','), nl, '$pr_goals'(T) ).
'$no_mod'(M:G,G1) :- atom(M), !, '$no_mod'(G,G1).
'$no_mod'(freeze(V,G),freeze(V,G1)) :- !, '$no_mod'(G,G1).
'$no_mod'(when(V,G),when(V,G1)) :- !, '$no_mod'(G,G1).
'$no_mod'(G,G).
'$bound'([],[]).
'$bound'([N=V|T],R) :- ( var(V) -> ( '$same'(T,V,M) -> R = [N=M|R1] ; R = R1 ) ; R = [N=V|R1] ), '$bound'(T,R1).
'$same'([N=W|T],V,M) :- ( V == W -> M = '$name'(N) ; '$same'(T,V,M) ).
'$pr'([]).
'$pr'([X]) :- !, '$pr1'(X).
'$pr'([X|T]) :- '$pr1'(X), write(','), nl, '$pr'(T).
'$pr1'(N='$name'(M)) :- !, write(N), write(' = '), write(M).
'$pr1'(N=V) :- write(N), write(' = '), ( atom(V), '$optype'(V,P,I,S), P+I+S > 0 -> write('('), writeq(V), write(')') ; '$write'([],V,21,699) ).
'$more' :- ( '$tty' -> write(' '), flush_output, '$line'(C), ( C == 0'; -> fail ; true ) ; write(' ;'), nl, write('...'), nl ).
'$line'(C) :- '$getc'(user_input,C,0,0), ( C == 10 -> true ; C == -1 -> true ; '$skip' ).
'$skip' :- '$getc'(user_input,C,0,0), ( C == 10 -> true ; C == -1 -> true ; '$skip' ).
:- '$system'.
:- '$meta_list'([call(0),call(1,?),call(2,?,?),call(3,?,?,?),call(4,?,?,?,?),call(5,?,?,?,?,?),call(6,?,?,?,?,?,?),call(7,?,?,?,?,?,?,?),call(8,?,?,?,?,?,?,?,?),setup_call_catcher_cleanup(0,0,?,0),table(:),tnot(0),copy_predicate_clauses(:,:),at_halt(0),with_mutex(?,0),call_residue_vars(0,?),call_dcg(//,?,?),clause(:,?,?),assertz(:,?),asserta(:,?),assert(:,?),autoload(:),autoload(:,?),untable(:),current_table(:,?),once(0),ignore(0),not(0),forall(0,0),findall(?,0,-),findall(?,0,-,?),
   bagof(?,^,-),setof(?,^,-),aggregate_all(?,0,-),catch(0,?,0),call_cleanup(0,0),setup_call_cleanup(0,0,0),freeze(?,0),when(?,0),maplist(1,?),maplist(2,?,?),maplist(3,?,?,?),maplist(4,?,?,?,?),
   foldl(3,?,?,?),foldl(4,?,?,?,?),include(1,?,?),exclude(1,?,?),partition(1,?,?,?),predsort(3,?,?),with_output_to(?,0),time(0),phrase(//,?),phrase(//,?,?),apply(:,?),
   assert(:),asserta(:),assertz(:),retract(:),retractall(:),abolish(:),clause(:,?),dynamic(:),discontiguous(:),meta_predicate(:),initialization(0),initialization(0,?),
   current_predicate(:),current_predicate(?,:),predicate_property(:,?),listing(:),consult(:),ensure_loaded(:),use_module(:),use_module(:,?),reexport(:),reexport(:,?)],user).
:- maplist('$library',[append/3,append/2,member/2,memberchk/2,reverse/2,nth0/3,nth1/3,nth0/4,nth1/4,last/2,sum_list/2,sumlist/2,sumlist/3,max_list/2,min_list/2,
   max_member/2,min_member/2,numlist/3,select/3,selectchk/3,select/4,exclude/3,include/3,partition/4,subtract/3,intersection/3,union/3,delete/3,
   permutation/2,list_to_set/2,flatten/2,pairs_keys_values/3,pairs_keys/2,pairs_values/2,maplist/2,maplist/3,maplist/4,maplist/5,foldl/4,foldl/5,predsort/3,
   otherwise/0,time/1,plus/3,succ/2,must_be/2,type_error/2,domain_error/2,instantiation_error/1,aggregate_all/3,apply/2,sformat/3,length/2,ignore/1,portray_clause/1,listing/1]).
:- maplist('$library',[encoding/1,set_module/1,license/1,license/2,noprofile/1,redefine_system_predicate/1,set_prolog_gc_thread/1,create_prolog_flag/3,exists_source/1,exists_source/2,abolish_all_tables/0,absolute_file_name/2,absolute_file_name/3,access_file/2,assert/2,asserta/2,assertz/2,at_halt/1,autoload/1,autoload/2,call_dcg/3,call_residue_vars/2,character_count/2,clause/3,compound_name_arguments/3,compound_name_arity/3,copy_predicate_clauses/2,copy_stream_data/2,current_key/1,current_table/2,date_time_stamp/2,directory_file_path/3,expand_file_name/2,file_name_extension/3,flag/3,format_time/3,garbage_collect_atoms/0,garbage_collect_clauses/0,get_flag/2,instance/2,is_absolute_file_name/1,is_most_general_term/1,is_of_type/2,line_count/2,line_position/2,message_to_codes/3,name/2,nb_current/2,nb_current_/2,nonground/2,normalize_space/2,print_message/2,prolog_load_context/2,prompt/2,prompt1/1,public/1,read_string/3,read_string/5,recorda/2,recorda/3,recorded/2,recorded/3,recordz/2,recordz/3,same_file/2,set_flag/2,set_prolog_stack/2,set_random/1,set_stream/2,shell/1,stamp_date_time/3,style_check/1,sub_atom_icasechk/3,thread_local/1,thread_self/1,tmp_file/2,tmp_file_stream/3,tnot/1,trim_stacks/0,untable/1,version/0,volatile/1,wildcard_match/2,wildcard_match/3,with_mutex/2,working_directory/2,write_length/3,term_hash/2,open_string/2,same_term/2,duplicate_term/2,term_singletons/2,nb_delete/1,erase/1,delete_file/1,make_directory/1,delete_directory/1,rename_file/2,size_file/2,time_file/2,directory_files/2,exists_directory/1,chdir/1,sleep/1,shell/2,setenv/2,unsetenv/1,cyclic_term/1]).
