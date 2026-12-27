import re
def load(p):
    global t,path; path=p; t=open(p).read()
def r1(a,b,n=1):
    global t
    assert t.count(a)==n,(t.count(a),a); t=t.replace(a,b)
def save(): open(path,'w').write(t)
load('src/term.c')
# unify
r1("bool unify(Word a, Word b)\n{\n    for (;;) {","#define LONG 1000000\n#define DEEP(p) ((char *)&(p) < M.climit + (CSTACKSZ - (64L << 20)))	/* 64MB of C stack is used */\nstatic bool uni(Word a, Word b)\n{\n    for (unsigned k = 0;; k++) {")
r1("	check_c();\n	for (; n > 1; n--, p++, q++) if (*p != *q && !unify(*p, *q)) return false;\n	a = *p; b = *q;\n    }\n}\n","""	if (__builtin_expect(k == LONG || DEEP(n), 0)) { check_c(); if (give_up(a, b)) return false; k++; }
	for (; n > 1; n--, p++, q++) if (*p != *q && !uni(*p, *q)) return false;
	a = *p; b = *q;
    }
}
bool unify(Word a, Word b) { return uni(a, b) || (__builtin_expect(cyc_found, 0) && !cyc_match(a, b, 0)); }
""")
r1("static bool occurs(Word v, Word t)\n{\n    for (;;) {","static Word ocv; static bool ocf(Word v) { return v != ocv; }\nstatic bool occurs(Word v, Word t)\n{\n    for (unsigned k = 0;; k++) {")
r1("	check_c();\n	for (; n > 1; n--, p++) if (occurs(v, *p)) return true;\n","	if (k == LONG || DEEP(n)) { check_c(); if (is_cyclic(t)) { ocv = v; return !cyc_vars(t, ocf); } k++; }\n	for (; n > 1; n--, p++) if (occurs(v, *p)) return true;\n")
r1("int compare(Word a, Word b)\n{\n    for (;;) {","static int cmp(Word a, Word b)\n{\n    for (unsigned k = 0;; k++) {")
r1("	check_c();\n	for (int n = FARITY(fa); n > 1; n--) { int c = compare(*p++, *q++); if (c) return c; }\n	a = *p; b = *q;\n    }\n}\n","""	if (__builtin_expect(k == LONG || DEEP(fa), 0)) { check_c(); if (give_up(a, b)) return 1; k++; }
	for (int n = FARITY(fa); n > 1; n--) { int c = cmp(*p++, *q++); if (c) return c; }
	a = *p; b = *q;
    }
}
int compare(Word a, Word b) { int c = cmp(a, b); return __builtin_expect(cyc_found, 0) ? cyc_match(a, b, 1) : c; }
""")
# record
r1("    if (o > (size_t)1 << 29) {","    if (o > rlim && !rcyc) {	/* long: is it cyclic? */ jmp_buf *j = rjb; rlim = ~0UL; unmark(); if (j) longjmp(*j, 1); }\n    if (o > (size_t)1 << 29) {")
r1("static size_t ralloc(size_t n)\n","static size_t rlim = ~0UL; static bool rcyc; static jmp_buf *rjb;\nstatic size_t ralloc(size_t n)\n")
r1("static bool ratt;\nstatic void rec","static Word *rcell(size_t i) { return &R->w[i]; }\nstatic bool ratt;\nstatic void rec")
r1("    ralloc(1); rec(0, t); R->root = 0; R->nvars = nrv; unmark();\n","""    jmp_buf jb; rjb = &jb; rlim = 1 << 20; rcyc = false;
    if (setjmp(jb)) {	/* start again */
	R->n = 0; nrv = 0; rjb = NULL; rlim = ~0UL;
	if (is_cyclic(t)) { rcyc = true; ralloc(1); cyc_rec(t, ratt, ralloc, rcell, &R->nvars); R->root = 0; rcyc = false; return R; }
    }
    ralloc(1); rec(0, t); R->root = 0; R->nvars = nrv; unmark(); rjb = NULL;
""")
# vars
r1("static void tv(Word w)\n{\n    for (;;) {","static bool tvf(Word v) { if (!tvatt) setmark(PTR(v), MRK); return true; }\nstatic void tv(Word w)\n{\n    for (unsigned k = 0;; k++) {\n	if (cyc_found) return;")
r1("	for (; n > 1; n--) tv(*p++);","	if (__builtin_expect(k == LONG || DEEP(n), 0)) { if (is_cyclic(w)) { cyc_found = true; return; } k++; }\n	for (; n > 1; n--) tv(*p++);")
r1("    nrv = 0; tv(t); size_t n = nrv; unmark();","    nrv = 0; tv(t); if (cyc_found) { unmark(); cyc_vars(t, tvf); } size_t n = nrv; unmark();")
r1("bool ground(Word w)\n{\n    for (;;) {","static bool grf(Word v) { (void)v; return false; }\nbool ground(Word w)\n{\n    for (unsigned k = 0;; k++) {")
r1("	check_c();\n	for (; n > 1; n--) if (!ground(*p++)) return false;","	if (__builtin_expect(k == LONG || DEEP(n), 0)) { check_c(); if (is_cyclic(w)) return cyc_vars(w, grf); k++; }\n	for (; n > 1; n--) if (!ground(*p++)) return false;")
save()
load('src/tp.h')
r1("bool all_distinct(Word ds, Word *out);","""bool all_distinct(Word ds, Word *out);
#ifndef CSTACK
#define CSTACK (1L << 30)
#endif
#define CSTACKSZ (CSTACK - (1L << 20))
/* cyclic.c */
extern bool cyc_found;
bool is_cyclic(Word t);
bool give_up(Word a, Word b);
int cyc_match(Word a, Word b, int mode);
bool cyc_vars(Word t, bool (*vf)(Word v));
void cyc_rec(Word t, bool att, size_t (*alloc)(size_t), Word *(*cell)(size_t), int *nvars);
Word cyc_factor(Word t);
int vt_new(void); void vt_free(Int i); int vt_find(Int i, Word t, bool add, bool *isnew); int vt_count(Int i);""")
r1("Record *record(Word t, bool att);","Record *record(Word t, bool att);\nRecord *vt_term(Int i, Int k); Record **vt_val(Int i, Int k);")
save()
load('src/main.c'); r1("#ifndef CSTACK\n#define CSTACK (1L << 30)\n#endif\n",""); save()
load('Makefile'); r1("src/match.c","src/match.c src/cyclic.c src/sys.c"); save()
# engine
load('src/engine.c')
r1("	if (fl_unknown) goto fail;\n	SAVE; M.cur = pr; exist_err(","""	if (p_undef && !fl_iso && !(pr->mod && pr->mod == p_undef->mod)) {	/* '$undef'(Module, Goal): load library */
	    int k = pr->arity; Word f = pr->base ? pr->base->fun : pr->fun;
	    if (!k) g = FNAME(f); else { if (f == F_dot) g = MK(H, LST); else { g = MK(H, STR); *H++ = f; } for (int i = 0; i < k; i++) *H++ = X[i]; }
	    X[0] = pr->mod ? pr->mod : ATOM(user); X[1] = g; pr = p_undef; goto enter;
	}
	if (fl_unknown) goto fail;
	SAVE; M.cur = pr; exist_err(""")
