/* abstract machine */
#include "tp.h"
#include <sys/mman.h>
#include <signal.h>
Word X[NX];
int fl_unknown = 0, fl_occurs = 0;
/* word before a code address is number of words of live Y bitmap */
static Word halt_code0[2], fail_code0[2];
#define halt_code (halt_code0 + 1)
#define fail_code (fail_code0 + 1)
static Pred *p_wake, *p_wakeup, *p_and, *p_or, *p_ite, *p_soft, *p_not, *p_then, *p_softthen, *p_arg, *p_trace;
#define CSIZE(n) (sizeof(Choice) + (n) * 8)

static void *reserve(size_t n)
{
    void *p = mmap(NULL, n, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE, -1, 0);
    if (p == MAP_FAILED) { perror("mmap"); exit(1); }
    return p;
}
/* continuation which restores registers. all of n Y are alive */
static Word *resume_code(unsigned n)
{
    static Word **t; static unsigned cap; if (n >= cap) { t = realloc(t, (n + 64) * sizeof *t); memset(t + cap, 0, (n + 64 - cap) * sizeof *t); cap = n + 64; }
    if (!t[n]) { unsigned k = (n + 63) / 64; Word *c = calloc(k + 2, 8); for (unsigned i = 0; i < n; i++) c[i / 64] |= (Word)1 << (i & 63); c[k] = k; c[k + 1] = OP(RESUME_, 0, 0, 0); t[n] = c + k + 1; }
    return t[n];
}
static void on_int(int s) { (void)s; M.sig = 1; M.hlim = M.heap; signal(SIGINT, on_int); }
void init_engine(void)
{
    size_t G = (size_t)1 << 30, hs = 4 * G, ss = 2 * G, ts = 2 * G, cs = 2 * G;
    M.heap = reserve(hs); M.hmax = M.heap + hs / 8 - 65536; M.H = M.heap + 8; *M.H = MK(M.H, REF); M.H++; M.hlim = M.hreal = M.H + GCMIN;	/* first cell: b_setval */
    M.stack = reserve(ss); M.smax = M.stack + ss / 8 - 70000; M.E = M.stack; M.E[0] = 0; M.E[1] = 0; M.E[2] = 0;
    M.trail = reserve(ts); M.tmax = M.trail + ts / 8 - 70000; M.TR = M.trail;
    M.cstack = reserve(cs); M.cmax = M.cstack + cs - 1000000;
    M.HB = M.H; M.gen = 1;
    halt_code[0] = OP(HALT_, 0, 0, 0); fail_code[0] = OP(FAIL_, 0, 0, 0);
    Choice *b = (Choice *)M.cstack; memset(b, 0, sizeof *b);
    *b = (Choice){ .h = M.H, .e = M.E, .etop = M.E + EH, .cp = halt_code, .tr = M.TR, .kind = C_BARRIER }; M.B = b;
    signal(SIGINT, on_int);
    /* catch/3: goal is called inside of environment */
    static Word cc[8]; cc[0] = OP(ALLOC, 1, 0, 0); cc[1] = OP(CATCH_, 0, 0, 0); cc[2] = OP(CALL, 0, 0, 0); cc[3] = (Word)get_pred(F_call1);
    cc[4] = 0; cc[5] = OP(POPCATCH, 0, 0, 0); cc[6] = OP(D_PROCEED, 0, 0, 0);
    Pred *p = get_pred(functor(atom_s("catch"), 3)); p->kind = P_CODE; p->code = cc; p->builtin = p->defined = true;
    for (int i = 1; i <= 64; i++) { p = get_pred(functor(ATOM(call), i)); p->kind = P_CALLN; p->builtin = p->defined = true; }
    p = get_pred(functor(atom_s("$body"), 2)); p->kind = P_BODY; p->builtin = p->defined = true;
    p_and = get_pred(functor(atom_s("$and"), 3)); p_or = get_pred(functor(atom_s("$or"), 3)); p_ite = get_pred(functor(atom_s("$ite"), 4));
    p_trace = get_pred(functor(atom_s("$trace_rest"), 1)); p_wake = get_pred(functor(atom_s("$wake"), 2)); p_wakeup = get_pred(functor(atom_s("$wakeup"), 1));
    p = get_pred(functor(atom_s("$goal"), 1)); p->kind = P_GOAL; p->builtin = p->defined = true;
    p_soft = get_pred(functor(atom_s("$soft"), 4)); p_not = get_pred(functor(atom_s("$not"), 1)); p_then = get_pred(functor(atom_s("$then"), 3));
    p_arg = get_pred(functor(atom_s("arg"), 3)); p_softthen = get_pred(functor(atom_s("$softthen"), 3));
}
static inline Word *envtop(Word *E, Choice *B) { Word *t = E + EH + E[2]; return t < B->etop ? B->etop : t; }
static inline Word keyof(Word a)
{
    DEREF(a);
    unsigned t = TAG(a);
    if (t == LST) return F_dot;
    if (t == ATM || t == INT) return a;
    return t == REF ? 0 : t == STR ? *PTR(a) : 1;
}
/* setup_call_cleanup: '$scc'(R) leaves a choice point. when it is cut its goal is run at the next call, see add_pend */
static Pred *p_scc, *p_undef;
void undef_on(void) { p_undef = get_pred(functor(atom_s("$undef"), 2)); }
void scc_on(void) { p_scc = get_pred(functor(atom_s("$scc"), 1)); }
static void clean(Choice *to) { for (Choice *b = M.B; b > to; b = b->prev) if (b->kind == C_CLAUSE && b->pred == p_scc) add_pend(b->a[0]); }
#define CLEAN(to) do { if (__builtin_expect(p_scc != NULL, 0)) { M.H = H; clean(to); } } while (0)
/* run cleanup after exception. an exception of it is ignored */
static void run_clean(Word r)
{
    Record *ball = M.ball; M.ball = NULL; Word *h = M.H; Word **tr = M.TR;
    solve(mkstr(functor(atom_s("$wakeup"), 1), mkcons(mkstr(functor(atom_s("wakeup"), 2), r, ball ? mkstr(functor(atom_s("exception"), 1), instantiate(ball)) : NIL), NIL)));
    undo(tr); M.H = h; if (M.ball) free(M.ball); M.ball = ball;
}
/* find catch/3 which is active. restore state and put recovery goal to X[0] */
static bool handle(Choice *base)
{
    Word *e = M.E; int np = npend; Record **pr = np ? malloc(np * sizeof *pr) : NULL;
    for (int i = 0; i < np; i++) pr[i] = record(pend_goal(i), true);
    npend = 0;
#define RUNPEND if (np) { M.nwk = 0; for (int i = 0; i < np; i++) { run_clean(instantiate(pr[i])); free(pr[i]); } np = 0; free(pr); }
    for (Choice *b = M.B; b != base; b = b->prev) if (b->kind == C_CATCH) { while (e > b->e) e = (Word *)e[0]; b->gen = e == b->e; }	/* is it active? environments are lost by cleanups */
    for (Choice *b = M.B; b != base; b = b->prev) {
	if (b->kind == C_CLAUSE && b->pred == p_scc && p_scc) {	/* solve() writes a barrier over b, its prev is the same */
	    undo(b->tr); M.nwk = 0; M.H = b->h; M.E = b->e; M.CP = b->cp; Choice *o = b->prev; M.B = o; M.HB = o->h; Word r = b->a[0];
	    RUNPEND; run_clean(r); continue; }
	if (b->kind != C_CATCH) continue;
	if (!b->gen) continue;
	undo(b->tr); M.nwk = 0; M.H = b->h; M.E = (Word *)b->e[0]; M.CP = b->cp; M.B = b->prev; M.HB = M.B->h; RUNPEND;
	Word **tr = M.TR; Word *hb = M.HB; M.HB = M.H;
	Word ball = instantiate(M.ball);
	Word c = b->a[1], r = b->a[2];
	if (unify(c, ball)) {
	    /* bindings older than HB must be on trail: all were pushed because HB = H */
	    M.HB = hb; X[0] = r; free(M.ball); M.ball = NULL; return true;
	}
	undo(tr); M.HB = hb;
    }
    if (np) { undo(base->tr); M.B = base; M.H = base->h; M.E = base->e; M.CP = base->cp; M.HB = base->h; RUNPEND; }
    return false;
}
#define A_ ((unsigned)(w >> 16) & 0xffff)
#define B_ ((unsigned)(w >> 32) & 0xffff)
#define C_ ((unsigned)(w >> 48))
#define NEXT do { w = *P++; goto *tab[w & 0xffff]; } while (0)
#define SAVE (M.H = H, M.E = E, M.CP = CP)
#define FAILTO do { if (*P) { P += *P; NEXT; } goto fail; } while (0)

