:- module(base64,[base64/2,base64//1,base64url/2]).
base64(P,E) :- ( nonvar(P) -> atom_codes(P0,P), utf(P0,C), phrase(enc(C),X), atom_codes(E,X) ; atom_codes(E,X), phrase(dec(C),X), atom_codes(P,C) ).
utf(A,C) :- atom_codes(A,C).
base64(P) --> { nonvar(P) }, !, enc(P).
base64(P) --> dec(P).
base64url(P,E) :- ( nonvar(P) -> base64(P,E0), atom_codes(E0,C0), url(C0,C), atom_codes(E,C) ; atom_codes(E,C), url1(C,C1), length(C1,N), K is -N mod 4, length(Pad,K), maplist(=(0'=),Pad), append(C1,Pad,C2), atom_codes(E1,C2), base64(P,E1) ).
url([],[]).
url([C|T],R) :- ( C == 0'= -> R = R1 ; C == 0'+ -> R = [0'-|R1] ; C == 0'/ -> R = [0'_|R1] ; R = [C|R1] ), url(T,R1).
url1([],[]).
url1([C|T],[D|R]) :- ( C == 0'- -> D = 0'+ ; C == 0'_ -> D = 0'/ ; D = C ), url1(T,R).
enc([]) --> !.
enc([A,B,C|T]) --> !, { X is A<<16\/B<<8\/C }, ch(X,18), ch(X,12), ch(X,6), ch(X,0), enc(T).
enc([A,B]) --> !, { X is A<<16\/B<<8 }, ch(X,18), ch(X,12), ch(X,6), "=".
enc([A]) --> { X is A<<16 }, ch(X,18), ch(X,12), "==".
ch(X,S) --> { I is X>>S/\63, v(C,I) }, [C].
v(C,I) :- ( nonvar(I) -> ( I < 26 -> C is I+0'A ; I < 52 -> C is I+71 ; I < 62 -> C is I-4 ; I =:= 62 -> C = 0'+ ; C = 0'/ )
    ; C >= 0'A, C =< 0'Z -> I is C-0'A ; C >= 0'a, C =< 0'z -> I is C-71 ; C >= 0'0, C =< 0'9 -> I is C+4 ; C == 0'+ -> I = 62 ; C == 0'/, I = 63 ).
dec(L) --> [A,B,C,D], { C \== 0'= }, !, { v(A,X), v(B,Y), v(C,Z), ( D == 0'= -> N is X<<18\/Y<<12\/Z<<6 ; v(D,W), N is X<<18\/Y<<12\/Z<<6\/W ), P is N>>16, Q is N>>8/\255, R is N/\255, ( D == 0'= -> L = [P,Q|T] ; L = [P,Q,R|T] ) }, dec(T).
dec([P]) --> [A,B,0'=,0'=], !, { v(A,X), v(B,Y), P is X<<2\/Y>>4 }.
dec([]) --> [].
