/* clause -> WAM code.
   Variable that lives over a call or a branch is permanent (Y), others are in X register. */
#include "tp.h"
/* here variables are marked by number. there is no attributed variable (compile_clause copies the clause) */
#undef DEREF
#define DEREF(w) do { while (TAG(w) == REF) { Word v_ = *(Word *)(w); if (v_ == (w)) break; (w) = v_; } } while (0)
static inline Word deref_(Word w) { DEREF(w); return w; }
#define deref deref_
typedef struct { Word *cell; int chunk, y, reg, left, total, prefer, init; bool perm, seen; } Var;
static Var *vs; static int nv, capv;
static Word *cb; static size_t nc, capc;
static int chunk, depth, construct, nlev, lev0, ny; static bool called, needlev, env, anycall, anylast;
static int *regs, nregs, maxreg, lim;
enum { FREE = -1, RES = -2 };

static int run, ar_; static bool pfx, npfx;	/* run: number of one-word instructions just before nc */
static void out(Word w) { if (nc == capc) cb = realloc(cb, (capc = capc ? capc * 2 : 1024) * 8); cb[nc++] = w; run = 0; }

#define O_(i) (cb[nc - (i)] & 0xffff)
#define a_(i) ((unsigned)(cb[nc - (i)] >> 16) & 0xffff)
/* instructions that do not bind and do not write to argument registers.
   when a clause begins with them, choice point is made after them (TRY_) or never (cut) */
static bool pure(int o, int a, int b, int c)
{
    if (o == GET_CONST || o == GET_XVAL || (o >= T_VAR && o <= CI_NE)) return true;
    if (o == PUT_CONST) return a >= ar_;
    if (o == A_ADDI || o == A_OP1) return b >= ar_;
    if ((o >= A_ADD && o <= A_OP2) || o == ARG_) return c >= ar_;
    return false;
}
static bool dirty;	/* binding may have been done and not told to attributed variables */
static void end_prefix(void) { if (pfx) { pfx = false; if (npfx) { out(OP(TRY_, 0, 0, 0)); run = 0; } } }
static void ins(int o, int a, int b, int c)
{
    if ((o >= GET_XVAL && o <= GET_BOX && o != GET_YVAR) || o == BCALL || o == ARG_U) dirty = true;
    if (pfx) { if (pure(o, a, b, c)) npfx = true; else if (o == CUT_NECK) pfx = false; else end_prefix(); }
#define F1(x, y) (o == y && run >= 1 && O_(1) == x)
#define F2(x, y, z) (o == z && run >= 2 && O_(2) == x && O_(1) == y)
#define LISTOP(x, y, z, n) if (F2(x, y, z)) { Word w = OP(n, a_(2), a_(1), a); nc -= 2; run -= 2; int r = run; out(w); run = r + 1; return; }
    LISTOP(GET_LIST, U_XVAR, U_XVAR, GL_XX) LISTOP(GET_LIST, U_XVAL, U_XVAR, GL_VX) LISTOP(GET_LIST, U_YVAR, U_YVAR, GL_YY)
    LISTOP(GET_LIST, U_XVAR, U_YVAR, GL_XY) LISTOP(GET_LIST, U_YVAR, U_XVAR, GL_YX)
    if (o == U_XVAR && run >= 2 && O_(2) == GET_LIST && O_(1) == U_VOID && a_(1) == 1) { Word w = OP(GL_0X, a_(2), a, 0); nc -= 2; run -= 2; int r = run; out(w); run = r + 1; return; }
    LISTOP(PUT_LIST, S_XVAL, S_XVAL, PL_VV) LISTOP(PUT_LIST, S_XVAL, S_XVAR, PL_VX)
#define PAIR(x, n) if (F1(x, x) && !(run >= 2 && (O_(2) == GET_LIST || O_(2) == PUT_LIST))) { Word w = OP(n, a_(1), a, 0); nc--; run--; int r = run; out(w); run = r + 1; return; }
    PAIR(U_XVAR, U_XVAR2) PAIR(U_XVAL, U_XVAL2) PAIR(S_XVAL, S_XVAL2)
#define PAIR4(x, n) if (F1(x, x)) { unsigned p = a_(1), q = cb[nc - 1] >> 32 & 0xffff; if (p < 4096 && q < 4096 && a < 4096 && b < 4096) { nc--; run--; int r = run; out(OP4(n, p, q, a, b)); run = r + 1; return; } }
    PAIR4(MOVE, MOVE2) PAIR4(PUT_YVAL, PUT_YVAL2) PAIR4(GET_YVAR, GET_YVAR2)
    int r = run; out(OP(o, a, b, c)); run = r + 1;
}
static void unmark(void) { for (int i = 0; i < nv; i++) *vs[i].cell = MK(vs[i].cell, REF); nv = 0; }
#define V(w) (&vs[(w) >> 3])