/* alternative clause whose choice point is not made yet. in memory, so that registers of run() are free */
static Clause *gn; static Pred *gpr; static uint64_t ggen;
#define PUSHTRY(n_, pr_, gen_) do { \
	Choice *b = (Choice *)((char *)M.B + CSIZE(M.B->n)); int k = (pr_)->arity; \
	b->prev = M.B; b->h = H; b->e = E; b->etop = envtop(E, M.B); b->cp = CP; b->tr = M.TR; b->alt = n_; b->pred = pr_; b->gen = gen_; \
	b->kind = C_CLAUSE; b->n = k; for (int i = 0; i < k; i++) b->a[i] = X[i]; \
	M.B = b; M.HB = H; if ((char *)b > M.cmax || M.TR > M.tmax) M.hlim = M.heap; } while (0)
#define MKTRY do { PUSHTRY(gn, gpr, ggen); gn = NULL; } while (0)
/* slow case of ARG_: new environment in M.E, arguments of arg/3 in X[0..2] */
static __attribute__((noinline)) Word *argsave(Word w, Word *P, Word *E, Word *CP)
{
    Word a = X[A_], b = X[B_], u; if ((w & 0xffff) == ARG_) { *M.H = MK(M.H, REF); X[C_] = (Word)M.H++; } u = X[C_];
    w = *P++; Word *t = envtop(E, M.B); unsigned k = B_; t[0] = (Word)E; t[1] = C_ ? (Word)(P + A_) : (Word)CP; t[2] = k + 2;
    t[EH] = MKINT((Int)(P - 1)); t[EH + 1] = MKINT((char *)M.B0 - M.cstack); for (unsigned i = 0; i < k; i++) t[EH + 2 + i] = X[P[i]];
    M.E = t; if (t > M.smax) M.hlim = M.heap;
    X[0] = a; X[1] = b; X[2] = u; return P;
}
/* lib/trace.pl: is p a predicate of the program. the tracer never traces itself, even if the library is at a strange place */
static bool of_lib(Pred *p) { static Word t; if (!t) t = atom_s("trace"); return p->mod && (p->mod == t || is_sysmod(p->mod)); }
static bool of_user(Pred *p) { return !p->builtin && p->file != -1 && !of_lib(p) && (p->dynamic || (p->first && p->first->src)); }
static struct { Word *p; bool r; } tcache[1024];
void set_trap(bool on) { M.trap = on; if (on) { memset(tcache, 0, sizeof tcache); if (M.hlim != M.heap) M.hlim = M.heap + 1; } }
/* the tracer was started while compiled code runs. is this call a goal of the program? P: in the clause which calls */
static __attribute__((noinline)) bool trapped(Pred *p, Word *P)
{
    static Pred *no[3]; if (!no[0]) { no[0] = get_pred(functor(atom_s("trace"), 0)); no[1] = get_pred(functor(atom_s("notrace"), 0)); no[2] = get_pred(functor(atom_s("nodebug"), 0)); }
    if (*ANAME(FNAME((p->base ? p->base : p)->fun)) == '$' || p == p_undef || of_lib(p)) return false;
    for (int i = 0; i < 3; i++) if (p == no[i] || p->base == no[i]) return false;
    if (of_user(p)) return true;
    int h = (Word)P >> 3 & 1023; if (tcache[h].p == P) return tcache[h].r;
    bool r = false;
    for (size_t i = 0; i < nfunctors; i++) {
	Pred *q = functors[i].pred; if (!q || (q->kind != P_USER && q->kind != P_DYN)) continue;
	for (Clause *c = q->first; c; c = c->next) if (P >= c->code && P < c->code + c->ncode) {
	    r = of_user(q) || q == p_and || q == p_or || q == p_ite || q == p_soft || q == p_then || q == p_softthen || q == p_wake; goto end; }
    }
end: tcache[h].p = P; return tcache[h].r = r;
}
static int run(Pred *start)
{
    static void *tab[] = {
	&&HALT_, &&GET_XVAL, &&GET_YVAR, &&GET_YVAL, &&GET_CONST, &&GET_LIST, &&GET_STRUCT, &&GET_BOX,
	&&U_XVAR, &&U_XVAL, &&U_YVAR, &&U_YVAL, &&U_CONST, &&U_VOID, &&U_BOX, &&MOVE,
	&&PUT_XVAR, &&PUT_YVAR, &&PUT_YVAL, &&PUT_CONST, &&PUT_LIST, &&PUT_STRUCT, &&PUT_BOX,
	&&S_XVAR, &&S_XVAL, &&S_YVAR, &&S_YVAL, &&S_CONST, &&S_VOID, &&S_LIST,
	&&INIT_Y, &&ALLOC, &&DEALLOC, &&CALL, &&EXEC, &&D_EXEC, &&PROCEED, &&D_PROCEED,
	&&CUT_NECK, &&GET_LEVEL, &&CUT_Y, &&TRY_ELSE, &&TRUST, &&JUMP, &&SOFTCUT, &&FAIL_, &&BCALL,
	&&T_VAR, &&T_NONVAR, &&T_ATOM, &&T_INTEGER, &&T_ATOMIC, &&T_COMPOUND, &&T_NUMBER, &&T_CALLABLE, &&T_FLOAT,
	&&T_EQ, &&T_NEQ, &&C_LT, &&C_GT, &&C_LE, &&C_GE, &&C_EQ, &&C_NE, &&CI_LT, &&CI_GT, &&CI_LE, &&CI_GE, &&CI_EQ, &&CI_NE,
	&&A_ADD, &&A_SUB, &&A_MUL, &&A_ADDI, &&A_OP2, &&A_OP1, &&CATCH_, &&POPCATCH, &&NOP_,
	&&TRY_, &&GL_XX, &&GL_VX, &&GL_YY, &&GL_XY, &&GL_YX, &&GL_0X, &&PL_VV, &&PL_VX, &&U_XVAR2, &&U_XVAL2, &&S_XVAL2, &&MOVE2, &&PUT_YVAL2, &&GET_YVAR2, &&WAKE_, &&RESUME_, &&ARG_, &&ARG_U };
    Word *P, *H, *E, *CP, *S = NULL, w; Pred *pr = start; Clause *c, *n; Word key, g; uint64_t gen;
    Choice *const base = M.B; jmp_buf jb, *oldjb = M.jb;
    M.jb = &jb;
    if (setjmp(jb)) {
	gn = NULL;
	if (!handle(((Choice *)M.cstack) > M.B ? M.B : base)) {
	    undo(base->tr); M.B = base; M.H = base->h; M.E = base->e; M.CP = base->cp; M.HB = base->h; M.jb = oldjb; return -1; }
	pr = get_pred(F_call1); M.cur = NULL;
    }
    H = M.H; E = M.E; CP = M.CP; P = NULL; goto enter;

HALT_:
    M.H = H; M.E = E; M.CP = CP; M.jb = oldjb; return 1;
NOP_: DEALLOC: NEXT;
/* ---- head ---- */
GET_XVAL: { Word a = X[A_], b = X[B_]; DEREF(a); DEREF(b); if (a == b) NEXT; if ((TAG(a) == ATM || TAG(a) == INT) && TAG(b) != REF) goto fail;
    if (gn) MKTRY; if (!unify(a, b)) goto fail; NEXT; }
GET_YVAR: E[A_] = X[B_]; NEXT;
GET_YVAL: if (!unify(E[A_], X[B_])) goto fail; NEXT;
GET_CONST: { Word v = X[A_], k = *P++; DEREF(v); if (v != k) { if (TAG(v) != REF) goto fail; if (gn) MKTRY; bind((Word *)v, k); } NEXT; }
GET_LIST: { Word v = X[A_]; DEREF(v);
    if (TAG(v) == LST) S = PTR(v); else if (TAG(v) == REF) { bind((Word *)v, MK(H, LST)); S = NULL; } else goto fail;
    NEXT; }
GET_STRUCT: { Word v = X[A_], f = *P++; DEREF(v);
    if (TAG(v) == STR) { S = PTR(v); if (*S++ != f) goto fail; }
    else if (TAG(v) == REF) { bind((Word *)v, MK(H, STR)); *H++ = f; S = NULL; } else goto fail;
    NEXT; }
GET_BOX: { unsigned k = HSIZE(*P) + 1; Word v = X[A_]; memcpy(H, P, k * 8); P += k; Word b = MK(H, BOX); H += k; if (!unify(v, b)) goto fail; NEXT; }
U_XVAR: if (S) X[A_] = *S++; else { *H = MK(H, REF); X[A_] = (Word)H++; } NEXT;
U_XVAL: if (S) { if (!unify(X[A_], *S++)) goto fail; } else *H++ = X[A_]; NEXT;
U_YVAR: if (S) E[A_] = *S++; else { *H = MK(H, REF); E[A_] = (Word)H++; } NEXT;
U_YVAL: if (S) { if (!unify(E[A_], *S++)) goto fail; } else *H++ = E[A_]; NEXT;
U_CONST: { Word k = *P++; if (S) { Word v = *S++; DEREF(v); if (v != k) { if (TAG(v) != REF) goto fail; bind((Word *)v, k); } } else *H++ = k; NEXT; }
U_VOID: { unsigned k = A_; if (S) S += k; else while (k--) { *H = MK(H, REF); H++; } NEXT; }
U_BOX: NEXT;
/* fused */
TRY_: if (gn) MKTRY; NEXT;
#define GL(l, r1, r2, w1, w2) l: { Word v = X[A_]; DEREF(v); \
    if (TAG(v) == LST) { Word *s = PTR(v); r1; r2; } \
    else if (TAG(v) == REF) { Word *h = H; H += 2; bind((Word *)v, MK(h, LST)); w1; w2; } else goto fail; \
    NEXT; }
