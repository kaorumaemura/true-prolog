/* tabling. each variant of a call has a table of answers. a call which meets itself takes the answers found so far,
   and the leader (the oldest call of a group which depend on each other) repeats until no answer is added.
   also: '$vt_*', access to tables of variants (see cyclic.c) */
#include "tp.h"
#define B(n) static bool n(Word *A)
#define ARG(i) deref(A[i])
#define N(i) IVAL(ARG(i))
enum { FRESH, EVAL, INC, DONE };	/* INC: evaluated in this round, but its group is not finished */
typedef struct { int ans, st; Int dfn, low, round, spos, dep0; } Tbl;
static Tbl *tb; static int captb; static int calls = -1, cur = -1;
static int *scc; static Int nscc, capscc; static Int dfn, rnd, deps, changed;
static void depend(Int k) { deps++; if (cur >= 0 && tb[k].low < tb[cur].low) tb[cur].low = tb[k].low; }
B(t_call)	/* '$tbl_call'(Goal, K, Eval): Eval = 1 when it must be evaluated */
{
    bool nw; if (calls < 0) calls = vt_new(); int k = vt_find(calls, A[0], true, &nw);
    if (nw) { if (k >= captb) tb = realloc(tb, (captb = captb * 2 + 64) * sizeof *tb); tb[k] = (Tbl){ .ans = vt_new() }; }
    bool ev = tb[k].st == FRESH || (tb[k].st == INC && tb[k].round != rnd); if (!ev && tb[k].st != DONE) depend(k);
    return unify(A[1], MKINT(k)) && unify(A[2], MKINT(ev));
}
B(t_start)	/* '$tbl_start'(K, Prev) */
{
    Int k = N(0); Tbl *t = &tb[k];
    if (t->st == FRESH) { t->dfn = t->low = ++dfn; if (nscc == capscc) scc = realloc(scc, (capscc = capscc * 2 + 64) * sizeof *scc); t->spos = nscc; scc[nscc++] = k; }
    t->st = EVAL; t->round = rnd; t->dep0 = deps; int p = cur; cur = k; return unify(A[1], MKINT(p));
}
B(t_changed) { if (is_var(ARG(0))) return unify(A[0], MKINT(changed)); changed++; return true; }
B(t_add) { bool nw; vt_find(tb[N(0)].ans, A[1], true, &nw); changed += nw; return true; }	/* '$tbl_add'(K, Answer) */
B(t_ans) { return unify(A[1], MKINT(tb[N(0)].ans)); }		/* '$tbl_ans'(K, Table) */
B(t_end)	/* '$tbl_end'(K, Prev, Changed, Again) */
{
    Int k = N(0), p = N(1); Tbl *t = &tb[k]; Int again = 0;
    if (t->low < t->dfn) { t->st = INC; cur = p; depend(k); }
    else if (deps != t->dep0 && changed != N(2)) { rnd++; t->round = rnd; again = 1; }
    else { for (Int i = t->spos; i < nscc; i++) tb[scc[i]].st = DONE; nscc = t->spos; cur = p; }
    return unify(A[3], MKINT(again));
}
B(t_abort)	/* '$tbl_abort'(K, Prev): after exception */
{
    Tbl *t = &tb[N(0)]; if (t->st != DONE) { Int s = t->spos; for (Int i = s; i < nscc; i++) { Tbl *u = &tb[scc[i]]; vt_free(u->ans); u->ans = vt_new(); u->st = FRESH; } nscc = s; }
    cur = N(1); return true;
}
B(t_done) { return tb[N(0)].st == DONE; }
B(t_reset)	/* abolish_all_tables */
{ if (cur >= 0) perm_err("abolish", "table", atom_s("all")); if (calls < 0) return true; for (int i = 0; i < vt_count(calls); i++) vt_free(tb[i].ans); vt_free(calls); calls = -1; return true; }
B(t_calls) { if (calls < 0) return false; return unify(A[0], MKINT(calls)); }
/* ---- tables of variants ---- */
B(v_new) { return unify(A[0], MKINT(vt_new())); }
B(v_free) { vt_free(N(0)); return true; }
B(v_add) { bool nw; int k = vt_find(N(0), A[1], true, &nw); return unify(A[2], MKINT(k)) && unify(A[3], MKINT(nw)); }	/* (Table, Term, Index, New) */
B(v_find) { bool nw; int k = vt_find(N(0), A[1], false, &nw); return k >= 0 && unify(A[2], MKINT(k)); }
B(v_count) { return unify(A[1], MKINT(vt_count(N(0)))); }
B(v_set) { Record **v = vt_val(N(0), N(1)); if (!v) return false; Record *r = record(A[2], false); free(*v); *v = r; return true; }
B(v_get) { Record **v = vt_val(N(0), N(1)); return v && *v && unify(A[2], instantiate(*v)); }
static int v_term(Word *A, Word *st)	/* '$vt_term'(Table, Index, Term): all terms, also those added meanwhile */
{
    Int t = N(0); Word i = ARG(1); if (!is_var(i)) { Record *r = vt_term(t, IVAL(i)); return r && unify(A[2], instantiate(r)); }
    for (Int k = *st;; k++) {
	Record *r = vt_term(t, k); if (!r) return 0;
	Word **tr = M.TR, *h = M.H;
	if (unify(A[2], instantiate(r)) && unify(i, MKINT(k))) { *st = k + 1; return k + 1 < vt_count(t) ? 2 : 1; }
	undo(tr); M.H = h;
    }
}
void init_table(void)
{
    static const struct { const char *n; int a; CFun f; } d[] = {
	{"$tbl_call",3,t_call},{"$tbl_start",2,t_start},{"$tbl_changed",1,t_changed},{"$tbl_add",2,t_add},{"$tbl_ans",2,t_ans},{"$tbl_end",4,t_end},{"$tbl_abort",2,t_abort},{"$tbl_done",1,t_done},{"$tbl_reset",0,t_reset},{"$tbl_calls",1,t_calls},
	{"$vt_new",1,v_new},{"$vt_free",1,v_free},{"$vt_add",4,v_add},{"$vt_find",3,v_find},{"$vt_count",2,v_count},{"$vt_set",3,v_set},{"$vt_get",3,v_get} };
    for (size_t i = 0; i < sizeof d / sizeof *d; i++) defdet(d[i].n, d[i].a, d[i].f);
    defnd("$vt_term", 3, v_term);
}