/* ---- analysis ---- */
static void scan(Word t)
{
    for (;;) {
	DEREF(t); Word *p = PTR(t); int n;
	switch (TAG(t)) {
	case REF: {
	    if (nv == capv) vs = realloc(vs, (capv = capv ? capv * 2 : 256) * sizeof *vs);
	    vs[nv] = (Var){ p, chunk, -1, -1, 1, 1, -1, depth ? construct : 0, false, false };
	    *p = (Word)nv++ << 3 | MRK; return; }
	case MRK: { Var *v = V(t); v->left++; v->total++; if (v->chunk != chunk) v->perm = true; return; }
	case LST: n = 2; break;
	case STR: n = FARITY(*p++); break;
	default: return;
	}
	for (; n > 1; n--) scan(*p++);
	t = *p;
    }
}
#define OCCURS (fl_occurs && fl_src)	/* in user's programs */
enum { G_CONJ, G_DISJ, G_ITE, G_SOFT, G_NOT, G_TRUE, G_CUT, G_FAIL, G_UNIFY, G_TEST, G_CMP, G_IS, G_ARG, G_BUILTIN, G_CALL, G_CALLV };
static struct { const char *n; int ar, op; Word f; } tests[] = {
    {"var",1,T_VAR,0},{"nonvar",1,T_NONVAR,0},{"atom",1,T_ATOM,0},{"integer",1,T_INTEGER,0},{"atomic",1,T_ATOMIC,0},{"compound",1,T_COMPOUND,0},
    {"number",1,T_NUMBER,0},{"callable",1,T_CALLABLE,0},{"float",1,T_FLOAT,0},{"==",2,T_EQ,0},{"\\==",2,T_NEQ,0},
    {"<",2,C_LT,0},{">",2,C_GT,0},{"=<",2,C_LE,0},{">=",2,C_GE,0},{"=:=",2,C_EQ,0},{"=\\=",2,C_NE,0} };