#define NV(c, d) c = MK(h + d, REF); d == 0 ? (h[0] = MK(h, REF)) : (h[1] = MK(h + 1, REF))
GL(GL_XX, X[B_] = s[0], X[C_] = s[1], NV(X[B_], 0), NV(X[C_], 1))
GL(GL_YY, E[B_] = s[0], E[C_] = s[1], NV(E[B_], 0), NV(E[C_], 1))
GL(GL_XY, X[B_] = s[0], E[C_] = s[1], NV(X[B_], 0), NV(E[C_], 1))
GL(GL_YX, E[B_] = s[0], X[C_] = s[1], NV(E[B_], 0), NV(X[C_], 1))
GL(GL_VX, if (!unify(X[B_], s[0])) goto fail, X[C_] = s[1], h[0] = X[B_], NV(X[C_], 1))
GL(GL_0X, (void)0, X[B_] = s[1], h[0] = MK(h, REF), NV(X[B_], 1))
PL_VV: { Word *h = H; H += 2; h[0] = X[B_]; h[1] = X[C_]; X[A_] = MK(h, LST); NEXT; }
PL_VX: { Word *h = H; H += 2; h[0] = X[B_]; h[1] = MK(h + 1, REF); X[A_] = MK(h, LST); X[C_] = MK(h + 1, REF); NEXT; }
U_XVAR2: if (S) { X[A_] = S[0]; X[B_] = S[1]; S += 2; } else { *H = MK(H, REF); X[A_] = (Word)H++; *H = MK(H, REF); X[B_] = (Word)H++; } NEXT;
U_XVAL2: if (S) { if (!unify(X[A_], S[0]) || !unify(X[B_], S[1])) goto fail; S += 2; } else { *H++ = X[A_]; *H++ = X[B_]; } NEXT;
S_XVAL2: *H++ = X[A_]; *H++ = X[B_]; NEXT;
#define Q1 (w >> 16 & 0xfff)
#define Q2 (w >> 28 & 0xfff)
#define Q3 (w >> 40 & 0xfff)
#define Q4 (w >> 52)
MOVE2: X[Q2] = X[Q1]; X[Q4] = X[Q3]; NEXT;
PUT_YVAL2: X[Q2] = E[Q1]; X[Q4] = E[Q3]; NEXT;
GET_YVAR2: E[Q1] = X[Q2]; E[Q3] = X[Q4]; NEXT;
/* ---- body ---- */
MOVE: X[B_] = X[A_]; NEXT;
PUT_XVAR: *H = MK(H, REF); X[A_] = (Word)H++; NEXT;
PUT_YVAR: *H = MK(H, REF); E[A_] = X[B_] = (Word)H++; NEXT;
PUT_YVAL: X[B_] = E[A_]; NEXT;
PUT_CONST: X[A_] = *P++; NEXT;
PUT_LIST: X[A_] = MK(H, LST); NEXT;
PUT_STRUCT: X[A_] = MK(H, STR); *H++ = *P++; NEXT;
PUT_BOX: { unsigned k = HSIZE(*P) + 1; memcpy(H, P, k * 8); P += k; X[A_] = MK(H, BOX); H += k; NEXT; }
S_XVAR: *H = MK(H, REF); X[A_] = (Word)H++; NEXT;
S_XVAL: *H++ = X[A_]; NEXT;
S_YVAR: *H = MK(H, REF); E[A_] = (Word)H++; NEXT;
S_YVAL: *H++ = E[A_]; NEXT;
S_CONST: *H++ = *P++; NEXT;
S_VOID: { unsigned k = A_; while (k--) { *H = MK(H, REF); H++; } NEXT; }
S_LIST: *H = MK(H + 1, LST); H++; NEXT;
INIT_Y: *H = MK(H, REF); E[A_] = (Word)H++; NEXT;
ALLOC: { Word *t = envtop(E, M.B); unsigned k = A_; t[0] = (Word)E; t[1] = (Word)CP; t[2] = k; E = t; if (E > M.smax) M.hlim = M.heap; NEXT; }
/* ---- control ---- */
D_EXEC: CP = (Word *)E[1]; E = (Word *)E[0];
EXEC: pr = (Pred *)*P; goto enter;
CALL: pr = (Pred *)*P; CP = P + 2 + A_;
enter:
    M.B0 = M.B; M.inf++;
    if (__builtin_expect(H > M.hlim, 0)) {	/* other limits set hlim to 0 */
	SAVE; M.cur = NULL;
	if (M.sig) { M.sig = 0; throw_term(atom_s("$interrupt")); }
	if (M.nwk || npend) {	/* '$wake'(List, Goal) */
	    int k = pr->arity; Word f = pr->fun;
	    if (!k) g = FNAME(f); else { if (f == F_dot) g = MK(H, LST); else { g = MK(H, STR); *H++ = f; } for (int i = 0; i < k; i++) *H++ = X[i]; }
	    M.H = H; X[0] = wake_list(); X[1] = g; H = M.H; pr = p_wake; goto enter;
	}
	if (M.trap && trapped(pr, P)) {
	    int k = pr->arity; Word f = pr->base ? pr->base->fun : pr->fun, m = pr->mod;
	    if (!k) g = FNAME(f); else { if (f == F_dot) g = MK(H, LST); else { g = MK(H, STR); *H++ = f; } for (int i = 0; i < k; i++) *H++ = X[i]; }
	    *H = F_colon; H[1] = m ? m : ATOM(user); H[2] = g; X[0] = MK(H, STR); H += 3; pr = p_trace; goto enter;
	}
	if (M.hlim == M.heap + 1) M.hlim = M.hreal;
	if (H > M.hlim) { gc(pr->arity); H = M.H; }
	if (H > M.hmax - 65536 || E > M.smax || (char *)M.B > M.cmax || M.TR > M.tmax)
	res_err(H > M.hmax - 65536 ? "memory" : E > M.smax ? "stack" : M.TR > M.tmax ? "trail" : "choice_stack");
	if (M.trap) M.hlim = M.heap + 1;
    }
    switch (pr->kind) {
    case P_USER:
	key = pr->arity ? keyof(X[0]) : 0;
	if (key == F_dot || key == NIL || (key && pr->nclauses >= 4)) {	/* remember result of last lookups */
	    Look *s = pr->look; if (!s) s = pr->look = calloc(LOOKS, sizeof(Look));
	    s += (key >> 3 ^ key >> 32) & (LOOKS - 1);
	    if (s->key == key) { c = s->c; n = s->n; }
	    else { c = look_miss(pr, X[0], key, s); n = ix_n; }
	    if (!c) goto fail;
	    goto try;
	}
	c = skip0(pr->first, key); if (!c) goto fail;	/* few clauses or no key */
	n = skip0(c->next, key); gen = 0;
	goto try;
    case P_DYN:
	if (__builtin_expect(pr->ndead > pr->dlimit, 0)) sweep(pr, M.B);
	key = pr->arity ? keyof(X[0]) : 0; gen = M.gen;
	if (key && pr->nclauses >= MINIDX) { c = ix_first(pr, X[0], key, gen); if (!c) goto fail; n = ix_n; goto try; }
	c = dskip0(pr->ndead ? first_alive(pr) : pr->first, key, gen); if (!c) goto fail;
	n = dskip0(c->next, key, gen);
    try:
	if (n) { if (c->guard) { gn = n; gpr = pr; ggen = gen; } else PUSHTRY(n, pr, gen); }
	P = c->code; NEXT;
    case P_CDET:
	SAVE; M.cur = pr;
	if (!pr->c(X)) { H = M.H; goto fail; }
	H = M.H; if (__builtin_expect(M.nwk, 0)) goto wakeret;
	P = CP; NEXT;
    case P_CND: {
	Choice *b = (Choice *)((char *)M.B + CSIZE(M.B->n)); int k = pr->arity;
	b->prev = M.B; b->h = H; b->e = E; b->etop = envtop(E, M.B); b->cp = CP; b->tr = M.TR; b->pred = pr;
	b->kind = C_ND; b->n = k + 1; for (int i = 0; i < k; i++) b->a[i] = X[i];
	b->a[k] = 0; M.B = b; M.HB = H; }
    nd: {
	Choice *b = M.B; SAVE; M.cur = pr; int r = pr->nd(X, &b->a[pr->arity]); H = M.H;
	if (r == 0) { M.B = b->prev; M.HB = M.B->h; undo(b->tr); goto fail; }
	if (r == 1) { M.B = b->prev; M.HB = M.B->h; }
	if (M.nwk) goto wakeret;
	P = CP; NEXT; }
    case P_GOAL: g = X[0]; DEREF(g); goto plain;
    case P_CODE: P = pr->code; NEXT;
    case P_CALLN: {
	int k = pr->arity - 1; g = X[0]; DEREF(g);
	if (!k) goto callg;
	if (TAG(g) == STR && *PTR(g) == F_colon) { SAVE; M.cur = NULL; pr = call_colon(g, k); H = M.H; goto enter; }
	Word f; int m; Word *a;
	if (TAG(g) == ATM) { f = g; m = 0; a = NULL; }
	else if (TAG(g) == STR) { a = PTR(g); f = FNAME(*a); m = FARITY(*a); a++; }
	else if (TAG(g) == LST) { a = PTR(g); f = ATOM(dot); m = 2; }
	else { SAVE; M.cur = NULL; if (TAG(g) == REF) inst_err(); type_err("callable", g); }
	if (m < 1) for (int i = 0; i < k; i++) X[i] = X[i + 1];
	else { for (int i = k; i > 0; i--) X[m + i - 1] = X[i]; for (int i = 0; i < m; i++) X[i] = a[i]; }
	pr = get_pred(functor(f, m + k));
	if (pr->kind == P_UNDEF || (pr->fun == F_comma || pr->fun == F_semi || pr->fun == F_arrow || pr->fun == F_soft)) {
	    Word ff = pr->fun;
	    if (ff == F_comma || ff == F_semi || ff == F_arrow || ff == F_soft) { *H = ff; H[1] = X[0]; H[2] = X[1]; g = MK(H, STR); H += 3; goto callg; }
	}
	goto enter; }
    callg: {
	Word f; DEREF(g);
	if (TAG(g) == STR && ((f = *PTR(g)) == F_comma || f == F_semi || f == F_arrow || f == F_soft)) { SAVE; M.cur = NULL; check_body(g, g); }
	else if (TAG(g) == STR && f == F_colon) { Word m = 0; SAVE; M.cur = NULL; f = strip_mod(g, &m); check_body(f, f); }
	else if (g == ATOM(cut)) { P = CP; NEXT; }
	X[0] = g; X[1] = MKINT((char *)M.B - M.cstack); goto bodyg; }
    case P_BODY: bodyg: {
	Word cut = X[1]; g = X[0]; DEREF(g); DEREF(cut);
	if (0) plain: cut = 0;	/* no control construct */
	switch (TAG(g)) {
	case ATM:
	    if (g == ATOM(cut) && cut) { CLEAN((Choice *)(M.cstack + IVAL(cut))); M.B = (Choice *)(M.cstack + IVAL(cut)); M.HB = M.B->h; if (M.nwk) goto wakeret; P = CP; NEXT; }
	    pr = get_pred(functor(g, 0)); goto enter;
	case LST: X[0] = PTR(g)[0]; X[1] = PTR(g)[1]; pr = get_pred(F_dot); goto enter;
	case STR: {
	    Word *a = PTR(g), f = *a++;
	    if (!cut) { int k = FARITY(f); for (int i = 0; i < k; i++) X[i] = a[i]; pr = get_pred(f); }
	    else if (f == F_comma) { X[0] = a[0]; X[1] = a[1]; X[2] = cut; pr = p_and; }
	    else if (f == F_semi) {
		Word l = a[0]; DEREF(l); X[1] = a[1]; X[2] = cut;
		if (TAG(l) == STR && (*PTR(l) == F_arrow || *PTR(l) == F_soft)) {
		    X[0] = PTR(l)[1]; X[1] = PTR(l)[2]; X[2] = a[1]; X[3] = cut; pr = *PTR(l) == F_arrow ? p_ite : p_soft; }
		else { X[0] = l; pr = p_or; }
	    }
	    else if (f == F_arrow) { X[0] = a[0]; X[1] = a[1]; X[2] = cut; pr = p_then; }
	    else if (f == F_soft) { X[0] = a[0]; X[1] = a[1]; X[2] = cut; pr = p_softthen; }
	    else if (f == F_not) { X[0] = a[0]; pr = p_not; }
	    else if (f == F_colon) {
		Word m = 0; SAVE; M.cur = NULL; Word i = strip_mod(g, &m);
		if (m && is_cmp(i) && TAG(i) == STR && is_ctl(*PTR(i))) i = wrap_control(i, m); else if (m && i != ATOM(cut)) { pr = call_colon(g, 0); H = M.H; goto enter; }
		H = M.H; X[0] = i; X[1] = cut; goto bodyg; }
	    else { int k = FARITY(f); for (int i = 0; i < k; i++) X[i] = a[i]; pr = get_pred(f); }
	    goto enter; }
	default: SAVE; M.cur = NULL; if (TAG(g) == REF) inst_err(); type_err("callable", g);
	} }
    case P_ALIAS: SAVE; enter_alias(pr, (Pred *)pr->code); H = M.H; pr = (Pred *)pr->code; goto enter;
    default:
	if (pr->dynamic || pr->defined) goto fail;
	if (pr->base && (pr->base->kind != P_UNDEF || pr->base->defined)) { pr = pr->base; goto enter; }
	if (p_undef && !fl_iso) {	/* '$undef'(Module, Goal): load library */
	    int k = pr->arity; Word f = pr->base ? pr->base->fun : pr->fun, m = pr->mod;
	    if (!k) g = FNAME(f); else { if (f == F_dot) g = MK(H, LST); else { g = MK(H, STR); *H++ = f; } for (int i = 0; i < k; i++) *H++ = X[i]; }
	    X[0] = m ? m : ATOM(user); X[1] = g; pr = p_undef; goto enter;
	}
	if (fl_unknown) goto fail;
	SAVE; M.cur = pr; exist_err("procedure", pi_of(pr->fun));
    }
