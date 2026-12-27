/* deterministic builtins in C */
#include "tp.h"
#include <time.h>
#include <errno.h>
#include <sys/time.h>
#define B(n) static bool n(Word *A)
#define ARG(i) deref(A[i])
#define RET(i, w) unify(A[i], w)

void defdet(const char *n, int ar, CFun f) { Pred *p = get_pred(functor(atom_s(n), ar)); p->kind = P_CDET; p->c = f; p->builtin = p->defined = true; }
void defnd(const char *n, int ar, NFun f) { Pred *p = get_pred(functor(atom_s(n), ar)); p->kind = P_CND; p->nd = f; p->builtin = p->defined = true; }

/* ---- helpers ---- */
static Int get_int(Word w) { DEREF(w); if (is_var(w)) inst_err(); if (!is_int(w)) type_err("integer", w); if (TAG(w) != INT) rep_err("int64_t"); return IVAL(w); }
static Word get_atom(Word w) { DEREF(w); if (is_var(w)) inst_err(); if (!is_atom(w)) type_err("atom", w); return w; }
static Word fun_of(Word t) { return TAG(t) == ATM ? functor(t, 0) : TAG(t) == LST ? F_dot : *PTR(t); }
static Word *args_of(Word t) { return PTR(t) + (TAG(t) == STR); }
/* text: atom, number, code list, char list */
bool text_of(Word w, Buf *b)
{
    DEREF(w);
    if (is_atom(w) && w != NIL) { bput(b, ANAME(w), ALEN(w)); return true; }
    if (is_num(w)) { num_str(b, w); return true; }
    if (w == NIL) { bput(b, "", 0); return true; }
    if (TAG(w) != LST) return false;
    size_t s = b->n; Word l0 = w;
    for (; TAG(w) == LST; w = deref(PTR(w)[1])) {
	Word e = deref(PTR(w)[0]); int c;
	if (TAG(e) != TAG(deref(PTR(l0)[0]))) { b->n = s; return false; }	/* codes and chars are mixed */
	if (TAG(e) == INT && IVAL(e) >= 0 && IVAL(e) <= 0x10ffff) bputc(b, IVAL(e));
	else if (is_atom(e) && ALEN(e) && (size_t)u8_get(ANAME(e), &c) == ALEN(e)) bput(b, ANAME(e), ALEN(e));
	else { b->n = s; return false; }
    }
    if (w != NIL) { b->n = s; return false; }
    return true;
}
static Buf tbuf;		/* shared text buffer */
static Buf *text(Word w, const char *type) { tbuf.n = 0; DEREF(w); if (is_var(w)) inst_err(); if (!text_of(w, &tbuf)) { Word l = w; while (TAG(l) == LST) { if (is_var(deref(PTR(l)[0]))) inst_err(); l = deref(PTR(l)[1]); } if (is_var(l)) inst_err();
    if (l == NIL && *type == 'c') for (l = w; TAG(l) == LST; l = deref(PTR(l)[1])) { Word e = deref(PTR(l)[0]); int c; if (TAG(e) == INT ? IVAL(e) < 0 || IVAL(e) > 0x10ffff : 0) rep_err("character_code"); if (TAG(e) != INT && !(is_atom(e) && ALEN(e) && (size_t)u8_get(ANAME(e), &c) == ALEN(e))) type_err(strstr(type, "code") ? "integer" : "character", e); }
    type_err(type, w); } return &tbuf; }
static Word num_of(const char *s, size_t n)	/* 0 = not number */
{
    jmp_buf jb, *old = M.jb; Word *h = M.H; int dq = fl_dq; (void)dq; M.jb = &jb; Word r = 0;
    while (n && (*s == ' ' || *s == '\n' || *s == '\t')) s++, n--;
    if (!n || s[n - 1] == ' ' || s[n - 1] == '\n') { M.jb = old; return 0; }
    if (!setjmp(jb)) r = parse_string(s, n); else { free(M.ball); M.ball = NULL; M.H = h; r = 0; }
    M.jb = old; return r && is_num(r) ? r : 0;
}