static bool arith_ok(Word t)
{
    for (;;) {
	DEREF(t);
	switch (TAG(t)) {
	case MRK: case REF: case INT: return true;
	case BOX: return HKIND(*PTR(t)) != K_STG;
	case STR: { Word *p = PTR(t); int n = FARITY(*p); if (n > 2 || arith_op(FNAME(*p), n) < 0) return false; if (n == 2 && !arith_ok(p[1])) return false; t = p[n]; break; }
	default: return false;
	}
    }
}
static int classify(Word g, int *op)
{
    if (TAG(g) == REF || TAG(g) == MRK) return G_CALLV;
    if (TAG(g) == ATM) {
	if (g == ATOM(true)) return G_TRUE;
	if (g == ATOM(cut)) return G_CUT;
	if (g == ATOM(fail) || g == ATOM(false)) return G_FAIL;
    }
    Word f = TAG(g) == ATM ? functor(g, 0) : TAG(g) == LST ? F_dot : *PTR(g);
    if (TAG(g) == STR) {
	Word *p = PTR(g);
	if (f == F_comma) return G_CONJ;
	if (f == F_arrow) return G_ITE;
	if (f == F_soft) return G_SOFT;
	if (f == F_not) return G_NOT;
	if (f == F_semi) {
	    Word c = deref(p[1]);
	    if (TAG(c) == STR && *PTR(c) == F_arrow) return G_ITE;
	    if (TAG(c) == STR && *PTR(c) == F_soft) return G_SOFT;
	    return G_DISJ;
	}
	if (f == F_eq) return OCCURS ? G_BUILTIN : G_UNIFY;
	if (f == F_is && arith_ok(p[2])) return G_IS;
	static Word f_arg; if (!f_arg) f_arg = functor(atom_s("arg"), 3);
	if (f == f_arg) return G_ARG;
	for (size_t i = 0; i < sizeof tests / sizeof *tests; i++) {
	    if (!tests[i].f) tests[i].f = functor(atom_s(tests[i].n), tests[i].ar);
	    if (tests[i].f == f) {
		*op = tests[i].op; if (tests[i].op < C_LT) return G_TEST;
		if (arith_ok(p[1]) && arith_ok(p[2])) return G_CMP;
		break;
	    }
	}
    }
    Pred *q = get_pred(f);
    return q->builtin && q->kind == P_CDET ? G_BUILTIN : G_CALL;
}
static void ite_parts(Word g, Word *c, Word *t, Word *e)
{
    Word *p = PTR(g);
    if (*p == F_semi) { *e = deref(p[2]); p = PTR(deref(p[1])); } else *e = ATOM(fail);
    *c = deref(p[1]); *t = deref(p[2]);
}
static bool simple(Word c)	/* only tests: no choice point is needed */
{
    DEREF(c); int op, k = classify(c, &op);
    if (k == G_CONJ) return simple(PTR(c)[1]) && simple(PTR(c)[2]);
    return k == G_TEST || k == G_CMP || k == G_TRUE;
}
static void ana(Word g, bool last, bool local);
static void branch(Word g, bool last, bool local) { chunk++; ana(g, last, local); chunk++; }
static void ana(Word g, bool last, bool local)	/* local: inside of condition, cut is local */
{
    int op;
    for (;;) {
	DEREF(g); int k = classify(g, &op); Word *p = PTR(g), c, t, e;
	switch (k) {
	case G_CONJ: ana(p[1], false, local); g = p[2]; continue;
	case G_TRUE: case G_FAIL: return;
	case G_CUT: if (!local && called) needlev = true; return;
	case G_DISJ: case G_ITE: case G_SOFT: case G_NOT:
	    if (!depth) construct++;
	    depth++;
	    if (k == G_DISJ) { nlev++; branch(p[1], last, local); branch(p[2], last, local); }
	    else if (k == G_NOT) { if (!simple(p[1])) nlev++; branch(p[1], false, true); }
	    else { ite_parts(g, &c, &t, &e); if (k == G_SOFT || !simple(c)) nlev++; branch(c, false, true); branch(t, last, local); branch(e, last, local); }
	    depth--; return;
	case G_CALL: case G_CALLV: {
	    if (k == G_CALLV) scan(g);
	    else if (TAG(g) != ATM) {
		int n = TAG(g) == LST ? 2 : FARITY(*p); if (TAG(g) == STR) p++;
		if (n > lim) lim = n;
		for (int i = 0; i < n; i++) { scan(p[i]); Word a = deref(p[i]); if (TAG(a) == MRK && V(a)->prefer < 0) V(a)->prefer = i; }
	    }
	    if (!last) anycall = true; else anylast = true;
	    called = true; chunk++; return; }
	case G_BUILTIN: if (TAG(g) == STR && (int)FARITY(*p) > lim) lim = FARITY(*p); /* fall through */
	default: if (TAG(g) != ATM) scan(g); return;
	}
    }
}
/* ---- registers ---- */
static int newreg(int prefer)
{
    if (prefer >= 0 && prefer < nregs && regs[prefer] == FREE) { regs[prefer] = RES; if (prefer >= maxreg) maxreg = prefer + 1; return prefer; }
    for (int r = lim;; r++) {
	if (r >= nregs) { int n = r * 2 + 256; regs = realloc(regs, n * sizeof(int)); while (nregs < n) regs[nregs++] = FREE; }
	if (r > 65000) { unmark(); rep_err("max_clause_registers"); }
	if (regs[r] == FREE) { regs[r] = RES; if (r >= maxreg) maxreg = r + 1; return r; }
    }
}
static void done(int r) { if (regs[r] == RES || (regs[r] >= 0 && vs[regs[r]].left <= 0)) regs[r] = FREE; }
static void clear_regs(void) { for (int i = 0; i < maxreg; i++) regs[i] = FREE; }
static void own(Var *v, int r) { v->reg = r; regs[r] = v->left > 0 ? (int)(v - vs) : FREE; }
static void outbox(Word w) { Word *p = PTR(w); for (unsigned i = 0; i <= HSIZE(*p); i++) out(p[i]); }
static int valreg(Var *v)	/* value of seen variable in register */
{ v->left--; if (!v->perm) return v->reg; int r = newreg(-1); ins(PUT_YVAL, v->y, r, 0); return r; }