PROCEED: if (__builtin_expect(M.nwk, 0)) goto wakeret; P = CP; NEXT;
D_PROCEED: if (__builtin_expect(M.nwk, 0)) { CP = (Word *)E[1]; E = (Word *)E[0]; goto wakeret; } P = (Word *)E[1]; E = (Word *)E[0]; NEXT;
wakeret: M.H = H; X[0] = wake_list(); H = M.H; pr = p_wakeup; goto enter;
/* save registers to a new environment and run wakeup. Y: address of this instruction, B0, registers */
WAKE_: if (__builtin_expect(!M.nwk, 1)) { P += A_; NEXT; } {
    Word *t = envtop(E, M.B); unsigned k = B_; t[0] = (Word)E; t[1] = C_ ? (Word)(P + A_) : (Word)CP; t[2] = k + 2;
    t[EH] = MKINT((Int)(P - 1)); t[EH + 1] = MKINT((char *)M.B0 - M.cstack); for (unsigned i = 0; i < k; i++) t[EH + 2 + i] = X[P[i]];
    E = t; if (E > M.smax) M.hlim = M.heap;
    CP = resume_code(k + 2); goto wakeret; }
/* arg/3 with integer and compound term. others: save registers in the same way as WAKE_ and call the predicate */
#define ARGCELL(p) Word a = X[A_], b = X[B_], *p; DEREF(a); DEREF(b); \
    if (__builtin_expect(TAG(a) != INT || (Int)a < 0, 0)) goto argcall; \
    if (__builtin_expect(TAG(b) == STR, 1)) { p = PTR(b); if (a - MKINT(1) >= (Word)FARITY(*p) << 3) goto fail; p += IVAL(a); } \
    else if (TAG(b) == LST) { if (a - MKINT(1) >= 2 << 3) goto fail; p = PTR(b) + IVAL(a) - 1; } else goto argcall;
