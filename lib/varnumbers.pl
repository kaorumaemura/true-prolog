:- module(varnumbers,[max_var_number/3,numbervars/1,varnumbers/2,varnumbers/3,varnumbers_names/3]).
numbervars(T) :- numbervars(T,0,_).
varnumbers(T,X) :- varnumbers(T,0,X).
varnumbers(T,Min,X) :- vn(T,Min,X,[],_).
vn(T,_,T,B,B) :- ( var(T) ; atomic(T) ), !.
vn('$VAR'(N),Min,X,B0,B) :- integer(N), N >= Min, !, ( memberchk(N-Y,B0) -> X = Y, B = B0 ; B = [N-X|B0] ).
vn(T,Min,X,B0,B) :- T =.. [F|As], vns(As,Min,Xs,B0,B), X =.. [F|Xs].
vns([],_,[],B,B).
vns([A|As],Min,[X|Xs],B0,B) :- vn(A,Min,X,B0,B1), vns(As,Min,Xs,B1,B).
varnumbers_names(T,X,Bs) :- vm(T,X,[],B), reverse(B,Bs).
vm(T,T,B,B) :- ( var(T) ; atomic(T) ), !.
vm('$VAR'(N),X,B0,B) :- ( atom(N) -> K = N ; integer(N) -> L is 0'A+N mod 26, I is N//26, char_code(C,L), ( I =:= 0 -> K = C ; atom_concat(C,I,K) ) ), !, ( memberchk(K=Y,B0) -> X = Y, B = B0 ; B = [K=X|B0] ).
vm(T,X,B0,B) :- T =.. [F|As], vms(As,Xs,B0,B), X =.. [F|Xs].
vms([],[],B,B).
vms([A|As],[X|Xs],B0,B) :- vm(A,X,B0,B1), vms(As,Xs,B1,B).
max_var_number(T,M0,M) :- ( ( var(T) ; atomic(T) ) -> M = M0 ; T = '$VAR'(N), integer(N) -> M is max(M0,N) ; T =.. [_|As], foldl(max_var_number,As,M0,M) ).