/* ---- terms ---- */
B(b_unify) { return unify(A[0], A[1]); }
B(b_unify_oc) { return unify_oc(A[0], A[1]); }
B(b_nunify)
{
    Word **tr = M.TR, *hb = M.HB; M.HB = M.H; bool r = unify(A[0], A[1]); undo(tr); M.HB = hb; return !r;
}
#define TT(n, e) B(n) { Word v = ARG(0); return e; }
TT(t_var, is_var(v)) TT(t_nonvar, !is_var(v)) TT(t_atom, is_atom(v)) TT(t_integer, is_int(v)) TT(t_atomic, is_atomic(v)) TT(t_compound, is_cmp(v))
TT(t_number, is_num(v)) TT(t_callable, is_callable(v)) TT(t_float, is_flt(v)) TT(t_ground, ground(v)) TT(t_list, list_len(v) >= 0)
#define CP(n, e) B(n) { int c = compare(A[0], A[1]); return e; }
CP(c_eq, !c) CP(c_ne, c) CP(c_lt, c < 0) CP(c_gt, c > 0) CP(c_le, c <= 0) CP(c_ge, c >= 0)
#define NC(n, e) B(n) { Word a = eval(A[0]), b = eval(A[1]); int c = num_cmp(a, b); return e; }
NC(n_eq, !c) NC(n_ne, c) NC(n_lt, c < 0) NC(n_gt, c > 0) NC(n_le, c <= 0) NC(n_ge, c >= 0)
B(b_is) { return RET(0, eval(A[1])); }
B(b_compare)
{
    Word o = ARG(0);
    if (!is_var(o)) { if (!is_atom(o)) type_err("atom", o); if (o != ATOM(lt) && o != ATOM(gt) && o != ATOM(eq)) dom_err("order", o); }
    int c = compare(A[1], A[2]); return RET(0, c < 0 ? ATOM(lt) : c > 0 ? ATOM(gt) : ATOM(eq));
}
B(b_functor)
{
    Word t = ARG(0), n = ARG(1), a = ARG(2);
    if (!is_var(t)) { if (is_atomic(t)) return RET(1, t) && RET(2, MKINT(0)); Word f = fun_of(t); return RET(1, FNAME(f)) && RET(2, MKINT(FARITY(f))); }
    if (is_var(n) || is_var(a)) inst_err();
    if (!is_int(a)) type_err("integer", a);
    if (TAG(a) != INT || IVAL(a) > MAXARITY) rep_err("max_arity");
    Int k = IVAL(a); if (k < 0) dom_err("not_less_than_zero", a);
    if (is_cmp(n)) type_err("atomic", n);
    if (!k) return RET(0, n);
    if (!is_atom(n)) type_err(is_atomic(n) ? "atom" : "callable", n);
    if (n == ATOM(dot) && k == 2) return RET(0, mkcons(mkvar(), mkvar()));
    need(k + 1); Word *p = M.H; M.H += k + 1; p[0] = functor(n, k); for (Int i = 1; i <= k; i++) p[i] = MK(p + i, REF);
    return RET(0, MK(p, STR));
}
static int b_arg(Word *A, Word *st)
{
    Word n = ARG(0), t = ARG(1);
    if (is_var(t)) inst_err();
    if (!is_cmp(t)) type_err("compound", t);
    Word *p = args_of(t); Int k = FARITY(fun_of(t));
    if (!is_var(n)) {
	if (!is_int(n)) type_err("integer", n);
	if (compare(n, MKINT(0)) < 0) dom_err("not_less_than_zero", n);
	return TAG(n) == INT && IVAL(n) >= 1 && IVAL(n) <= k && unify(A[2], p[IVAL(n) - 1]);
    }
    for (Int i = *st; i < k; i++) {
	Word **tr = M.TR;
	if (unify(A[2], p[i]) && unify(n, MKINT(i + 1))) { *st = i + 1; return i + 1 == k ? 1 : 2; }
	undo(tr);
    }
    return 0;
}
B(b_univ)
{
    Word t = ARG(0);
    if (!is_var(t)) {
	if (is_atomic(t)) return RET(1, mkcons(t, NIL));
	Word f = fun_of(t); return RET(1, mkcons(FNAME(f), mklist(args_of(t), FARITY(f), NIL)));
    }
    Word l = ARG(1); Int n = list_len(l);
    if (n == -1) inst_err();
    if (n < 0) type_err("list", l);
    if (!n) dom_err("non_empty_list", NIL);
    Word h = deref(PTR(l)[0]); l = deref(PTR(l)[1]);
    if (n == 1) { if (is_var(h)) inst_err(); if (is_cmp(h)) type_err("atomic", h); return RET(0, h); }
    if (is_var(h)) inst_err();
    if (!is_atom(h)) type_err(is_cmp(h) ? "atomic" : "atom", h);
    if (n - 1 > MAXARITY) rep_err("max_arity");
    if (h == ATOM(dot) && n == 3) return RET(0, mkcons(PTR(l)[0], PTR(deref(PTR(l)[1]))[0]));
    need(n); Word *p = M.H; M.H += n; p[0] = functor(h, n - 1);
    for (Int i = 1; i < n; i++) { p[i] = PTR(l)[0]; l = deref(PTR(l)[1]); }
    return RET(0, MK(p, STR));
}
B(b_copy) { return RET(1, copy_term(A[0])); }
B(b_tvars) { Word l = ARG(1); Int n = list_len(l); if (n == -2) type_err("list", l); return RET(1, term_vars(A[0], NIL)); }

/* ---- sort (stable merge) ---- */
static int skey, sdesc;
static Word sk(Word t) { return skey ? args_of(deref(t))[skey - 1] : t; }
static void msort_(Word *a, Word *t, size_t n)
{
    if (n < 2) return;
    size_t m = n / 2, i = 0, j = m, k = 0; msort_(a, t, m); msort_(a + m, t, n - m);
    if ((sdesc ? -1 : 1) * compare(sk(a[m - 1]), sk(a[m])) <= 0) return;
    while (i < m && j < n) { int c = compare(sk(a[i]), sk(a[j])); if (sdesc) c = -c; t[k++] = c <= 0 ? a[i++] : a[j++]; }
    while (i < m) t[k++] = a[i++];
    memcpy(a, t, k * 8);
}
static Word dosort(Word l, int key, int desc, bool dup, bool pair)
{
    Int n = list_len(l); DEREF(l);
    if (n == -1) inst_err();
    if (n < 0) type_err("list", l);
    if (!n) return NIL;
    for (Word x = l; TAG(x) == LST; x = deref(PTR(x)[1])) {
	if (!key) break;
	Word e = deref(PTR(x)[0]); if (is_var(e)) inst_err();
	if (pair) { if (TAG(e) != STR || *PTR(e) != F_minus2) type_err("pair", e); }
	else { if (!is_cmp(e)) type_err("compound", e); if ((int)FARITY(fun_of(e)) < key) type_err("compound", e); }
    }
    Word *a = malloc(n * 16); size_t k = 0; for (Word x = l; TAG(x) == LST; x = deref(PTR(x)[1])) a[k++] = PTR(x)[0];
    skey = key; sdesc = desc; msort_(a, a + n, n);
    if (!dup) { size_t j = 1; for (size_t i = 1; i < k; i++) if (compare(sk(a[j - 1]), sk(a[i]))) a[j++] = a[i]; k = j; }
    Word r = mklist(a, k, NIL); free(a); return r;
}
B(b_msort) { return RET(1, dosort(A[0], 0, 0, true, false)); }
B(b_sort) { return RET(1, dosort(A[0], 0, 0, false, false)); }
B(b_keysort) { return RET(1, dosort(A[0], 1, 0, true, true)); }
B(b_sort4)
{
    Int k = get_int(A[0]); Word o = get_atom(A[1]); const char *s = ANAME(o); if (k < 0) dom_err("not_less_than_zero", ARG(0));
    if (strcmp(s, "@<") && strcmp(s, "@>") && strcmp(s, "@=<") && strcmp(s, "@>=")) dom_err("order", o);
    return RET(3, dosort(A[2], k, s[1] == '>', strchr(s, '=') != NULL, false));
}
/* ---- length ---- */
B(b_length0)	/* '$len'(List, N, Tail): proper prefix length and tail */
{ Int n = 0; Word l = ARG(0); if (list_len(l) == -2) type_err("list", l); while (TAG(l) == LST) { n++; l = deref(PTR(l)[1]); } return RET(1, MKINT(n)) && RET(2, l); }
B(b_mklist) { Int n = get_int(A[0]); if (n < 0) return false; if (!n) return RET(1, NIL); need(2 * n); Word *p = M.H; M.H += 2 * n;
    for (Int i = 0; i < n; i++) { p[2*i] = MK(p + 2*i, REF); p[2*i+1] = i + 1 < n ? MK(p + 2*i + 2, LST) : NIL; } return RET(1, MK(p, LST)); }

/* ---- atoms and text ---- */
B(b_atom_length) { Word a = ARG(0), l = ARG(1); if (is_var(a)) inst_err(); if (is_cmp(a)) type_err("atomic", a); if (!is_var(l)) { if (!is_int(l)) type_err("integer", l); if (compare(l, MKINT(0)) < 0) dom_err("not_less_than_zero", l); }
    if (is_atom(a)) return RET(1, MKINT(u8_len(ANAME(a), ALEN(a)))); Buf *b = text(a, "atomic"); return RET(1, MKINT(u8_len(b->s, b->n))); }
