% library(complex). the same goals are checked with python in complex.py
:- use_module(library(complex)).
t(S) :- catch(( Z := S -> true ; Z = no ),error(E,_),Z = err(E)), writeq(S), write(' ==> '), writeq(Z), nl.
u(G) :- catch(( G -> R = yes ; R = no ),error(E,_),R = err(E)), print(G), write(' ==> '), writeq(R), nl.
:- initialization(main).
main :- forall(member(S,[(1+2*i)*(3-i),i*i,i,-i,+i,2*i,-2*i,1-i,1+2*i+(3-5*i),(1+2*i)/(3-4*i),(5+5*i)/(3-i),(1r2+i)*(1r3-i),7/2,6/2,0.3/0.1,
      i^0,i^2,i^3,i^(-1),0^0,(1+i)^10,(1+i)**10,(1+i)^(-2),i^(1+1),2^100,2^0.5,i^i,(-8)^(1/3),0^(1+i),0^0.5,
      re(3+4*i),im(3+4*i),conj(3+4*i),abs(3+4*i),abs(-3),arg(i),arg(-1),arg(1-i),
      sqrt(-4),sqrt(4),sqrt(3+4*i),sqrt(3-4*i),sqrt(-3+4*i),sqrt(-3-4*i),sqrt(2*i),sqrt(10^10+i),sqrt(-(10^10)+i),
      exp(0),exp(i*pi),log(-1),log(e),log(i),sin(i),cos(i),sin(1+i),cos(1+i),sin(0),max(1,2)+i,
      1/0,1/(0*i),0^(-1),0^(-0.5),0^i,log(0),foo+1,i+foo(i),log((-1-i)+i),arg(conj(-1)),sqrt(-2+0.0*(-i))]),t(S)),
    u((_ := _)), u((_ := 1+_)), u((5+5*i := (1+2*i)*(3-i))), u((1 := i)), u((X := 1+i, _ := X*X)).