ARG_: { ARGCELL(p) X[C_] = *p; P += (*P >> 16 & 0xffff) + 1; NEXT; }
ARG_U: { ARGCELL(p) Word v = *p, u = X[C_]; DEREF(v); DEREF(u); P += (*P >> 16 & 0xffff) + 1;
    if (v == u) NEXT;
    if (TAG(u) == ATM || TAG(u) == INT) { if (TAG(v) != REF) goto fail; bind((Word *)v, u); NEXT; }
    if (!unify(v, u)) goto fail; NEXT; }
argcall: if (gn) MKTRY;
    M.H = H; P = argsave(w, P, E, CP); H = M.H; E = M.E; CP = resume_code(E[2]); pr = p_arg; goto enter;
RESUME_: { P = (Word *)IVAL(E[EH]); w = *P++; M.B0 = (Choice *)(M.cstack + IVAL(E[EH + 1])); unsigned k = B_; for (unsigned i = 0; i < k; i++) X[P[i]] = E[EH + 2 + i];
    P += A_; CP = (Word *)E[1]; E = (Word *)E[0]; NEXT; }
CUT_NECK: gn = NULL; if (M.B != M.B0) { CLEAN(M.B0); M.B = M.B0; M.HB = M.B->h; } NEXT;
GET_LEVEL: E[A_] = MKINT((char *)M.B0 - M.cstack); NEXT;
CUT_Y: { Choice *b = (Choice *)(M.cstack + IVAL(E[A_])); if (M.B != b) { CLEAN(b); M.B = b; M.HB = b->h; } NEXT; }
TRY_ELSE: {
    Choice *b = (Choice *)((char *)M.B + CSIZE(M.B->n)), *b0 = M.B0;
    E[A_] = MKINT((char *)M.B - M.cstack);
    b->prev = M.B; b->h = H; b->e = E; b->etop = envtop(E, M.B); b->cp = CP; b->tr = M.TR; b->alt = P + *P; b->kind = C_CODE; b->n = 0;
    b->pred = (Pred *)b0; M.B = b; M.HB = H; P++; NEXT; }