static Word txt(const char *s, size_t n, bool codes) { return codes ? mkcodes(s, n, NIL) : mkchars(s, n, NIL); }
static void need_list(Word l) { DEREF(l); if (!is_var(l) && l != NIL && TAG(l) != LST) type_err("list", l); }
static bool atom_text(Word *A, bool codes)
{
    Word a = ARG(0);
    if (!is_var(a)) { if (is_cmp(a)) type_err("atomic", a); if (is_atom(a)) return RET(1, txt(ANAME(a), ALEN(a), codes)); Buf *b = text(a, "atomic"); return RET(1, txt(b->s, b->n, codes)); }
    need_list(A[1]); Buf *b = text(A[1], codes ? "character_code_list" : "character_list"); return RET(0, atom_n(b->s ? b->s : "", b->n));
}
B(b_atom_codes) { return atom_text(A, true); }
B(b_atom_chars) { return atom_text(A, false); }
B(b_char_code)
{
    Word c = ARG(0), n = ARG(1); int k; char t[4];
    if (!is_var(c)) { if (!is_atom(c) || (size_t)u8_get(ANAME(c), &k) != ALEN(c) || !ALEN(c)) type_err("character", c); if (!is_var(n) && !is_int(n)) type_err("integer", n); return RET(1, MKINT(k)); }
    Int v = get_int(n); if (v < 0 || v > 0x10ffff) rep_err("character_code"); return RET(0, atom_n(t, u8_put(t, v)));
}
static bool num_text(Word *A, bool codes)
{
    Word a = ARG(0), l = ARG(1);
    if (!is_var(a) && !is_num(a)) type_err("number", a);
    tbuf.n = 0;
    if (list_len(l) >= 0 && ground(l)) {
	Buf *b = text(l, codes ? "character_code_list" : "character_list"); if (!b->n) syntax_err("illegal_number");
	Word n = num_of(b->s, b->n); if (!n) syntax_err("illegal_number"); return RET(0, n);
    }
    if (is_var(a)) { if (list_len(l) == -2) type_err("list", l); inst_err(); }
    num_str(&tbuf, a); return RET(1, txt(tbuf.s, tbuf.n, codes));
}
B(b_number_codes) { return num_text(A, true); }
B(b_number_chars) { return num_text(A, false); }
B(b_atom_number)
{
    Word a = ARG(0); if (is_var(a)) { Word n = ARG(1); if (is_var(n)) inst_err(); if (!is_num(n)) type_err("number", n); Buf *b = text(n, "number"); return RET(0, atom_n(b->s, b->n)); }
    if (!is_atom(a)) type_err("atom", a); Word n = num_of(ANAME(a), ALEN(a)); return n && RET(1, n);
}
/* '$concat'(A,B,C) both bound */
B(b_concat) { Buf b = { 0 }; Word x = ARG(0), y = ARG(1); if (is_cmp(x)) type_err("atomic", x); if (is_cmp(y)) type_err("atomic", y); bput(&b, "", 0);
    if (x == NIL) bputs(&b, "[]"); else text_of(x, &b); if (y == NIL) bputs(&b, "[]"); else text_of(y, &b); Word r = atom_n(b.s, b.n); free(b.s); return RET(2, r); }
static int b_split(Word *A, Word *st)	/* '$split'(C,A,B) */
{
    Buf *b = text(A[0], "atomic"); size_t i = *st; int c; Word x = ARG(1), y = ARG(2);
    if (!is_var(x)) { Buf q = { 0 }; bput(&q, "", 0); text_of(x, &q); bool r = q.n <= b->n && !memcmp(q.s, b->s, q.n); i = q.n; free(q.s); return r && unify(y, atom_n(b->s + i, b->n - i)); }
    if (!is_var(y)) { Buf q = { 0 }; bput(&q, "", 0); text_of(y, &q); bool r = q.n <= b->n && !memcmp(q.s, b->s + b->n - q.n, q.n); i = b->n - q.n; free(q.s); return r && unify(x, atom_n(b->s, i)); }
    for (;; i += u8_get(b->s + i, &c)) {
	Word **tr = M.TR; bool r = unify(x, atom_n(b->s, i)) && unify(y, atom_n(b->s + i, b->n - i));
	if (r) { if (i >= b->n) return 1; *st = i + u8_get(b->s + i, &c); return 2; }
	undo(tr); if (i >= b->n) return 0;
    }
}
static size_t u8_off(const char *s, size_t k) { size_t o = 0; int c; while (k--) o += u8_get(s + o, &c); return o; }
static int b_sub_atom(Word *A, Word *st)
{
    Word a = ARG(0); if (is_var(a)) inst_err();
    if (is_cmp(a)) type_err("atomic", a);
    Word sb = ARG(4), wb = ARG(1), wl = ARG(2), wa = ARG(3);
    if (!is_var(sb) && !is_atom(sb)) type_err("atom", sb);
    Word w[3] = { wb, wl, wa };
    for (int i = 0; i < 3; i++) if (!is_var(w[i])) { if (!is_int(w[i])) type_err("integer", w[i]); if (compare(w[i], MKINT(0)) < 0) dom_err("not_less_than_zero", w[i]); }
    Buf tmp = { 0 }; const char *s; size_t bytes;
    if (is_atom(a)) { s = ANAME(a); bytes = ALEN(a); } else { text_of(a, &tmp); s = tmp.s; bytes = tmp.n; }
    int r = 0;
    if (!is_var(sb)) {		/* search */
	const char *q = ANAME(sb); size_t m = ALEN(sb), i = *st;
	Int n = u8_len(s, bytes), l = u8_len(q, m);
	for (; i + m <= bytes; i++) {
	    if (((unsigned char)s[i] & 0xc0) == 0x80 || memcmp(s + i, q, m)) continue;
	    Int bf = u8_len(s, i); Word **tr = M.TR;
	    if (unify(wb, MKINT(bf)) && unify(wl, MKINT(l)) && unify(wa, MKINT(n - bf - l))) { *st = i + 1; r = is_var(wb) && is_var(wa) ? 2 : 1; break; }
	    undo(tr);
	}
	free(tmp.s); return r;
    }
    Int n = u8_len(s, bytes), b0 = is_var(wb) ? -1 : IVAL(wb), l0 = is_var(wl) ? -1 : IVAL(wl), a0 = is_var(wa) ? -1 : IVAL(wa);
    Int bf = *st >> 32, l = *st & 0xffffffff;
    if (b0 >= 0 && l0 >= 0) { bf = b0; l = l0; r = bf + l <= n; }
    else if (b0 >= 0 && a0 >= 0) { bf = b0; l = n - b0 - a0; r = l >= 0; }
    else if (l0 >= 0 && a0 >= 0) { l = l0; bf = n - l0 - a0; r = bf >= 0; }
    else if (b0 >= 0) { bf = b0; r = bf + l > n ? 0 : bf + l == n ? 1 : 2; *st = l + 1; }
    else if (l0 >= 0) { l = l0; r = bf + l > n ? 0 : bf + l == n ? 1 : 2; *st = (Word)(bf + 1) << 32; }
    else if (a0 >= 0) { l = n - a0 - bf; r = l < 0 ? 0 : l == 0 ? 1 : 2; *st = (Word)(bf + 1) << 32; }
    else { if (bf + l > n) { bf++; l = 0; } r = bf > n ? 0 : bf == n ? 1 : 2; *st = (Word)bf << 32 | (l + 1); }
    if (r) {
	size_t o = u8_off(s, bf), e = o + u8_off(s + o, l);
	if (!(unify(wb, MKINT(bf)) && unify(wl, MKINT(l)) && unify(wa, MKINT(n - bf - l)) && unify(sb, atom_n(s + o, e - o)))) r = 0;
    }
    free(tmp.s); return r;
}
static bool chcase(Word *A, bool up) { Buf *b = text(A[0], "atomic"); for (size_t i = 0; i < b->n; i++) { char c = b->s[i]; if (up ? c >= 'a' && c <= 'z' : c >= 'A' && c <= 'Z') b->s[i] ^= 32; } return RET(1, atom_n(b->s, b->n)); }
B(b_upcase) { return chcase(A, true); }
B(b_downcase) { return chcase(A, false); }
B(b_term_to_atom)
{
    Word t = ARG(0); if (is_var(t) && !is_var(ARG(1))) { Buf *b = text(A[1], "atom"); Buf c = { 0 }; bput(&c, b->s, b->n); Word r = parse_string(c.s, c.n); free(c.s); return RET(0, r); }
    if (is_var(t)) inst_err();
    Buf b = { 0 }; write_term(&b, t, W_QUOTE, 1200); Word r = atom_n(b.s, b.n); free(b.s); return RET(1, r);
}
B(b_parse) { Buf *b = text(A[0], "text"); Buf c = { 0 }; bput(&c, b->s, b->n); Word r = parse_string(c.s, c.n); free(c.s); return RET(1, r) && RET(2, read_names); }