r1("CUT_NECK: gn = NULL; if (M.B != M.B0) { M.B = M.B0;","CUT_NECK: gn = NULL; if (M.B != M.B0) { CLEAN(M.B0); M.B = M.B0;")
r1("if (M.B != b) { M.B = b; M.HB = b->h; } NEXT; }\nTRY_ELSE","if (M.B != b) { CLEAN(b); M.B = b; M.HB = b->h; } NEXT; }\nTRY_ELSE")
r1("	    if (g == ATOM(cut) && cut) { M.B =","	    if (g == ATOM(cut) && cut) { CLEAN((Choice *)(M.cstack + IVAL(cut))); M.B =")
r1("static int run(Pred *start)\n","""/* setup_call_cleanup: '$scc'(R) leaves a choice point. when it is cut or left by an exception its goal is kept in pend and run later */
static Pred *p_scc, *p_pend, *p_undef; Record **pend; int npend; static int cappend;
void set_undef(void) { p_undef = get_pred(functor(atom_s("$undef"), 2)); }
void scc_on(void) { p_scc = get_pred(functor(atom_s("$scc"), 1)); p_pend = get_pred(functor(atom_s("$pending"), 0)); }
static void clean(Choice *to)
{
    for (Choice *b = M.B; b > to; b = b->prev) if (b->pred == p_scc && b->kind == C_CLAUSE) {
	if (npend == cappend) pend = realloc(pend, (cappend = cappend * 2 + 16) * sizeof *pend);
	pend[npend++] = record(b->a[0], true);
    }
    if (npend) M.hlim = M.heap;
}
#define CLEAN(to) do { if (__builtin_expect(p_scc != NULL, 0)) clean(to); } while (0)
static int run(Pred *start)
""")
r1("	if (M.sig) {","""	if (npend) { M.hlim = M.nwk ? M.heap + 1 : M.hreal; CP = resume_goal(&E, pr, CP); pr = p_pend; goto enter; }
	if (M.sig) {""")
r1("fail:\n    if (gn) {","fail:\n    if (__builtin_expect(npend, 0)) { gn = NULL; M.nwk = 0; M.hlim = M.hreal; CP = fail_code; pr = p_pend; goto enter; }\n    if (gn) {")
save()