/* ---- build ---- */
static void build(int r, Word t);
static void load_into(int r, Word a)
{
    DEREF(a);
    switch (TAG(a)) {
    case MRK: { Var *v = V(a);
	if (v->seen) {
	    v->left--;
	    if (v->perm) ins(PUT_YVAL, v->y, r, 0); else { if (v->reg != r) ins(MOVE, v->reg, r, 0); if (v->reg != r) done(v->reg); }
	} else {
	    v->seen = true; v->left--;
	    if (v->perm) ins(PUT_YVAR, v->y, r, 0); else { ins(PUT_XVAR, r, 0, 0); if (v->left) own(v, r); }
	}
	return; }
    case ATM: case INT: ins(PUT_CONST, r, 0, 0); out(a); return;
    case BOX: ins(PUT_BOX, r, 0, 0); outbox(a); return;
    default: build(r, a);
    }
}
static int load(Word a, int prefer)
{ DEREF(a); if (TAG(a) == MRK && V(a)->seen) return valreg(V(a)); int r = newreg(prefer); load_into(r, a); return r; }
static bool nested(Word a) { return TAG(a) == LST || TAG(a) == STR || TAG(a) == BOX; }
static void setarg(Word a, int tmp, int *nvoid)
{
    if (*nvoid && !(TAG(a) == MRK && V(a)->total == 1)) { ins(S_VOID, *nvoid, 0, 0); *nvoid = 0; }
    if (tmp >= 0) { ins(S_XVAL, tmp, 0, 0); done(tmp); return; }
    if (TAG(a) != MRK) { ins(S_CONST, 0, 0, 0); out(a); return; }
    Var *v = V(a);
    if (v->total == 1) { ++*nvoid; v->seen = true; v->left = 0; return; }
    v->left--;
    if (v->seen) { if (v->perm) ins(S_YVAL, v->y, 0, 0); else { ins(S_XVAL, v->reg, 0, 0); done(v->reg); } return; }
    v->seen = true;
    if (v->perm) ins(S_YVAR, v->y, 0, 0); else { int r = newreg(v->prefer); ins(S_XVAR, r, 0, 0); own(v, r); }
}
#define SEG 16
static void build(int r, Word t)
{
    int nvoid = 0;
    if (TAG(t) == STR) {
	Word *p = PTR(t); int n = FARITY(*p), sm[16], *tmp = n > 16 ? malloc(n * sizeof(int)) : sm;
	for (int i = 0; i < n; i++) { Word a = deref(p[i + 1]); tmp[i] = nested(a) ? load(a, -1) : -1; }
	ins(PUT_STRUCT, r, 0, 0); out(*p);
	for (int i = 0; i < n; i++) setarg(deref(p[i + 1]), tmp[i], &nvoid);
	if (nvoid) ins(S_VOID, nvoid, 0, 0);
	if (tmp != sm) free(tmp);
	return;
    }
    /* list: from the end, SEG elements at once */
    Word *el = NULL; int n = 0, cap = 0;
    while (TAG(t) == LST) { if (n == cap) el = realloc(el, (cap = cap * 2 + 16) * 8); el[n++] = PTR(t)[0]; t = deref(PTR(t)[1]); }
    int tail = nested(t) ? load(t, -1) : -1, tmp[SEG];
    for (int s = (n - 1) / SEG * SEG; s >= 0; s -= SEG) {
	int e = s + SEG < n ? s + SEG : n;
	for (int i = s; i < e; i++) { Word a = deref(el[i]); tmp[i - s] = nested(a) ? load(a, -1) : -1; }
	int d = s ? newreg(-1) : r;
	ins(PUT_LIST, d, 0, 0);
	for (int i = s; i < e; i++) {
	    setarg(deref(el[i]), tmp[i - s], &nvoid);
	    if (i + 1 < e) { if (nvoid) ins(S_VOID, nvoid, 0, 0); nvoid = 0; ins(S_LIST, 0, 0, 0); }
	}
	setarg(t, tail, &nvoid); if (nvoid) ins(S_VOID, nvoid, 0, 0); nvoid = 0;
	tail = d;
    }
    free(el);
}
/* ---- unify register with term ---- */
static void get(int r, Word t)
{
    for (;;) {
	DEREF(t);
	switch (TAG(t)) {
	case MRK: { Var *v = V(t); v->left--;
	    if (v->seen) {
		if (v->perm) ins(GET_YVAL, v->y, r, 0); else { ins(GET_XVAL, v->reg, r, 0); done(v->reg); }
		done(r); return;
	    }
	    v->seen = true;
	    if (v->perm) { ins(GET_YVAR, v->y, r, 0); done(r); }
	    else if (v->left <= 0) done(r);
	    else if (regs[r] == RES) own(v, r);
	    else { int q = newreg(v->prefer); ins(MOVE, r, q, 0); own(v, q); done(r); }
	    return; }
	case ATM: case INT: ins(GET_CONST, r, 0, 0); out(t); done(r); return;
	case BOX: ins(GET_BOX, r, 0, 0); outbox(t); done(r); return;
	}
	Word *p = PTR(t); int n, nq = 0, nvoid = 0;
	if (TAG(t) == LST) { ins(GET_LIST, r, 0, 0); n = 2; } else { ins(GET_STRUCT, r, 0, 0); out(*p); n = FARITY(*p++); }
	done(r);
	int sm[8], *q = n > 8 ? malloc(n * sizeof(int)) : sm; Word sw[8], *w = n > 8 ? malloc(n * 8) : sw;
	for (int i = 0; i < n; i++) {
	    Word a = deref(p[i]); Var *v = V(a);
	    if (nvoid && !(TAG(a) == MRK && v->total == 1)) { ins(U_VOID, nvoid, 0, 0); nvoid = 0; }
	    if (TAG(a) == MRK) {
		if (v->total == 1) { nvoid++; v->left = 0; v->seen = true; continue; }
		v->left--;
		if (v->seen) { if (v->perm) ins(U_YVAL, v->y, 0, 0); else { ins(U_XVAL, v->reg, 0, 0); done(v->reg); } }
		else { v->seen = true; if (v->perm) ins(U_YVAR, v->y, 0, 0); else { int x = newreg(v->prefer); ins(U_XVAR, x, 0, 0); own(v, x); } }
	    } else if (TAG(a) == ATM || TAG(a) == INT) { ins(U_CONST, 0, 0, 0); out(a); }
	    else { int x = newreg(-1); ins(U_XVAR, x, 0, 0); q[nq] = x; w[nq++] = a; }
	}
	if (nvoid) ins(U_VOID, nvoid, 0, 0);
	int lastr = -1; Word lastt = 0;
	if (nq) { lastr = q[nq - 1]; lastt = w[nq - 1]; }
	for (int i = 0; i + 1 < nq; i++) get(q[i], w[i]);
	if (q != sm) { free(q); free(w); }
	if (!nq) return;
	r = lastr; t = lastt;
    }
}
/* ---- arithmetic ---- */
static int arith(Word t, int prefer)
{
    DEREF(t);
    if (TAG(t) != STR) return load(t, prefer);
    Word *p = PTR(t); int n = FARITY(*p), op = arith_op(FNAME(*p), n);
    if (n == 1) { int a = arith(p[1], -1); done(a); int d = newreg(prefer); ins(A_OP1, a, d, op); return d; }
    Word y = deref(p[2]);
    if (TAG(y) == INT && op <= AR_SUB && IVAL(y) > -(1L << 40) && IVAL(y) < 1L << 40) {
	int a = arith(p[1], -1); done(a); int d = newreg(prefer);
	ins(A_ADDI, a, d, 0); out(MKINT(op == AR_ADD ? IVAL(y) : -IVAL(y))); return d;
    }
    int a = arith(p[1], -1), b = arith(y, -1); done(a); done(b); int d = newreg(prefer);
    if (op <= AR_MUL) ins(A_ADD + op, a, b, d); else { ins(A_OP2, a, b, d); out(op); }
    return d;
}
/* ---- goals ---- */
/* bitmap of Y that are used after this point, for gc */
static int live(void)
{
    int k = 0; size_t s = nc;
    for (int i = 0; i < nv; i++) if (vs[i].perm && vs[i].seen && vs[i].left > 0) { int y = vs[i].y - EH; while (k <= y / 64) { out(0); k++; } cb[s + y / 64] |= (Word)1 << (y & 63); }
    out(k); return k;
}
/* before a goal that does not go through entry of predicate: run goals of attributed variables.
   registers in use and Y in use follow the instruction */