/* ---- database ---- */
static void split(Word t, Word *h, Word *b) { DEREF(t); if (TAG(t) == STR && *PTR(t) == F_neck) { *h = deref(PTR(t)[1]); *b = deref(PTR(t)[2]); } else { *h = t; *b = ATOM(true); } }
static bool is_control(Word f) { return f == F_comma || f == F_semi || f == F_arrow || f == F_soft || f == F_neck || f == functor(ATOM(cut), 0) || f == F_not || f == functor(ATOM(bar), 2); }
static bool boot = true; static int curfile;
/* library predicate is defined by user: system code keeps the old one */
static void user_owns(Pred *p)
{
    Pred *q = malloc(sizeof *q); *q = *p; q->builtin = true; q->index = NULL; q->alive = NULL; q->look = p->look = NULL; for (Clause *c = q->first; c; c = c->next) c->idx = false;
    for (Clause *c = q->first; c; c = c->next) c->pred = q;
    for (size_t i = 0; i < nfunctors; i++) {
	Pred *s = functors[i].pred; if (!s || (s->file != -1 && !s->builtin)) continue;
	if (s == p) s = q;
	for (Clause *c = s->first; c; c = c->next) for (int j = 0; j < c->ncode; j++) if (c->code[j] == (Word)p) c->code[j] = (Word)q;
    }
    p->first = p->last = NULL; p->nclauses = p->nvar = 0; p->alive = NULL; p->index = NULL; p->file = 0; p->kind = P_UNDEF; p->defined = false; p->c = NULL; p->nd = NULL;
}
static Pred *head_pred(Word h, const char *act)
{
    if (is_var(h)) inst_err();
    if (!is_callable(h)) type_err("callable", h);
    Pred *p = get_pred(fun_of(h));
    if (!boot && (p->builtin || is_control(p->fun))) perm_err(act, act[0] == 'a' ? "private_procedure" : "static_procedure", pi_of(p->fun));
    if (!boot && p->file == -1) user_owns(p);
    return p;
}
static bool add_dyn(Word t, bool end)
{
    Word h, b; split(t, &h, &b); if (is_var(h)) inst_err();
    if (!is_callable(h)) type_err("callable", h);
    check_body(b, b);
    Pred *p = head_pred(h, "modify");
    if (p->kind == P_USER) { if (!boot && p->first) perm_err("modify", "static_procedure", pi_of(p->fun)); }
    if (p->kind != P_DYN) { p->kind = P_DYN; p->dynamic = p->defined = true; }
    link_clause(p, compile_clause(h, b, true), end); return true;
}
B(b_asserta) { return add_dyn(A[0], false); }
B(b_assertz) { return add_dyn(A[0], true); }
B(b_add_clause)	/* '$add'(Clause): static clause from file */
{
    Word h, b; split(A[0], &h, &b); check_body(b, b); Pred *p = head_pred(h, "modify");
    if (!boot && p->file != curfile) {	/* first clause in this load: replace old definition */
	if (p->file || (p->kind == P_USER && p->file == 0 && p->first)) { erase_all(p); if (p->kind == P_DYN && !p->dynamic) p->kind = P_USER; }
	p->file = curfile;
    }
    if (p->kind != P_DYN) p->kind = P_USER;
    p->defined = true;
    link_clause(p, compile_clause(h, b, p->kind == P_DYN), true); return true;
}
B(b_load_id) { static int id = 0; Int v = 0; Word w = ARG(0); if (is_var(w)) { v = ++id; curfile = v; return RET(0, MKINT(v)); } curfile = IVAL(w); return true; }
B(b_cur_load) { return RET(0, MKINT(curfile)); }
B(b_dynamic)
{
    Word f = ARG(0); if (is_var(f)) inst_err();
    if (TAG(f) != STR || *PTR(f) != F_slash) type_err("predicate_indicator", f);
    Word n = deref(PTR(f)[1]), a = deref(PTR(f)[2]); if (is_var(n) || is_var(a)) inst_err();
    if (!is_atom(n)) type_err("atom", n);
    Int k = get_int(a); if (k < 0) dom_err("not_less_than_zero", a);
    Pred *p = get_pred(functor(n, k)); if (!boot && (p->builtin || is_control(p->fun))) perm_err("modify", "static_procedure", f);
    if (!boot && p->file == -1) user_owns(p);
    if (!boot && p->file != curfile && curfile) { erase_all(p); p->file = curfile; }
    if (p->kind == P_USER && p->first) perm_err("modify", "static_procedure", f);
    p->kind = P_DYN; p->dynamic = p->defined = true; return true;
}
/* '$clause'(H, B, Ref): nondeterministic, state is clause and generation */
static int b_clause(Word *A, Word *st)
{
    Word h = ARG(0); if (is_var(h)) inst_err();
    if (!is_callable(h)) type_err("callable", h);
    Word bd = ARG(1); if (!is_var(bd) && !is_callable(bd)) type_err("callable", bd);
    Pred *p = get_pred(fun_of(h));
    if (p->kind != P_DYN) { if (p->kind == P_UNDEF) return 0; perm_err("access", "private_procedure", pi_of(p->fun)); }
    Word key = 0; if (p->arity) { Word a = deref(args_of(h)[0]); key = TAG(a) == REF ? 0 : TAG(a) == BOX ? 1 : is_cmp(a) ? fun_of(a) : a; }
    uint64_t gen = M.B->gen; Clause *c;
    if (!*st) { if (p->ndead > p->dlimit) sweep(p, M.B->prev); gen = M.B->gen = M.gen; c = start_dyn(p, key, gen); } else c = (Clause *)*st;
    while (c) {
	Clause *n = skip_dyn(knext(c, key), key, gen);
	Word **tr = M.TR, *hp = M.H; Word t = instantiate(c->src);
	if (unify(h, PTR(t)[1]) && unify(bd, PTR(t)[2]) && unify(A[2], MKINT((Int)((Word)c >> 3)))) { *st = (Word)n; return n ? 2 : 1; }
	undo(tr); M.H = hp; c = n;
    }
    return 0;
}
B(b_erase) { Clause *c = (Clause *)(IVAL(ARG(0)) << 3); if (c->died != ~0UL) return false; erase_clause(c); return true; }
B(b_abolish)
{
    Word f = ARG(0); if (is_var(f)) inst_err(); if (TAG(f) != STR || *PTR(f) != F_slash) type_err("predicate_indicator", f);
    Word n = deref(PTR(f)[1]), a = deref(PTR(f)[2]); if (is_var(n) || is_var(a)) inst_err();
    if (!is_atom(n)) type_err("atom", n); if (!is_int(a)) type_err("integer", a);
    if (compare(a, MKINT(0)) < 0) dom_err("not_less_than_zero", a); if (TAG(a) != INT || IVAL(a) > MAXARITY) rep_err("max_arity");
    Pred *p = get_pred(functor(n, IVAL(a))); if (p->builtin || is_control(p->fun) || p->kind == P_USER) perm_err("modify", "static_procedure", f);
    erase_all(p); return true;
}
B(b_retractall)	/* head only */
{
    Word h = ARG(0); if (is_var(h)) inst_err(); if (!is_callable(h)) type_err("callable", h);
    Pred *p = get_pred(fun_of(h)); if (p->builtin || is_control(p->fun) || (p->kind == P_USER && p->first && p->file != -1)) perm_err("modify", "static_procedure", pi_of(p->fun));
        if (p->file == -1) user_owns(p);
    p->kind = P_DYN; p->dynamic = p->defined = true;
    for (Clause *c = p->first, *n; c; c = n) {
	n = c->next; Word **tr = M.TR, *hp = M.H, *hb = M.HB; M.HB = M.H; Word t = instantiate(c->src);
	bool r = c->died == ~0UL && unify(h, PTR(t)[1]); undo(tr); M.H = hp; M.HB = hb; if (r) erase_clause(c);
    }
    return true;
}
B(b_pred_info)	/* '$pred'(Head, Kind): undefined static dynamic builtin control */
{ Word h = ARG(0); if (!is_callable(h)) return false; Pred *p = get_pred(fun_of(h)); return RET(1, atom_s(p->builtin || is_control(p->fun) ? "builtin" : p->kind == P_DYN ? "dynamic" : p->kind == P_USER ? "static" : "undefined")) && RET(2, MKINT(p->file == -1 && !p->builtin ? 0 : p->nclauses)); }
B(b_preds) { Word l = NIL; bool user = ARG(0) == ATOM(user); for (size_t i = 0; i < nfunctors; i++) { Pred *p = functors[i].pred; if (p && p->builtin != user && (user ? (p->nclauses && p->file != -1) || p->kind == P_DYN : p->kind != P_UNDEF)) l = mkcons(pi_of(p->fun), l); } return RET(1, l); }

