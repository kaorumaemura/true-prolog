/* garbage collector: mark with bitmap, then slide. order of cells is kept, so that choice points stay valid.
   runs only at entry of predicate. roots: X[0..arity-1], live Y of environments, choice points, trail */
#include "tp.h"
#include <sys/mman.h>
#include <time.h>
static uint64_t *bits, *rank;		/* one bit for one cell. rank: marked cells before the block */
typedef struct { Word *slot, val; } Root;
static Root *roots; static size_t nroots, croots;
static Word **envs; static size_t nenvs, cenvs;
static Word *ms; static size_t nms, cms;	/* mark stack */
static Choice **chs; static size_t nchs, cchs;
Int gc_count, gc_ms, gc_freed;
#define PUSH(v, n, c, x) do { if (n == c && !(v = realloc(v, (c = c ? c * 2 : 1024) * sizeof *v))) { fputs("gc: no memory\n", stderr); exit(2); } v[n++] = (x); } while (0)

/* returns true when it was not marked */
static inline bool setbit(Word *p) { size_t i = p - M.heap; uint64_t m = (uint64_t)1 << (i & 63); if (bits[i >> 6] & m) return false; bits[i >> 6] |= m; return true; }
static inline bool marked(Word *p) { size_t i = p - M.heap; return bits[i >> 6] >> (i & 63) & 1; }
/* new address of cell, or of the first marked cell after it */
static inline Word *fwd(Word *p) { size_t i = p - M.heap; return M.heap + rank[i >> 6] + __builtin_popcountll(bits[i >> 6] & (((uint64_t)1 << (i & 63)) - 1)); }
static inline Word move(Word w) { return TAG(w) <= LST || TAG(w) == BOX || TAG(w) == MRK ? MK(fwd(PTR(w)), TAG(w)) : w; }

static void mark(Word w)
{
    size_t base = nms;
    for (;;) {
	Word *p = PTR(w); int n;
	switch (TAG(w)) {
	case REF: if (setbit(p)) { w = *p; continue; } break;
	case STR: case MRK: if (!setbit(p)) break; n = FARITY(*p); p++; goto cells;
	case LST: n = 2;
	cells: for (int i = n; i-- > 0;) if (setbit(p + i) && TAG(p[i]) != ATM && TAG(p[i]) != INT) PUSH(ms, nms, cms, p[i]);
	    break;
	case BOX: if (setbit(p)) for (n = HSIZE(*p); n > 0; n--) setbit(p + n);
	    break;
	default: break;
	}
	if (nms == base) return;
	w = ms[--nms];
    }
}
static inline void root(Word *s)
{
    Word w = *s; if (TAG(w) > LST && TAG(w) != BOX) return;
    *s = (Word)nroots << 3 | MRK; PUSH(roots, nroots, croots, ((Root){ s, w })); mark(w);
}

/* ---- erased clauses: free when no code address and no iterator uses them ---- */
static struct { Clause *c; bool live; } *dead; static size_t ndead, cdead, deadsize, deadlim = 1 << 20;
void clause_garbage(Clause *c)
{
    PUSH(dead, ndead, cdead, ((typeof(*dead)){ c, false }));
    deadsize += c->ncode + (c->src ? c->src->n : 0) + 16; if (deadsize > deadlim) M.hlim = M.heap;
}
static int cmp_dead(const void *a, const void *b) { Clause *x = *(Clause **)a, *y = *(Clause **)b; return x < y ? -1 : x > y; }
static void use_code(void *a)	/* address in a clause or of a clause */
{
    size_t l = 0, r = ndead;
    while (l < r) { size_t m = (l + r) / 2; if ((char *)dead[m].c <= (char *)a) l = m + 1; else r = m; }
    if (!l) return;
    Clause *c = dead[l - 1].c; if ((char *)a > (char *)(c->code + c->ncode)) return;
    /* erased clause keeps its next and knext */
    static Clause **st; static size_t n, cap; PUSH(st, n, cap, c);
    while (n) for (c = st[--n]; c && c->died != ~0UL; c = c->next) {
	size_t i = 0, j = ndead; while (i < j) { size_t m = (i + j) / 2; if (dead[m].c < c) i = m + 1; else j = m; }
	if (i == ndead || dead[i].c != c || dead[i].live) break;
	dead[i].live = true; for (int v = 0; v < 2; v++) if (c->idx[v] && c->k[v].next) PUSH(st, n, cap, c->k[v].next);
    }
}

