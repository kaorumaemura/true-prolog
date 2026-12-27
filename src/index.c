/* clause list of predicate and hash index by first argument */
#include "tp.h"
typedef struct { Word key; Clause *first, *last; } Slot;
struct Index { size_t size, used; Slot s[]; };
static inline size_t hash(Word k) { k *= 0x9E3779B97F4A7C15UL; return k ^ k >> 32; }
static Slot *slot(struct Index *x, Word k)
{ size_t m = x->size - 1, i = hash(k) & m; while (x->s[i].key && x->s[i].key != k) i = (i + 1) & m; return &x->s[i]; }
static void drop(Pred *p) { free(p->index); p->index = NULL; }
static void put(Pred *p, Clause *c, bool end)
{
    Slot *s = slot(p->index, c->key); c->idx = true; c->knext = c->kprev = NULL;
    if (!s->first) { if (!s->key) { s->key = c->key; p->index->used++; } s->first = s->last = c; }
    else if (end) { c->kprev = s->last; s->last->knext = c; s->last = c; }
    else { c->knext = s->first; s->first->kprev = c; s->first = c; }
}
bool make_index(Pred *p)
{
    size_t n = 32; while (n < (size_t)(p->nclauses + p->ndead) * 3) n *= 2;
    drop(p); p->index = calloc(1, sizeof(struct Index) + n * sizeof(Slot)); p->index->size = n;
    for (Clause *c = p->first; c; c = c->next) put(p, c, true);
    return true;
}
Clause *index_first(Pred *p, Word k) { return slot(p->index, k)->first; }
void link_clause(Pred *p, Clause *c, bool end)
{
    if (p->look) { free(p->look); p->look = NULL; }
    c->pred = p; c->born = ++M.gen; p->nclauses++;
    if (!p->first) p->first = p->last = c;
    else if (end) { c->prev = p->last; p->last->next = c; p->last = c; }
    else { c->next = p->first; p->first->prev = c; p->first = c; }
    if (!end) p->alive = NULL;
    if (!c->key) { if (!p->nvar++ && p->index) { drop(p); for (Clause *q = p->first; q; q = q->next) q->idx = false; } }
    else if (p->index) { if (p->index->used * 2 > p->index->size) make_index(p); else put(p, c, end); }
}
/* next and knext of erased clause are kept */
static void unlink_clause(Clause *c)
{
    Pred *p = c->pred; if (!c->key) p->nvar--;
    if (p->look) { free(p->look); p->look = NULL; }
    if (p->alive == c) p->alive = NULL;
    if (c->prev) c->prev->next = c->next; else p->first = c->next;
    if (c->next) c->next->prev = c->prev; else p->last = c->prev;
    if (c->idx) {
	Slot *s = slot(p->index, c->key);
	if (c->kprev) c->kprev->knext = c->knext; else s->first = c->knext;
	if (c->knext) c->knext->kprev = c->kprev; else s->last = c->kprev;
    }
}
/* logical update view: a running iterator must see clauses that are erased after its start.
   so erased clause is unlinked only when no choice point iterates over the predicate. tried at call of it */
void sweep(Pred *p, Choice *b)	/* b: newest choice point to check */
{
    int d = 0, n = 0; static uint64_t g[32];	/* generations of running iterators. when many: from g[0] to g[1] */
    bool many = false;
    for (; b; b = b->prev, d++) {
	bool use = false;
	if (b->kind == C_CLAUSE) use = b->pred == p;
	else if (b->kind == C_ND && b->pred == M.pclause) { Word h = deref(b->a[0]); use = (is_atom(h) ? functor(h, 0) : TAG(h) == LST ? F_dot : TAG(h) == STR ? *PTR(h) : 0) == p->fun; }
	if (!use) continue;
	if (n == 32) { many = true; for (int i = 1; i < 32; i++) { if (g[i] < g[0]) { uint64_t x = g[0]; g[0] = g[i]; g[i] = x; } } for (int i = 2; i < 32; i++) if (g[i] > g[1]) g[1] = g[i]; n = 33; }
	if (many) { if (b->gen < g[0]) g[0] = b->gen; if (b->gen > g[1]) g[1] = b->gen; } else g[n++] = b->gen;
    }
    Clause *keep = NULL; int k = 0;
    for (Clause *c = p->dead, *x; c; c = x) {
	x = c->dnext; bool see = many && c->born <= g[1] && c->died > g[0];
	if (!many) for (int i = 0; i < n && !see; i++) see = c->born <= g[i] && c->died > g[i];
	if (see) { c->dnext = keep; keep = c; k++; } else { unlink_clause(c); clause_garbage(c); }
    }
    p->dead = keep; p->ndead = k; p->dlimit = k * 2 + 8 + d / 4;
}
/* first living clause. clauses before p->alive are all erased */
Clause *first_alive(Pred *p)
{
    Clause *c = p->alive ? p->alive : p->first;
    while (c && c->died != ~0UL) c = c->next;
    return p->alive = c;
}
void erase_clause(Clause *c)
{
    if (c->died != ~0UL) return;
    Pred *p = c->pred; c->died = ++M.gen; p->nclauses--; c->dnext = p->dead; p->dead = c;
    p->ndead++;
}
/* all clauses at once (consult again, abolish) */
void erase_all(Pred *p)
{
    for (Clause *c = p->dead, *n; c; c = n) { n = c->dnext; unlink_clause(c); clause_garbage(c); }
    p->dead = NULL; p->ndead = 0; if (p->index) { for (Clause *c = p->first; c; c = c->next) c->idx = false; drop(p); }
    while (p->first) { Clause *c = p->first; c->died = ++M.gen; p->nclauses--; unlink_clause(c); clause_garbage(c); }
}