/* ---- findall ---- */
/* records of one findall are put in one area. n: used words, cnt: number of records, tot: cells */
static struct { Word *w; size_t n, cap, cnt, tot; } *bags; static int nbags, capbags;
static void bag_top(int k)	/* close bags left by exceptions */
{ nbags = k; if (bags[k].cap > 1 << 20) { free(bags[k].w); bags[k].w = NULL; bags[k].cap = 0; } }
B(b_fa_new) { if (nbags == capbags) { int o = capbags; bags = realloc(bags, (capbags = capbags * 2 + 16) * sizeof *bags); memset(bags + o, 0, (capbags - o) * sizeof *bags); } bags[nbags].n = bags[nbags].cnt = bags[nbags].tot = 0; return RET(0, MKINT(nbags++)); }
B(b_fa_add)
{
    Int k = IVAL(ARG(0)); while (nbags > k + 1) bag_top(nbags - 1);
    Record *r = record_tmp(A[1]); size_t n = sizeof(Record) / 8 + r->n;
    if (bags[k].n + n > bags[k].cap) { bags[k].cap = (bags[k].n + n) * 2 + 64; if (!(bags[k].w = realloc(bags[k].w, bags[k].cap * 8))) { bags[k].cap = bags[k].n = 0; res_err("memory"); } }
    memcpy(bags[k].w + bags[k].n, r, n * 8); bags[k].n += n; bags[k].cnt++; bags[k].tot += r->n; return true;
}
B(b_fa_get)	/* '$fa_get'(K, List, Tail) */
{
    Int k = IVAL(ARG(0)); size_t n = bags[k].cnt;
    while (nbags > k + 1) bag_top(nbags - 1);
    need(bags[k].tot + 2 * n); Word *l = M.H, *p = bags[k].w; M.H += 2 * n;
    for (size_t i = 0; i < n; i++) { Record *r = (Record *)p; l[2*i] = MK(l + 2*i, REF); l[2*i] = instantiate(r); l[2*i+1] = i + 1 < n ? MK(l + 2*i + 2, LST) : A[2]; p += sizeof(Record) / 8 + r->n; }
    bag_top(k); return RET(1, n ? MK(l, LST) : A[2]);
}
/* ---- global variables ---- */
static struct { Word k; Record *r; } *gv; static int ngv;
B(b_nb_set) { Word k = get_atom(A[0]); Record *r = record(A[1]); for (int i = 0; i < ngv; i++) if (gv[i].k == k) { free(gv[i].r); gv[i].r = r; return true; } gv = realloc(gv, (ngv + 1) * sizeof *gv); gv[ngv].k = k; gv[ngv++].r = r; return true; }
B(b_nb_get) { Word k = get_atom(A[0]); for (int i = 0; i < ngv; i++) if (gv[i].k == k) return RET(1, instantiate(gv[i].r)); exist_err("variable", k); }

