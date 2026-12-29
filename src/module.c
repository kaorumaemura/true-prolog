/* modules. predicate of module m is stored under the name "m\001name", user and system share plain names.
   goals in clauses are renamed when compiled, so there is no cost at run time.
   goal arguments (meta_predicate) are passed as m:Goal */
#include "tp.h"
#include <ctype.h>
Word curmod;	/* module of the file being loaded. 0 = user */
static Word *sysmods; static int nsys;	/* modules of library */
static bool is_user(Word m) { return !m || m == ATOM(user) || m == ATOM(system); }
bool is_sysmod(Word m) { for (int i = 0; i < nsys; i++) if (sysmods[i] == m) return true; return false; }
void add_sysmod(Word m) { if (is_sysmod(m)) return; sysmods = realloc(sysmods, (nsys + 1) * sizeof *sysmods); sysmods[nsys++] = m; }
bool is_ctl(Word f) { return f == F_comma || f == F_semi || f == F_arrow || f == F_soft || f == F_not; }
/* M:N:T -> T. *m is changed only when there is ':'. 0 = user */
Word strip_mod(Word t, Word *m)
{
    DEREF(t);
    while (TAG(t) == STR && *PTR(t) == F_colon) {
	Word a = deref(PTR(t)[1]); if (is_var(a)) inst_err();
	if (!is_atom(a)) type_err("module", a);
	*m = is_user(a) ? 0 : a; t = deref(PTR(t)[2]);
    }
    return t;
}
Pred *mpred(Word mod, Word f)
{
    static struct { Word m, f; Pred *p; } cache[256];
    if (is_user(mod)) return get_pred(f);
    unsigned h = (AIDX(mod) * 31 + FIDX(f)) & 255; if (cache[h].m == mod && cache[h].f == f) return cache[h].p;
    Pred *b = get_pred(f), *p; if (b->builtin || is_ctl(f) || b->mod) return b;
    Buf n = { 0 }; bput(&n, ANAME(mod), ALEN(mod)); bput(&n, "\001", 1); bput(&n, ANAME(FNAME(f)), ALEN(FNAME(f)));
    p = get_pred(functor(atom_n(n.s, n.n), FARITY(f))); free(n.s);
    if (!p->mod) { p->mod = mod; p->base = b->lib && is_sysmod(mod) ? b->lib : b; }
    cache[h].m = mod; cache[h].f = f; return cache[h].p = p;
}
static const char *spec_of(Pred *p) { while (p->kind == P_ALIAS) p = (Pred *)p->code; return p->meta ? p->meta : p->kind == P_UNDEF && p->base ? spec_of(p->base) : NULL; }
Word qualify(Word m, Word t) { DEREF(t); return TAG(t) == STR && *PTR(t) == F_colon && is_atom(deref(PTR(t)[1])) ? t : mkstr(F_colon, m ? m : ATOM(user), t); }
void wrap_args(const char *spec, Word mod, Word *a) { for (int i = 0; spec[i]; i++) if (isdigit((unsigned char)spec[i]) || strchr(":^/", spec[i])) a[i] = qualify(mod, a[i]); }
/* clause which calls trace: goals after it are given to the tracer when it is on.
   a, trace, b, !, c -> a, trace, ('$trace_on' -> '$trace_rest'(b) ; b), !, ('$trace_on' -> '$trace_rest'(c) ; c) */
