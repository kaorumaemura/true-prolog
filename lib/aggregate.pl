:- module(aggregate,[aggregate/3,aggregate/4,aggregate_all/4,foreach/2]).
:- meta_predicate aggregate(?,^,-), aggregate(?,?,^,-), aggregate_all(?,?,0,-), foreach(0,0).
aggregate(S,G,R) :- tmpl(S,T), bagof(T,G,L), '$agg_list'(S,L,R).
aggregate(S,D,G,R) :- tmpl(S,T), setof(D-T,G,L0), pairs_values(L0,L), '$agg_list'(S,L,R).
aggregate_all(S,D,G,R) :- tmpl(S,T), findall(D-T,G,L0), sort(L0,L1), pairs_values(L1,L), '$agg_list'(S,L,R).
tmpl(S,T) :- '$agg_tmpl'(S,T).
foreach(G,B) :- term_variables(G,Gv), term_variables(B,Bv), split(Bv,Gv,Sh,Fr), T =.. [v|Sh], F =.. [f|Fr], findall(T,G,L), each(L,T,F,B).
split([],_,[],[]).
split([V|T],G,S,F) :- ( '$memq'(V,G) -> S = [V|S1], F = F1 ; S = S1, F = [V|F1] ), split(T,G,S1,F1).
each([],_,_,_).
each([X|L],T,F,B) :- copy_term(t(T,F,B),t(X,F,B1)), call(B1), each(L,T,F,B).
