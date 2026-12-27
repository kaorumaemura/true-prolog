:- module(main,[main/0,argv_options/3]).
main :- current_prolog_flag(argv,Av), catch(( user:main(Av) -> C = 0 ; C = 1 ),E,( E = '$halt'(C) -> true ; print_message(error,E), C = 2 )), halt(C).
argv_options(Av,Pos,Opts) :- ao(Av,Pos,Opts).
ao([],[],[]).
ao(['--'|T],T,[]) :- !.
ao([A|T],P,[O|Os]) :- atom_concat('--',X,A), !, ( sub_atom(X,B,1,_,=) -> sub_atom(X,0,B,_,N), I is B+1, sub_atom(X,I,_,0,V0), val(V0,V) ; atom_concat('no-',N0,X) -> N = N0, V = false ; N = X, V = true ), !, atomic_list_concat(Ps,-,N), atomic_list_concat(Ps,'_',N1), O =.. [N1,V], ao(T,P,Os).
ao([A|T],P,Os) :- sub_atom(A,0,1,_,-), A \== (-), !, sub_atom(A,1,_,0,X), atom_chars(X,Cs), findall(O,(member(C,Cs),O =.. [C,true]),L), append(L,Os1,Os), ao(T,P,Os1).
ao([A|T],[A|P],Os) :- ao(T,P,Os).
val(A,V) :- ( atom_number(A,V) -> true ; V = A ).