static bool ctl(Word g) { return TAG(g) == STR && is_ctl(*PTR(g)) && *PTR(g) != F_not; }
static bool has(Word g, Word x) { DEREF(g); check_c(); return g == x || (ctl(g) && (has(PTR(g)[1], x) || has(PTR(g)[2], x))); }
static Word seg(Word g, Word mod)
{
    static Word on, rest; if (!on) { on = atom_s("$trace_on"); rest = functor(atom_s("$trace_rest"), 1); }
    DEREF(g); check_c();
    if (!has(g, ATOM(cut))) return mkstr(F_semi, mkstr(F_arrow, on, mkstr(rest, qualify(mod, g))), trace_body(g, mod));
    if (!ctl(g) || *PTR(g) != F_comma) return trace_body(g, mod);
    Word a = seg(PTR(g)[1], mod); return mkstr(F_comma, a, seg(PTR(g)[2], mod));
}
Word trace_body(Word b, Word mod)
{
    static Word tr; if (!tr) tr = atom_s("trace");
    DEREF(b); check_c(); if (!ctl(b) || !has(b, tr)) return b;
    Word f = *PTR(b), x = trace_body(PTR(b)[1], mod), y = PTR(b)[2];
    return mkstr(f, x, f != F_semi && has(PTR(b)[1], tr) ? seg(y, mod) : trace_body(y, mod));
}
/* body of clause of module mod: rename goals, qualify arguments */
Word expand_body(Word b, Word mod)
{
    DEREF(b);
    if (is_var(b)) return mod ? mkstr(F_call1, qualify(mod, b)) : b;
    if (!is_callable(b) || b == ATOM(cut)) return b;
    if (TAG(b) == STR && *PTR(b) == F_colon) {
	Word m = deref(PTR(b)[1]), g = deref(PTR(b)[2]); if (!is_atom(m) || is_var(g)) return b;
	if (!is_callable(g)) type_err("callable", b);
	return expand_body(g, is_user(m) ? 0 : m);
    }
    Word f = TAG(b) == ATM ? functor(b, 0) : TAG(b) == LST ? F_dot : *PTR(b); int n = FARITY(f); Word *a = PTR(b) + (TAG(b) == STR);
    check_c();
    if (is_ctl(f)) {
	Word x = expand_body(a[0], mod), y = n == 2 ? expand_body(a[1], mod) : 0;
	if (x == deref(a[0]) && (n < 2 || y == deref(a[1]))) return b;
	return n == 2 ? mkstr(f, x, y) : mkstr(f, x);
    }
    Pred *p = mpred(mod, f); const char *s = spec_of(p); while (p->kind == P_ALIAS) p = (Pred *)p->code;
    bool wrap = s && (mod || p->mod); if (!wrap && p->fun == f) return b;
    if (!n) return FNAME(p->fun);
    need(n + 1); Word *q = M.H; M.H += n + 1; q[0] = p->fun; memcpy(q + 1, a, n * 8);
    if (wrap) wrap_args(s, mod, q + 1);
    return p->fun == F_dot ? MK(q + 1, LST) : MK(q, STR);
}
/* call(Mod:Goal, X[1],...,X[k]): put arguments to X. result is predicate to call */
Pred *call_colon(Word g, int k)
{
    Word mod = 0, f; g = strip_mod(g, &mod); int m; Word *a; if (is_var(g)) inst_err(); if (!is_callable(g)) type_err("callable", g);
    if (is_atom(g)) { f = g; m = 0; a = NULL; } else if (TAG(g) == LST) { a = PTR(g); f = ATOM(dot); m = 2; } else { a = PTR(g); f = FNAME(*a); m = FARITY(*a); a++; }
    if (m < 1) for (int i = 0; i < k; i++) X[i] = X[i + 1]; else { for (int i = k; i > 0; i--) X[m + i - 1] = X[i]; for (int i = 0; i < m; i++) X[i] = a[i]; }
    f = functor(f, m + k);
    if (is_ctl(f)) { X[0] = m + k == 2 ? mkstr(f, qualify(mod, X[0]), qualify(mod, X[1])) : mkstr(f, qualify(mod, X[0])); return get_pred(F_call1); }
    Pred *p = mpred(mod, f); const char *s = spec_of(p); while (p->kind == P_ALIAS) p = (Pred *)p->code;
    if (s && (mod || p->mod)) wrap_args(s, mod, X);
    return p;
}
/* control construct in module: (A,B) -> (m:A,m:B) */
Word wrap_control(Word g, Word mod)
{
    Word f = *PTR(g), l = deref(PTR(g)[1]);
    if (f == F_not) return mkstr(f, qualify(mod, l));
    if (f == F_semi && TAG(l) == STR && (*PTR(l) == F_arrow || *PTR(l) == F_soft)) l = wrap_control(l, mod); else l = qualify(mod, l);
    return mkstr(f, l, qualify(mod, PTR(g)[2]));
}
void enter_alias(Pred *p, Pred *t) { const char *s = spec_of(t); if (s) wrap_args(s, p->mod, X); }