TRUST: NEXT;
JUMP: P += *P; NEXT;
SOFTCUT: { Choice *o = (Choice *)(M.cstack + IVAL(E[A_])), *b = (Choice *)((char *)o + CSIZE(o->n));
    if (M.B == b) { M.B = o; M.HB = o->h; } else b->alt = fail_code;
    NEXT; }
FAIL_: goto fail;
BCALL: { Pred *q = (Pred *)*P++; SAVE; M.cur = q; if (!q->c(X)) { H = M.H; goto fail; } H = M.H; NEXT; }
/* ---- tests ---- */
#define TEST(l, cnd) l: { Word v = X[A_]; DEREF(v); if (cnd) { P++; NEXT; } FAILTO; }
TEST(T_VAR, TAG(v) == REF) TEST(T_NONVAR, TAG(v) != REF) TEST(T_ATOM, TAG(v) == ATM) TEST(T_INTEGER, is_int(v))
TEST(T_ATOMIC, is_atomic(v)) TEST(T_COMPOUND, is_cmp(v)) TEST(T_NUMBER, is_num(v)) TEST(T_CALLABLE, is_callable(v)) TEST(T_FLOAT, is_flt(v))
T_EQ: { Word a = X[A_], b = X[B_]; DEREF(a); DEREF(b); if (a == b || (TAG(a) == TAG(b) && TAG(a) != REF && !compare(a, b))) { P++; NEXT; } FAILTO; }
T_NEQ: { Word a = X[A_], b = X[B_]; DEREF(a); DEREF(b); if (!(a == b || (TAG(a) == TAG(b) && TAG(a) != REF && !compare(a, b)))) { P++; NEXT; } FAILTO; }
#define CMP(l, op) l: { Word a = X[A_], b = X[B_]; DEREF(a); DEREF(b); bool r; \
    if (TAG(a) == INT && TAG(b) == INT) r = (Int)a op (Int)b; else { SAVE; M.cur = NULL; a = eval(a); b = eval(b); H = M.H; int q = num_cmp(a, b); r = TESTC(q, op); } \
    if (r) { P++; NEXT; } FAILTO; }
