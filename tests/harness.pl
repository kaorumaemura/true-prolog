% reads goals from a file, prints up to 6 solutions or error of each
run(F) :- open(F,read,S), loop(S), close(S).
loop(S) :- catch(read_term(S,G,[variable_names(N)]),error(E,_),(G='$err'(E),N=[])), step(G,N,S).
step(end_of_file,_,_) :- !.
step(G,N,S) :- writeq(G), write('  ==> '), one(G,N), nl, loop(S).
one('$err'(_),_) :- !, write(syntax).
one(G,N) :- nb_setval(cnt,0), catch(sols(G,N),E,err(E)), !.
one(_,_) :- write(no).
sols(G,N) :- call(G), \+ \+ (copy_term_nat(N,N1), numbervars(N1,0,_), show(N1)), nb_getval(cnt,C), C1 is C+1, nb_setval(cnt,C1), C1 >= 6, !.
sols(_,_) :- write(no).
show([]) :- write('yes; ').
show([_=V|T]) :- shv(V), write(' '), show1(T).
show1([]) :- write('; ').
show1([_=V|T]) :- shv(V), write(' '), show1(T).
err(error(E,_)) :- !, \+ \+ (numbervars(E,0,_), write('err '), writeq(E)).
err(E) :- \+ \+ (numbervars(E,0,_), write('ball '), writeq(E)).
shv(V) :- nonvar(V), is_stream(V), !, write('S').
shv(V) :- writeq(V).