/* environment e seen from code address cp */
static void env(Word *e, Word *cp)
{
    for (;;) {
	if (!e[0]) return;
	if (ndead) { use_code(cp); if ((*cp & 0xffff) == RESUME_) use_code((void *)IVAL(e[EH])); }
	unsigned k = cp[-1]; Word *bm = cp - 1 - k;
	for (unsigned i = 0; i < k; i++) for (Word m = bm[i]; m; m &= m - 1) root(&e[EH + i * 64 + __builtin_ctzll(m)]);
	if (e[2] >> 63) return;
	e[2] |= (Word)1 << 63; PUSH(envs, nenvs, cenvs, e);
	cp = (Word *)e[1]; e = (Word *)e[0];
    }
}
void gc(int arity)
{
    clock_t t0 = clock();
    size_t used = M.H - M.heap, nb = (used >> 6) + 1;
    if (!bits) { size_t n = (M.hmax - M.heap) / 8 + 65536; bits = mmap(NULL, n, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE, -1, 0); rank = mmap(NULL, n, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE, -1, 0); if (bits == MAP_FAILED || rank == MAP_FAILED) { perror("gc"); exit(2); } }
    memset(bits, 0, nb * 8); nroots = nenvs = nchs = nms = 0;
    if (ndead) qsort(dead, ndead, sizeof *dead, cmp_dead);
    for (int i = 0; i < arity; i++) root(&X[i]);
    env(M.E, M.CP);
    for (Choice *b = M.B; b; b = b->prev) {
	PUSH(chs, nchs, cchs, b);
	switch (b->kind) {
	case C_CODE: env(b->e, b->alt); break;
	case C_CATCH: env((Word *)b->e[0], b->cp); break;
	default: env(b->e, b->cp);
	}
	int n = b->n; if (b->kind == C_ND) { n--; if (ndead) use_code((void *)b->a[n]); } else if (b->kind == C_CLAUSE && ndead) use_code(b->alt);
	for (int i = 0; i < n; i++) root(&b->a[i]);
    }
    mark(MK(M.heap + 8, REF));
    for (size_t i = nchs; i-- > 0;) {	/* old values */
	Choice *b = chs[i]; Word **p = b->tr, **q = i ? chs[i - 1]->tr : M.TR;
	for (; p < q; p++) if ((Word)*p & 1) { Old *o = &olds[(Word)*p >> 3]; if (o->a < b->h) root(&o->old); }
    }
    /* new addresses */
    size_t sum = 8;	/* first cells are not used */
    for (size_t i = 0; i < nb; i++) { rank[i] = sum; sum += __builtin_popcountll(bits[i]); }
    for (size_t i = 0; i < nroots; i++) *roots[i].slot = move(roots[i].val);
    size_t no = 0;
    /* trail: keep only cells that are alive and older than the choice point */
    Word **to = nchs ? chs[nchs - 1]->tr : M.TR;
    for (size_t i = nchs; i-- > 0;) {
	Choice *b = chs[i]; Word **p = b->tr, **q = i ? chs[i - 1]->tr : M.TR; b->tr = to;
	for (; p < q; p++) {
	    if ((Word)*p & 1) { Old o = olds[(Word)*p >> 3]; if (o.a < b->h && marked(o.a)) { o.a = fwd(o.a); olds[no] = o; *to++ = (Word *)((Word)no++ << 3 | 1); } }
	    else if (*p < b->h && marked(*p)) *to++ = fwd(*p);
	}
    }
    M.TR = to; nolds = no;
    for (size_t i = 0; i < nchs; i++) chs[i]->h = fwd(chs[i]->h);
    for (size_t i = 0; i < nenvs; i++) envs[i][2] &= ~((Word)1 << 63);
    /* slide */
    Word *d = M.heap + 8; unsigned raw = 0;
    for (size_t i = 0; i < nb; i++) for (uint64_t m = bits[i]; m; m &= m - 1) {
	Word w = M.heap[i * 64 + __builtin_ctzll(m)];
	if (raw) { raw--; *d++ = w; continue; }
	if (TAG(w) == HDR && HKIND(w)) raw = HSIZE(w);
	*d++ = move(w);
    }
    Word *old = M.H; M.H = d; M.HB = M.B->h;
    gc_freed += (old - d) * 8; gc_count++;
    if (ndead) {
	size_t j = 0; deadsize = 0;
	for (size_t i = 0; i < ndead; i++) { Clause *c = dead[i].c; if (dead[i].live) { dead[i].live = false; dead[j++] = dead[i]; deadsize += c->ncode + 16; } else { if (c->ref) crefs[c->ref] = NULL; free(c->src); free(c); } }
	ndead = j; deadlim = deadsize * 2 + (1 << 20);
    }
    /* next time: work of gc must be small compared with allocation */
    size_t live = d - M.heap, work = live + (M.E - M.stack) + ((char *)M.B - M.cstack) / 8 + (M.TR - M.trail), more = work * 2 > GCMIN ? work * 2 : GCMIN, top = M.hmax - 65536 - M.heap;
    M.hlim = M.hreal = M.heap + (live + more < top ? live + more : top);
    if (used > (size_t)1 << 23 && live * 4 < used) {	/* give memory back */
	size_t a = ((size_t)(M.hlim + 512) + 4095) & ~(size_t)4095, z = (size_t)old & ~(size_t)4095; if (a < z) madvise((void *)a, z - a, MADV_DONTNEED); }
    gc_ms += (clock() - t0) * 1000000 / CLOCKS_PER_SEC;
}