/* ---- flags, op ---- */
B(b_op) /* '$op'(P,T,Name) checked in Prolog */ { return add_op(get_int(A[0]), get_atom(A[1]), get_atom(A[2])); }
B(b_ops) { return RET(0, ops_list()); }
B(b_optype) { OpDef *o = get_op(get_atom(A[0])); return RET(1, MKINT(o->pre)) && RET(2, MKINT(o->inf)) && RET(3, MKINT(o->post)); }
B(b_flag) { int *f[] = { &fl_dq, &fl_unknown, &fl_occurs, &fl_iso, &fl_conv }; int *p = f[IVAL(ARG(0))]; Word v = ARG(1); if (is_var(v)) return RET(1, MKINT(*p)); *p = IVAL(v); return true; }

/* ---- input output ---- */
Word mkstream(int i) { return mkstr(functor(atom_s("$stream"), 1), MKINT(i)); }
static void chk_stream(Word w) { DEREF(w); if (!is_var(w) && !(TAG(w) == STR && *PTR(w) == functor(atom_s("$stream"), 1))) dom_err("stream", w); }
B(b_cur_in) { chk_stream(A[0]); return RET(0, mkstream(cur_in)); }
B(b_cur_out) { chk_stream(A[0]); return RET(0, mkstream(cur_out)); }
B(b_set_in) { cur_in = in_stream(A[0]) - streams; return true; }
B(b_set_out) { cur_out = out_stream(A[0]) - streams; return true; }
B(b_open)	/* '$open'(File, Mode, Stream, Alias, Options) */
{
    Word f = ARG(0), m = get_atom(A[1]); Buf *b = text(f, "source_sink"); const char *md = ANAME(m);
    const char *c = !strcmp(md, "read") ? "r" : !strcmp(md, "write") ? "w" : !strcmp(md, "append") ? "a" : NULL; if (!c) dom_err("io_mode", m);
    Word al = ARG(3); if (al != NIL) for (int i = 0; i < 256; i++) if (streams[i].used && streams[i].alias == al) perm_err("open", "source_sink", mkstr(functor(atom_s("alias"), 1), al));
    FILE *fp = fopen(b->s ? b->s : "", c); if (!fp) { if (errno == ENOENT) exist_err("source_sink", f); perm_err("open", "source_sink", f); }
    int i = new_stream(); streams[i].f = fp; streams[i].mode = m; streams[i].name = is_atom(f) ? f : atom_n(b->s, b->n); streams[i].alias = al == NIL ? 0 : al; Int o = get_int(A[4]); streams[i].binary = o & 1; streams[i].eofact = o >> 2 & 3; streams[i].repos = o & 2 ? fseek(fp, 0, SEEK_CUR) == 0 : false;
    if ((o & 2) && !streams[i].repos) { fclose(fp); streams[i].used = false; perm_err("open", "source_sink", mkstr(functor(atom_s("reposition"), 1), ATOM(true))); }
    return RET(2, mkstream(i));
}
static Stream *any_stream(Word w) { DEREF(w); if (is_var(w)) inst_err(); if (TAG(w) == STR) { Word i = deref(PTR(w)[1]); if (*PTR(w) == functor(atom_s("$stream"), 1) && TAG(i) == INT && IVAL(i) < 256 && IVAL(i) >= 0) { if (!streams[IVAL(i)].used) exist_err("stream", w); return &streams[IVAL(i)]; } } else if (is_atom(w)) { for (int i = 255; i >= 0; i--) if (streams[i].used && streams[i].alias == w) return &streams[i]; exist_err("stream", w); } dom_err("stream_or_alias", w); }
B(b_close) { Stream *s = any_stream(A[0]); int i = s - streams; if (i < 3) return true; if (s->f) fclose(s->f); s->used = false; if (cur_in == i) cur_in = 0; if (cur_out == i) cur_out = 1; return true; }
B(b_flush) { Stream *s = out_stream(A[0]); if (s->f) fflush(s->f); return true; }
B(b_stream_info) { Stream *s = any_stream(A[0]); return RET(1, MKINT(s->line)) && RET(2, MKINT(s->col)) && RET(3, s->mode) && RET(4, s->name ? s->name : NIL) && RET(5, s->alias ? s->alias : NIL); }
static void emit(Stream *s, Word t, int fl, int prec) { chk_type(s, false); Buf b = { 0 }; bput(&b, "", 0); write_term(&b, t, fl, prec); sput(s, b.s, b.n); free(b.s); }
B(b_write) { emit(out_stream(0), A[0], W_NUMVAR, 1200); return true; }
B(b_writeq) { emit(out_stream(0), A[0], W_NUMVAR | W_QUOTE, 1200); return true; }
B(b_print) { emit(out_stream(0), A[0], W_NUMVAR | W_QUOTE, 1200); return true; }
B(b_write_t) /* '$write'(S, T, Flags, Prec) */ { emit(out_stream(ARG(0) == NIL ? 0 : A[0]), A[1], get_int(A[2]), get_int(A[3])); return true; }
B(b_nl) { chk_type(out_stream(0), false); sput(out_stream(0), "\n", 1); return true; }
B(b_nl1) { chk_type(out_stream(A[0]), false); sput(out_stream(A[0]), "\n", 1); return true; }
static bool putch(Stream *s, Word w) { chk_type(s, false); DEREF(w); char t[4]; if (is_var(w)) inst_err(); int c; if (is_atom(w)) { if ((size_t)u8_get(ANAME(w), &c) != ALEN(w) || !ALEN(w)) type_err("character", w); } else { if (!is_num(w)) type_err("character", w); c = get_int(w); if (c < 0) rep_err("character_code"); } sput(s, t, u8_put(t, c)); return true; }
B(b_put) { return putch(out_stream(0), A[0]); }
B(b_put2) { return putch(out_stream(A[0]), A[1]); }
B(b_tab) { Int n = get_int(eval(A[1])); Stream *s = out_stream(ARG(0) == NIL ? 0 : A[0]); while (n-- > 0) sput(s, " ", 1); return true; }
static void chk_past(Stream *s) { if (s->past && s->eofact == 1) perm_err("input", "past_end_of_stream", mkstream(s - streams)); }
B(b_getc) /* '$getc'(S, Code, Peek) */ {
    Stream *s = in_stream(ARG(0) == NIL ? 0 : A[0]); bool peek = ARG(2) == MKINT(1); chk_type(s, ARG(3) == MKINT(1)); if (s->tty) fflush(stdout);
    chk_past(s); int c = sgetc(s); if (peek) sungetc(s, c); else if (c < 0 && !s->tty) s->past = s->eofact != 2; return RET(1, MKINT(c));
}
B(b_put_byte) { Stream *s = out_stream(ARG(0) == NIL ? 0 : A[0]); Int b = get_int(A[1]); chk_type(s, true); char c = b; sput(s, &c, 1); return true; }
/* position is byte offset, line, column, count of chars */
static Word posterm(Stream *s)
{
    long o = s->f ? ftell(s->f) : 0; char t[4]; for (int i = 0; i < s->npb; i++) if (s->pb[i] >= 0) o -= s->binary ? 1 : u8_put(t, s->pb[i]);
    return mkstr(functor(atom_s("$position"), 4), MKINT(o), MKINT(s->line), MKINT(s->col), MKINT(s->pos));
}
B(b_set_pos)
{
    Stream *s = any_stream(A[0]); Word p = ARG(1); if (is_var(p)) inst_err();
    if (TAG(p) != STR || *PTR(p) != functor(atom_s("$position"), 4)) dom_err("stream_position", p);
    if (!s->repos) perm_err("reposition", "stream", A[0]);
    s->npb = 0; s->past = false; fseek(s->f, get_int(PTR(p)[1]), SEEK_SET); s->line = get_int(PTR(p)[2]); s->col = get_int(PTR(p)[3]); s->pos = get_int(PTR(p)[4]); return true;
}
B(b_streams) { Word l = NIL; for (int i = 256; i-- > 0;) if (streams[i].used) l = mkcons(mkstream(i), l); return RET(0, l); }
static Word prop(const char *n, Word v) { return mkstr(functor(atom_s(n), 1), v); }
B(b_sprops)
{
    Stream *s = any_stream(A[0]); bool in = s->mode == atom_s("read"); Word l = mkcons(atom_s(in ? "input" : "output"), NIL);
    l = mkcons(prop("mode", s->mode), l); if (s->alias) l = mkcons(prop("alias", s->alias), l); if (s->name) l = mkcons(prop("file_name", s->name), l);
    l = mkcons(prop("type", atom_s(s->binary ? "binary" : "text")), l); l = mkcons(prop("reposition", s->repos ? ATOM(true) : ATOM(false)), l);
    static const char *ea[] = { "eof_code", "error", "reset" }; l = mkcons(prop("eof_action", atom_s(ea[s->eofact])), l);
    if (in) l = mkcons(prop("end_of_stream", atom_s(s->past ? "past" : !s->tty && s - streams > 2 && speekc(s) < 0 ? "at" : "not")), l);
    if (s->repos) l = mkcons(prop("position", posterm(s)), l);
    return RET(1, l);
}
B(b_char_conv) { Word a = ARG(0), b = ARG(1); int x, y; u8_get(ANAME(a), &x); u8_get(ANAME(b), &y); if (x < 256) conv_tab[x] = y; return true; }
B(b_get_conv) { int x; u8_get(ANAME(ARG(0)), &x); char t[4]; return RET(1, atom_n(t, u8_put(t, x < 256 && conv_tab[x] ? conv_tab[x] : x))); }
B(b_read) /* '$read'(S, T, Names, Vars, Singles, Line) */
{ Stream *s = in_stream(ARG(0) == NIL ? 0 : A[0]); if (s->tty) fflush(stdout); chk_type(s, false); chk_past(s); Word t = read_term(s); if (t == ATOM(eof) && !s->tty) s->past = s->eofact != 2; return RET(1, t) && RET(2, read_names) && RET(3, read_vars) && RET(4, read_single) && RET(5, MKINT(read_line)); }
/* output to text */
static Buf cap[16]; static int ncap, capold[16];
B(b_ffloat)	/* '$ffloat'(X, Digits, Kind, Atom) */
{
    Word x = ARG(0); int d = get_int(A[1]); char f[8], *s; const char *k = ANAME(ARG(2));
    if (*k == 'f' && is_int(x)) {	/* exact */
	Buf b = { 0 }; num_str(&b, x); if (d) { bputs(&b, "."); while (d--) bputs(&b, "0"); } Word r = atom_n(b.s, b.n); free(b.s); return RET(3, r); }
    snprintf(f, 8, "%%.*%c", *k); int n = snprintf(NULL, 0, f, d, fval(x)); s = malloc(n + 1); snprintf(s, n + 1, f, d, fval(x)); Word r = atom_n(s, n); free(s); return RET(3, r);
}
B(b_fillpad)	/* '$fillpad'(FillPoints, Pad): insert pad characters to current capture */
{
    Buf *b = streams[cur_out].out; Int pad = get_int(A[1]); Word l = ARG(0); int n = list_len(l), i = 0, extra = pad % n; long col = streams[cur_out].col;
    /* points are from right to left. rest goes to the last (right) */
    for (; TAG(l) == LST; l = deref(PTR(l)[1]), i++) {
	Word e = deref(PTR(l)[0]); int c = get_int(PTR(e)[1]); long at = IVAL(deref(PTR(e)[2])); Int k = pad / n + (i < extra);
	/* byte offset of column at in the last line */
	size_t s = b->n; while (s && b->s[s - 1] != '\n') s--;
	long base = col - (long)u8_len(b->s + s, b->n - s); size_t o = s; int ch; for (long q = base; q < at && o < b->n; q++) o += u8_get(b->s + o, &ch);
	Buf t = { 0 }; bput(&t, b->s + o, b->n - o); b->n = o; for (Int j = 0; j < k; j++) bputc(b, c); bput(b, t.s, t.n); free(t.s);
	col += k;
    }
    streams[cur_out].col = col; return true;
}
B(b_cap_on) { if (ncap == 16) res_err("nested_output"); int i = new_stream(); cap[ncap].n = 0; bput(&cap[ncap], "", 0); streams[i].out = &cap[ncap]; streams[i].mode = atom_s("append"); if (ARG(0) == MKINT(1)) streams[i].col = streams[cur_out].col; capold[ncap++] = cur_out; cur_out = i; return true; }
B(b_cap_off) { ncap--; streams[cur_out].used = false; cur_out = capold[ncap]; return RET(0, atom_n(cap[ncap].s, cap[ncap].n)); }