static void saved(int o, int d)	/* d: one more register, -1 = none */
{
    size_t at = nc; int n = 0; out(0); if (d >= 0) { out(d); n++; }
    for (int r = 0; r < maxreg; r++) if (regs[r] >= 0 && vs[regs[r]].left > 0 && vs[regs[r]].reg == r) { out(r); n++; }
    live(); cb[at] = OP(o, nc - at - 1, n, env);
}
static void wake(void) { if (dirty) { saved(WAKE_, -1); dirty = false; } }
static size_t label(void) { out(0); return nc - 1; }
static void patch(size_t l) { cb[l] = nc - l; run = 0; }
static void patch_else(size_t l) { live(); patch(l); }	/* alternative of choice point. code before it never comes here */
typedef struct { size_t l[256]; int n; } Labels;
static void test(Word g, int k, int op, Labels *ls)
{
    Word *p = PTR(g);
    if (k == G_TEST) {
	if (op < T_EQ) { int a = load(p[1], -1); ins(op, a, 0, 0); done(a); }
	else { int a = load(p[1], -1), b = load(p[2], -1); ins(op, a, b, 0); done(a); done(b); }
    } else {
	Word y = deref(p[2]);
	if (TAG(y) == INT) {
	    int a = arith(p[1], -1); ins(op - C_LT + CI_LT, a, 0, 0); done(a);
	    size_t l = label(); out(y); if (ls) ls->l[ls->n++] = l; return;
	}
	int a = arith(p[1], -1), b = arith(y, -1); ins(op, a, b, 0); done(a); done(b);
    }
    size_t l = label(); if (ls) ls->l[ls->n++] = l;
}
static int count_tests(Word c)
{ int op; DEREF(c); return classify(c, &op) == G_CONJ ? count_tests(PTR(c)[1]) + count_tests(PTR(c)[2]) : 1; }
static void cond(Word c, Labels *ls)
{
    int op; DEREF(c); int k = classify(c, &op);
    if (k == G_CONJ) { cond(PTR(c)[1], ls); cond(PTR(c)[2], ls); } else if (k != G_TRUE) test(c, k, op, ls);
}
static void finish(void) { ins(env ? D_PROCEED : PROCEED, 0, 0, 0); }
static void assign(Var *v, int r)	/* first occurrence of v = value in r */
{
    v->seen = true;
    if (v->perm) { ins(GET_YVAR, v->y, r, 0); done(r); }
    else if (v->left <= 0) done(r);
    else if (regs[r] == RES) own(v, r);
    else { int q = newreg(v->prefer); ins(MOVE, r, q, 0); own(v, q); done(r); }
}
static void put_args(Word *p, int n)
{
    for (int i = 0; i < n; i++) {
	Word a = deref(p[i]);
	if (TAG(a) == MRK && V(a)->seen && !V(a)->perm && V(a)->reg == i) { V(a)->left--; continue; }
	int o = regs[i];
	if (o >= 0 && vs[o].left > 0) { regs[i] = RES; int t = newreg(-1); ins(MOVE, i, t, 0); own(&vs[o], t); }
	regs[i] = RES; if (i >= maxreg) maxreg = i + 1;
	load_into(i, a);
    }
}
static void body(Word g, bool last, int cuty)
{
    int op;
    for (;;) {
	DEREF(g); int k = classify(g, &op); Word *p = PTR(g), c, t, e; size_t l1, l2; int y; bool d;
	if (k != G_CONJ && k != G_TRUE && k != G_FAIL && k < G_CALL) wake();
	if (k >= G_DISJ && k <= G_NOT && !depth) {
	    end_prefix();
	    construct++;
	    for (int i = 0; i < nv; i++) if (vs[i].perm && vs[i].init == construct && !vs[i].seen) { vs[i].seen = true; ins(INIT_Y, vs[i].y, 0, 0); }
	    clear_regs();
	}
	switch (k) {
	case G_CONJ: body(p[1], false, cuty); g = p[2]; continue;
	case G_TRUE: break;
	case G_FAIL: ins(FAIL_, 0, 0, 0); return;
	case G_CUT:
	    if (cuty >= 0) ins(CUT_Y, cuty, 0, 0); else if (called) ins(CUT_Y, lev0, 0, 0); else ins(CUT_NECK, 0, 0, 0);
	    break;
	case G_DISJ:
	    depth++; y = nlev++; ins(TRY_ELSE, y, 0, 0); l1 = label();
	    body(p[1], last, cuty); clear_regs(); l2 = 0; if (!last) { ins(JUMP, 0, 0, 0); l2 = label(); }
	    d = dirty; dirty = false; patch_else(l1); body(p[2], last, cuty); clear_regs(); if (l2) patch(l2);
	    dirty |= d;
	    depth--; return;
	case G_ITE: case G_SOFT:
	    depth++; ite_parts(g, &c, &t, &e);
	    if (k == G_ITE && simple(c) && count_tests(c) < 256) {
		Labels ls = { .n = 0 }; cond(c, &ls); clear_regs();
		body(t, last, cuty); clear_regs(); l2 = 0; if (!last) { ins(JUMP, 0, 0, 0); l2 = label(); }
		while (ls.n) patch(ls.l[--ls.n]);
	    } else {
		y = nlev++; ins(TRY_ELSE, y, 0, 0); l1 = label();
		body(c, false, y); wake(); ins(k == G_SOFT ? SOFTCUT : CUT_Y, y, 0, 0); clear_regs();
		body(t, last, cuty); clear_regs(); l2 = 0; if (!last) { ins(JUMP, 0, 0, 0); l2 = label(); }
		patch_else(l1);
	    }
	    d = dirty; dirty = false; body(e, last, cuty); clear_regs(); if (l2) patch(l2);
	    dirty |= d;
	    depth--; return;
	case G_NOT:
	    depth++; c = deref(p[1]);
	    if (simple(c) && count_tests(c) < 256) { Labels ls = { .n = 0 }; cond(c, &ls); ins(FAIL_, 0, 0, 0); while (ls.n) patch(ls.l[--ls.n]); }
	    else { y = nlev++; ins(TRY_ELSE, y, 0, 0); l1 = label(); body(c, false, y); wake(); ins(CUT_Y, y, 0, 0); ins(FAIL_, 0, 0, 0); patch_else(l1); dirty = false; }
	    clear_regs(); depth--; break;
	case G_UNIFY: {
	    Word a = deref(p[1]), b = deref(p[2]);
	    if (TAG(a) != MRK || (V(a)->seen && TAG(b) == MRK && !V(b)->seen)) { Word x = a; a = b; b = x; }
	    if (TAG(a) == MRK && !V(a)->seen) {
		Var *v = V(a);
		if (a == b) { v->left -= 2; if (v->left > 0 || v->perm) { int r = newreg(v->prefer); ins(PUT_XVAR, r, 0, 0); assign(v, r); } break; }
		int r = load(b, v->prefer); v->left--;
		if (!v->seen) assign(v, r);
		else if (v->perm) { ins(GET_YVAL, v->y, r, 0); done(r); }
		else { ins(GET_XVAL, v->reg, r, 0); done(v->reg); done(r); }
	    } else { int r = load(a, -1); get(r, b); }
	    break; }
	case G_TEST: case G_CMP: test(g, k, op, NULL); break;
	case G_IS: {
	    Word a = deref(p[1]), x = deref(p[2]); int pr = TAG(a) == MRK && !V(a)->seen ? V(a)->prefer : -1, r;
	    if (TAG(x) == STR) r = arith(x, pr);
	    else { int q = load(x, -1); done(q); r = newreg(pr); ins(A_OP1, q, r, AR1_EVAL - 1); }
	    get(r, a); break; }
	case G_ARG: {	/* the word after it is for the case which needs the real arg/3 */
	    int a = load(p[1], -1), b = load(p[2], -1); Word x = deref(p[3]);
	    if (TAG(x) == MRK && !V(x)->seen) {
		Var *v = V(x); done(a); done(b); int r = newreg(v->prefer);
		ins(ARG_, a, b, r); saved(NOP_, r); v->left--; assign(v, r);
	    } else { int r = load(x, -1); done(a); done(b); done(r); ins(ARG_U, a, b, r); saved(NOP_, -1); }
	    break; }
	case G_BUILTIN: {
	    int n = 0; Word f = TAG(g) == ATM ? functor(g, 0) : TAG(g) == LST ? F_dot : *p;
	    if (TAG(g) == STR) put_args(p + 1, n = FARITY(f)); else if (TAG(g) == LST) put_args(p, n = 2);
	    ins(BCALL, 0, 0, 0); out((Word)get_pred(f));
	    for (int i = 0; i < n; i++) done(i);
	    break; }
	case G_CALL: case G_CALLV: {
	    Word f;
	    if (k == G_CALLV) { put_args(&g, 1); f = F_call1; }
	    else if (TAG(g) == ATM) f = functor(g, 0);
	    else if (TAG(g) == LST) { put_args(p, 2); f = F_dot; }
	    else { f = *p; put_args(p + 1, FARITY(f)); }
	    called = true;
	    { ins(last ? env ? D_EXEC : EXEC : CALL, 0, 0, 0); size_t at = nc - 1; out((Word)get_pred(f)); if (!last) { int k = live(); cb[at] |= (Word)k << 16; } }
	    dirty = false; clear_regs(); if (last) return; break; }
	}
	if (last) finish();
	return;
    }
}
void check_body(Word b, Word whole)
{
    for (;;) {
	DEREF(b);
	if (is_var(b)) return;
	if (!is_callable(b)) type_err("callable", whole);
	Word *p = PTR(b);
	if (TAG(b) == STR && (*p == F_comma || *p == F_semi || *p == F_arrow || *p == F_soft)) { check_body(p[1], whole); b = p[2]; }
	else if (TAG(b) == STR && *p == F_not && 0) b = p[1];
	else return;
    }
}
int fl_src;
/* flag occurs_check: a variable that is found again in the head gets a new name, and is unified by =/2 at the beginning of the body */
static Word *lin_v; static int lin_n, lin_c; static Word lin_g;
static Word lin(Word t)
{
    check_c(); DEREF(t);
    if (is_var(t)) {
	for (int i = 0; i < lin_n; i++) if (lin_v[i] == t) { Word v = mkvar(), e = mkstr(F_eq, v, t); lin_g = lin_g ? mkstr(F_comma, lin_g, e) : e; return v; }
	if (lin_n == lin_c) lin_v = realloc(lin_v, (lin_c = lin_c * 2 + 32) * sizeof *lin_v); lin_v[lin_n++] = t; return t;
    }
    if (TAG(t) == LST) { Word h = lin(PTR(t)[0]), r = lin(PTR(t)[1]); return mkcons(h, r); }
    if (TAG(t) != STR) return t;
    int n = FARITY(*PTR(t)); Word f = *PTR(t); need(n + 1); Word *p = M.H; M.H += n + 1; p[0] = f;
    for (int i = 1; i <= n; i++) p[i] = MK(p + i, REF);
    for (int i = 1; i <= n; i++) p[i] = lin(PTR(t)[i]);
    return MK(p, STR);
}
Clause *compile_clause(Word head, Word bd, bool dyn, Word mod, Word sbody)
{
    if (dyn || fl_src) bd = trace_body(bd, mod);
    bd = expand_body(bd, mod);
    if (M.anyatt) { Word t = copy_term(mkstr(F_neck, mkstr(F_neck, head, bd), sbody), false), u = deref(PTR(t)[1]); head = PTR(u)[1]; bd = PTR(u)[2]; sbody = PTR(t)[2]; }	/* all together: they share variables */
    DEREF(head); DEREF(bd);
    int ar = is_atom(head) ? 0 : TAG(head) == LST ? 2 : FARITY(*PTR(head)); Word *ha = PTR(head) + (TAG(head) == STR);
    check_body(bd, bd);
    Record *src = NULL;
    if (dyn || fl_src) { Word *h = M.H; src = record(mkstr(F_neck, head, sbody), false); M.H = h; if (rec_cyc) { free(src); rep_err("cyclic_term"); } }
    if (OCCURS && ar) { lin_n = 0; lin_g = 0; head = lin(head); ha = PTR(head) + (TAG(head) == STR); if (lin_g) bd = mkstr(F_comma, lin_g, bd); }
    nv = 0; nc = 0; chunk = 0; depth = 0; construct = 0; nlev = 0; lim = ar; maxreg = 0;
    called = needlev = anycall = anylast = false;
    Word key = 0, dkey = 0;
    if (ar) { Word a = deref(ha[0]); key = TAG(a) == STR ? *PTR(a) : TAG(a) == LST ? F_dot : TAG(a) == ATM || TAG(a) == INT ? a : TAG(a) == BOX ? 1 : 0; dkey = TAG(key) == HDR ? deep_key(a) : key ? DK_NONE : 0; }
    if (ar) for (int i = 0; i < ar; i++) scan(ha[i]);
    ana(bd, true, false);
    if (lim < 1) lim = 1;
    ny = 0; for (int i = 0; i < nv; i++) if (vs[i].perm) vs[i].y = EH + ny++;
    lev0 = EH + ny; if (needlev) ny++;
    int ltotal = nlev; nlev = EH + ny; ny += ltotal;
    env = ny > 0 || anycall;
    chunk = construct = 0; called = false; clear_regs(); newreg(-1); for (int i = 0; i < nregs; i++) regs[i] = FREE;
    for (int i = 0; i < ar; i++) regs[i] = RES;
    maxreg = ar;
    dirty = false; pfx = true; npfx = false; run = 0; ar_ = ar;
    if (env) for (int i = 0; i < ar; i++) { Word a = deref(ha[i]); if (TAG(a) == ATM || TAG(a) == INT) get(i, a); }
    if (env) ins(ALLOC, ny, 0, 0);
    if (needlev) ins(GET_LEVEL, lev0, 0, 0);
    for (int i = 0; i < ar; i++) { Word a = deref(ha[i]); if (TAG(a) == MRK && !V(a)->seen) get(i, a); }
    for (int i = 0; i < ar; i++) { Word a = deref(ha[i]); if (regs[i] == RES) get(i, a); }
    body(bd, true, -1);
    unmark();
    bool guard = nc && (int)(cb[0] & 0xffff) != ALLOC && npfx;
    Clause *c = calloc(1, sizeof(Clause) + nc * 8);
    memcpy(c->code, cb, nc * 8); c->ncode = nc; c->guard = guard; c->key[0] = key; c->key[1] = dkey; c->src = src; c->died = ~0UL;
    return c;
}