CMP(C_LT, <) CMP(C_GT, >) CMP(C_LE, <=) CMP(C_GE, >=) CMP(C_EQ, ==) CMP(C_NE, !=)
#define CMPI(l, op) l: { Word a = X[A_]; DEREF(a); bool r; \
    if (TAG(a) == INT) r = (Int)a op (Int)P[1]; else { SAVE; M.cur = NULL; a = eval(a); H = M.H; int q = num_cmp(a, P[1]); r = TESTC(q, op); } \
    if (r) { P += 2; NEXT; } FAILTO; }
CMPI(CI_LT, <) CMPI(CI_GT, >) CMPI(CI_LE, <=) CMPI(CI_GE, >=) CMPI(CI_EQ, ==) CMPI(CI_NE, !=)
/* ---- arithmetic ---- */
A_ADDI: { Word a = X[A_]; DEREF(a); if (TAG(a) == INT) { Int r = IVAL(a) + IVAL(*P); if (FITS(r)) { X[B_] = MKINT(r); P++; NEXT; } }
    SAVE; M.cur = NULL; X[B_] = ar2(AR_ADD, a, *P++); H = M.H; NEXT; }
#define AR(l, e, o) l: { Word a = X[A_], b = X[B_]; DEREF(a); DEREF(b); \
    if (TAG(a) == INT && TAG(b) == INT) { Int x = IVAL(a), y = IVAL(b), r; if (!e && FITS(r)) { X[C_] = MKINT(r); NEXT; } } \
    SAVE; M.cur = NULL; X[C_] = ar2(o, a, b); H = M.H; NEXT; }