/* ---- system ---- */
B(b_halt) { Int c = get_int(A[0]); fflush(NULL); exit(c); }
B(b_throw) { Word t = ARG(0); if (is_var(t)) inst_err(); throw_term(t); }
B(b_stat)
{
    const char *k = ANAME(get_atom(A[0])); struct timeval tv;
    if (!strcmp(k, "cputime")) return RET(1, mkflt((double)clock() / CLOCKS_PER_SEC));
    if (!strcmp(k, "runtime")) return RET(1, MKINT((Int)((double)clock() * 1000 / CLOCKS_PER_SEC)));
    if (!strcmp(k, "walltime")) { gettimeofday(&tv, NULL); return RET(1, MKINT(tv.tv_sec * 1000L + tv.tv_usec / 1000)); }
    if (!strcmp(k, "inferences")) return RET(1, MKINT(M.inf));
    if (!strcmp(k, "heap")) return RET(1, MKINT((M.H - M.heap) * 8));
    if (!strcmp(k, "stack")) return RET(1, MKINT((M.E - M.stack) * 8));
    if (!strcmp(k, "trail")) return RET(1, MKINT((M.TR - M.trail) * 8));
    if (!strcmp(k, "garbage_collection")) return RET(1, mkcons(MKINT(gc_count), mkcons(MKINT(gc_freed), mkcons(MKINT(gc_ms / 1000), NIL))));
    if (!strcmp(k, "atoms")) return RET(1, MKINT(natoms));
    dom_err("statistics_key", ARG(0));
}
B(b_get_time) { struct timeval tv; gettimeofday(&tv, NULL); return RET(0, mkflt(tv.tv_sec + tv.tv_usec / 1e6)); }
B(b_det) /* '$choice'(X): number of choice stack position */ { return RET(0, MKINT((char *)M.B - M.cstack)); }
B(b_system) { boot = false; for (size_t i = 0; i < nfunctors; i++) if (functors[i].pred && functors[i].pred->kind != P_UNDEF) functors[i].pred->builtin = true; return true; }
B(b_library) /* predicate that user can redefine */ { Word f = ARG(0); get_pred(functor(deref(PTR(f)[1]), IVAL(deref(PTR(f)[2]))))->builtin = false; get_pred(functor(deref(PTR(f)[1]), IVAL(deref(PTR(f)[2]))))->file = -1; return true; }
B(b_getenv) { char *s = getenv(ANAME(get_atom(A[0]))); return s && RET(1, atom_s(s)); }
B(b_exists) { FILE *f = fopen(text(A[0], "text")->s, "r"); if (!f) return false; fclose(f); return true; }
B(b_gc) { M.hlim = M.heap; return true; }	/* at next call */
B(b_tty) { return streams[0].tty; }

