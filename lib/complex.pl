/* complex numbers. written for true-prolog.
     ?- Z := (1+2*i)*(3-i).      Z = 5+5*i
   inside, c(Re,Im) is the number. integers and rationals stay exact in + - * / and integer powers.
   anything else (sin(1), max(1,2), pi ...) goes to is/2 as it is */
:- module(complex,[(:=)/2]).
Z := X :- ev(X,c(A,B)), show(A,B,Z).

ev(X,_) :- var(X), !, throw(error(instantiation_error,context((:=)/2,_))).
ev(i,c(0,1)) :- !.
ev(+X,Z) :- !, ev(X,Z).
ev(-X,c(A,B)) :- !, ev(X,c(P,Q)), A is -P, B is -Q.
ev(X+Y,c(A,B)) :- !, ev(X,c(P,Q)), ev(Y,c(R,S)), A is P+R, B is Q+S.
ev(X-Y,c(A,B)) :- !, ev(X,c(P,Q)), ev(Y,c(R,S)), A is P-R, B is Q-S.
ev(X*Y,Z) :- !, ev(X,U), ev(Y,V), mul(U,V,Z).
ev(X/Y,Z) :- !, ev(X,U), ev(Y,V), dv(U,V,Z).
ev(X^Y,Z) :- !, ev(X,U), ev(Y,V), pw(V,U,Z).
ev(X**Y,Z) :- !, ev(X^Y,Z).
ev(re(X),c(A,0)) :- !, ev(X,c(A,_)).
ev(im(X),c(B,0)) :- !, ev(X,c(_,B)).
ev(conj(X),c(A,B)) :- !, ev(X,c(A,Q)), B is -Q.
ev(abs(X),c(R,0)) :- !, ev(X,U), mag(U,R).
ev(arg(X),c(T,0)) :- !, ev(X,U), angle(U,T).
ev(exp(X),Z) :- !, ev(X,U), ex(U,Z).
ev(log(X),Z) :- !, ev(X,U), ln(U,Z).
ev(sqrt(X),Z) :- !, ev(X,U), sq(U,Z).
ev(sin(X),c(A,B)) :- !, ev(X,c(P,Q)), ( Q =:= 0 -> A is sin(P), B = 0 ; A is sin(P)*cosh(Q), B is cos(P)*sinh(Q) ).
ev(cos(X),c(A,B)) :- !, ev(X,c(P,Q)), ( Q =:= 0 -> A is cos(P), B = 0 ; A is cos(P)*cosh(Q), B is -sin(P)*sinh(Q) ).
ev(X,c(A,0)) :- A is X.

mul(c(A,B),c(C,D),c(E,F)) :- E is A*C-B*D, F is A*D+B*C.
dv(c(A,B),c(C,D),c(E,F)) :- D =:= 0, !, E is A/C, F is B/C.	% as good as is/2 for real numbers
dv(c(A,B),c(C,D),c(E,F)) :- N is C*C+D*D, E is (A*C+B*D)/N, F is (B*C-A*D)/N.
mag(c(A,B),R) :- ( B =:= 0 -> R is abs(A) ; A =:= 0 -> R is abs(B) ; R is sqrt(A*A+B*B) ).
ex(c(P,Q),c(A,B)) :- ( Q =:= 0 -> A is exp(P), B = 0 ; A is exp(P)*cos(Q), B is exp(P)*sin(Q) ).
ln(c(P,Q),c(A,B)) :- Q =:= 0, P > 0, !, A is log(P), B = 0.
ln(U,c(A,B)) :- mag(U,R), A is log(R), angle(U,B).
% a real number is real even if its Im is -0.0: the angle of -1 is pi, never -pi
angle(c(P,Q),T) :- ( Q =:= 0, P < 0 -> T is pi ; T is atan2(Q,P) ).
% divides by the bigger part, so the smaller one keeps its digits
sq(c(P,Q),c(A,B)) :- Q =:= 0, !, ( P < 0 -> A = 0, B is sqrt(-P) ; A is sqrt(P), B = 0 ).
sq(c(P,Q),c(A,B)) :- P >= 0, !, mag(c(P,Q),R), A is sqrt((R+P)/2), B is Q/(2*A).
sq(c(P,Q),c(A,B)) :- mag(c(P,Q),R), B0 is sqrt((R-P)/2), A is abs(Q)/(2*B0), ( Q < 0 -> B is -B0 ; B = B0 ).

% pw(Exponent,Base,Z)
pw(c(N,I),U,Z) :- I =:= 0, integer(N), !, ip(N,U,Z).
pw(c(E,F),c(A,B),Z) :- A =:= 0, B =:= 0, !,
    ( E > 0 -> Z = c(0,0) ; F =:= 0 -> throw(error(evaluation_error(zero_divisor),context((:=)/2,_)))
    ; throw(error(evaluation_error(undefined),context((:=)/2,_))) ).
pw(c(E,F),c(A,B),c(C,0)) :- F =:= 0, B =:= 0, A > 0, !, C is A**E.
pw(V,U,Z) :- ln(U,L), mul(V,L,W), ex(W,Z).
ip(0,_,c(1,0)) :- !.
ip(N,U,Z) :- N < 0, !, M is -N, ip(M,U,V), dv(c(1,0),V,Z).
ip(N,U,Z) :- H is N//2, ip(H,U,V), mul(V,V,W), ( N mod 2 =:= 1 -> mul(W,U,Z) ; Z = W ).

show(A,B,Z) :- B =:= 0, !, Z = A.
show(A,B,Z) :- A =:= 0, !, im(B,Z).
show(A,B,Z) :- B < 0, !, C is -B, im(C,I), Z = A-I.
show(A,B,A+I) :- im(B,I).
im(1,Z) :- !, Z = i.
im(-1,Z) :- !, Z = -i.
im(B,B*i).
