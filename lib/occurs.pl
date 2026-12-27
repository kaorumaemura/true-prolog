:- module(occurs,[contains_term/2,contains_var/2,free_of_term/2,free_of_var/2,occurrences_of_term/3,occurrences_of_var/3,sub_term/2,sub_term_shared_variables/3,sub_var/2]).
contains_term(X,T) :- \+ free_of_term(X,T).
contains_var(X,T) :- \+ free_of_var(X,T).
free_of_term(X,T) :- \+ ( sub_term(S,T), \+ \+ X = S ).
free_of_var(X,T) :- \+ ( sub_term(S,T), S == X ).
occurrences_of_term(X,T,N) :- findall(x,(sub_term(S,T),subsumes_term(X,S)),L), length(L,N).
occurrences_of_var(X,T,N) :- findall(x,(sub_term(S,T),S == X),L), length(L,N).
sub_term(X,X).
sub_term(X,T) :- compound(T), arg(_,T,A), sub_term(X,A).
sub_var(X,T) :- sub_term(S,T), S == X, !.
sub_term_shared_variables(S,T,V) :- term_variables(S,V1), outside(T,S,O), term_variables(O,V2), include(in(V2),V1,V).
in(L,X) :- member(Y,L), Y == X, !.
outside(T,S,O) :- ( T == S -> O = [] ; compound(T) -> T =.. [_|As], maplist(out(S),As,O) ; O = T ).
out(S,A,O) :- outside(A,S,O).