AR(A_ADD, __builtin_add_overflow(x, y, &r), AR_ADD) AR(A_SUB, __builtin_sub_overflow(x, y, &r), AR_SUB) AR(A_MUL, __builtin_mul_overflow(x, y, &r), AR_MUL)
A_OP2: { SAVE; M.cur = NULL; Word r = ar2(*P++, X[A_], X[B_]); X[C_] = r; H = M.H; NEXT; }
A_OP1: { Word a = X[A_]; DEREF(a); if (!C_ && TAG(a) == INT) { X[B_] = a; NEXT; } SAVE; M.cur = NULL; X[B_] = ar1(C_, a); H = M.H; NEXT; }
/* ---- catch ---- */
CATCH_: {
    Choice *b = (Choice *)((char *)M.B + CSIZE(M.B->n));
    E[EH] = MKINT((char *)M.B - M.cstack);
    b->prev = M.B; b->h = H; b->e = E; b->etop = envtop(E, M.B); b->cp = CP; b->tr = M.TR; b->kind = C_CATCH; b->n = 3;
    b->a[0] = X[0]; b->a[1] = X[1]; b->a[2] = X[2]; M.B = b; M.HB = H; NEXT; }
POPCATCH: { Choice *o = (Choice *)(M.cstack + IVAL(E[EH])), *b = (Choice *)((char *)o + CSIZE(o->n)); if (M.B == b) { M.B = o; M.HB = o->h; } NEXT; }
/* ---- backtrack ---- */
fail:
    if (__builtin_expect(npend, 0)) { gn = NULL; M.nwk = 0; M.H = H; X[0] = wake_list(); H = M.H; CP = fail_code; pr = p_wakeup; goto enter; }
    if (gn) {	/* only tests were done: go to next clause directly */
	c = gn; gn = NULL; pr = gpr; gen = ggen; key = pr->arity ? keyof(X[0]) : 0; n = c->idx[0] ? ix_next(pr, c, X[0], key, gen) : pr->kind == P_DYN ? dskip0(c->next, key, gen) : skip0(c->next, key);
	goto try;
    }
    {
    Choice *b = M.B;
    Word **t = M.TR, **tr = b->tr; while (t > tr) { Word *a = *--t; if (__builtin_expect((Word)a & 1, 0)) undo_cell(a); else *a = MK(a, REF); } M.TR = tr;
    H = b->h; E = b->e; CP = b->cp;
    switch (b->kind) {
    case C_CLAUSE: {
	int k = b->n; pr = b->pred; for (int i = 0; i < k; i++) X[i] = b->a[i];
	key = k ? keyof(X[0]) : 0; c = b->alt; M.B0 = b->prev;
	n = c->idx[0] ? ix_next(pr, c, X[0], key, b->gen) : pr->kind == P_DYN ? dskip0(c->next, key, b->gen) : skip0(c->next, key);
	if (n) { b->alt = n; M.HB = H; } else { M.B = b->prev; M.HB = M.B->h; }
	P = c->code; NEXT; }
    case C_CODE: P = b->alt; M.B0 = (Choice *)b->pred; M.B = b->prev; M.HB = M.B->h; NEXT;
    case C_ND: { int k = b->n - 1; pr = b->pred; for (int i = 0; i < k; i++) X[i] = b->a[i]; M.HB = H; goto nd; }
    case C_CATCH: M.B = b->prev; M.HB = M.B->h; goto fail;
    default: SAVE; M.jb = oldjb; return 0;
    } }
}
/* once(goal). bindings remain when it succeeds */
int solve(Word g)
{
    Choice *old = M.B, *b = (Choice *)((char *)old + CSIZE(old->n)); Word *e = M.E, *cp = M.CP; Pred *cur = M.cur; Choice *b0 = M.B0;
    *b = (Choice){ .prev = old, .h = M.H, .e = e, .etop = envtop(e, old), .cp = cp, .tr = M.TR, .kind = C_BARRIER, .n = 0 };
    M.B = b; M.HB = M.H; M.CP = halt_code; X[0] = g;
    int r = run(get_pred(F_call1));
    M.B = old; M.HB = old->h; M.E = e; M.CP = cp; M.cur = cur; M.B0 = b0;
    return r;
}