void init_builtins(void)
{
    static const struct { const char *n; int a; CFun f; } d[] = {
	{"=",2,b_unify},{"unify_with_occurs_check",2,b_unify_oc},{"\\=",2,b_nunify},{"var",1,t_var},{"nonvar",1,t_nonvar},{"atom",1,t_atom},
	{"integer",1,t_integer},{"atomic",1,t_atomic},{"compound",1,t_compound},{"number",1,t_number},{"callable",1,t_callable},{"float",1,t_float},
	{"ground",1,t_ground},{"is_list",1,t_list},{"==",2,c_eq},{"\\==",2,c_ne},{"@<",2,c_lt},{"@>",2,c_gt},{"@=<",2,c_le},{"@>=",2,c_ge},
	{"=:=",2,n_eq},{"=\\=",2,n_ne},{"<",2,n_lt},{">",2,n_gt},{"=<",2,n_le},{">=",2,n_ge},{"is",2,b_is},{"compare",3,b_compare},
	{"functor",3,b_functor},{"=..",2,b_univ},{"copy_term",2,b_copy},{"term_variables",2,b_tvars},{"msort",2,b_msort},{"sort",2,b_sort},
	{"keysort",2,b_keysort},{"sort",4,b_sort4},{"$len",3,b_length0},{"$mklist",2,b_mklist},{"atom_length",2,b_atom_length},
	{"atom_codes",2,b_atom_codes},{"atom_chars",2,b_atom_chars},{"char_code",2,b_char_code},{"number_codes",2,b_number_codes},
	{"number_chars",2,b_number_chars},{"atom_number",2,b_atom_number},{"$concat",3,b_concat},{"upcase_atom",2,b_upcase},{"downcase_atom",2,b_downcase},
	{"term_to_atom",2,b_term_to_atom},{"$parse",3,b_parse},{"asserta",1,b_asserta},{"assertz",1,b_assertz},{"assert",1,b_assertz},{"$add",1,b_add_clause},
	{"$load_id",1,b_load_id},{"$cur_load",1,b_cur_load},{"$dynamic",1,b_dynamic},{"$erase",1,b_erase},{"abolish",1,b_abolish},{"retractall",1,b_retractall},
	{"$pred",3,b_pred_info},{"$preds",2,b_preds},{"$fa_new",1,b_fa_new},{"$fa_add",2,b_fa_add},{"$fa_get",3,b_fa_get},{"nb_setval",2,b_nb_set},
	{"nb_getval",2,b_nb_get},{"$op",3,b_op},{"$ops",1,b_ops},{"$optype",4,b_optype},{"$flag",2,b_flag},{"current_input",1,b_cur_in},{"current_output",1,b_cur_out},
	{"set_input",1,b_set_in},{"set_output",1,b_set_out},{"$open",5,b_open},{"$put_byte",2,b_put_byte},{"set_stream_position",2,b_set_pos},{"$streams",1,b_streams},{"$sprops",2,b_sprops},{"$char_conv",2,b_char_conv},{"$get_conv",2,b_get_conv},{"close",1,b_close},{"flush_output",1,b_flush},{"$stream_info",6,b_stream_info},
	{"write",1,b_write},{"writeq",1,b_writeq},{"print",1,b_print},{"$write",4,b_write_t},{"nl",0,b_nl},{"nl",1,b_nl1},{"$put",1,b_put},{"$put",2,b_put2},
	{"$tab",2,b_tab},{"$getc",4,b_getc},{"$read",6,b_read},{"$ffloat",4,b_ffloat},{"$fillpad",2,b_fillpad},{"$cap_on",1,b_cap_on},{"$cap_off",1,b_cap_off},{"halt",1,b_halt},{"throw",1,b_throw},
	{"$stat",2,b_stat},{"get_time",1,b_get_time},{"$choice",1,b_det},{"$system",0,b_system},{"$library",1,b_library},{"getenv",2,b_getenv},{"exists_file",1,b_exists},{"$tty",0,b_tty},{"garbage_collect",0,b_gc},
    };
    for (size_t i = 0; i < sizeof d / sizeof *d; i++) defdet(d[i].n, d[i].a, d[i].f);
    defnd("arg", 3, b_arg); defnd("$split", 3, b_split); defnd("sub_atom", 5, b_sub_atom); defnd("$clause", 3, b_clause); M.pclause = get_pred(functor(atom_s("$clause"), 3));
}
