:- module(date,[date_time_value/3,day_of_the_week/2,day_of_the_year/2,parse_time/2,parse_time/3]).
date_time_value(year,date(Y,_,_,_,_,_,_,_,_),Y).
date_time_value(month,date(_,M,_,_,_,_,_,_,_),M).
date_time_value(day,date(_,_,D,_,_,_,_,_,_),D).
date_time_value(hour,date(_,_,_,H,_,_,_,_,_),H).
date_time_value(minute,date(_,_,_,_,M,_,_,_,_),M).
date_time_value(second,date(_,_,_,_,_,S,_,_,_),S).
date_time_value(utc_offset,date(_,_,_,_,_,_,O,_,_),O).
date_time_value(time_zone,date(_,_,_,_,_,_,_,Z,_),Z) :- Z \== (-).
date_time_value(daylight_saving,date(_,_,_,_,_,_,_,_,D),D) :- D \== (-).
date_time_value(date,date(Y,M,D,_,_,_,_,_,_),date(Y,M,D)).
date_time_value(time,date(_,_,_,H,M,S,_,_,_),time(H,M,S)).
day_of_the_week(date(Y,M,D),W) :- '$timegm'(Y,M,D,0,0,T), W is (T//86400+3) mod 7+1.
day_of_the_year(date(Y,M,D),N) :- '$timegm'(Y,M,D,0,0,T), '$timegm'(Y,1,1,0,0,T0), N is (T-T0)//86400+1.
parse_time(X,T) :- parse_time(X,_,T).
parse_time(X,iso_8601,T) :- atom_codes(X,C), phrase(iso(Y,Mo,D,H,Mi,S,Z),C), !, '$timegm'(Y,Mo,D,H,Mi,T0), T is float(T0+S+Z).
iso(Y,Mo,D,H,Mi,S,Z) --> n(4,Y), "-", n(2,Mo), "-", n(2,D), ( ( "T" ; " " ) -> n(2,H), ":", n(2,Mi), ( ":" -> n(2,S0), fr(S0,S) ; { S = 0 } ), zone(Z) ; { H = 0, Mi = 0, S = 0, Z = 0 } ).
iso(Y,Mo,D,H,Mi,S,Z) --> n(4,Y), n(2,Mo), n(2,D), ( "T" -> n(2,H), n(2,Mi), n(2,S), zone(Z) ; { H = 0, Mi = 0, S = 0, Z = 0 } ).
fr(S0,S) --> ".", !, ds(L), { L = [_|_], number_codes(F,[0'0,0'.|L]), S is S0+F }.
fr(S,S) --> [].
ds([C|T]) --> [C], { C >= 0'0, C =< 0'9 }, !, ds(T).
ds([]) --> [].
zone(0) --> "Z", !.
zone(Z) --> ( "+" -> { G = -1 } ; "-", { G = 1 } ), !, n(2,H), ( ":" -> [] ; [] ), n(2,M), { Z is G*(H*3600+M*60) }.
zone(0) --> [].
n(K,V) --> { length(L,K) }, dg(L), { number_codes(V,L) }.
dg([]) --> [].
dg([C|T]) --> [C], { C >= 0'0, C =< 0'9 }, dg(T).
