/* writer */
#include "tp.h"
static bool symch(int c) { return c > 0 && c < 128 && strchr("+-*/\\^<>=~:.?@#&$", c); }
static bool alnum(int c) { return c == '_' || (c >= '0' && c <= '9') || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c >= 0x80; }
static bool solo(const char *s, size_t n)	/* no quote needed? */
{
    if (!n) return false;
    unsigned char c = s[0];
    if ((c >= 'a' && c <= 'z') || c >= 0xc3) {
	for (size_t i = 0; i < n; i++) if (!alnum((unsigned char)s[i])) return false;
	if (c >= 0x80) { int x; u8_get(s, &x); if (x == 0x3000 || x < 0xaa) return false; }
	return true;
    }
    if (symch(c)) { for (size_t i = 0; i < n; i++) if (!symch((unsigned char)s[i])) return false; return !(n == 1 && c == '.') && !(n >= 2 && s[0] == '/' && s[1] == '*'); }
    return !strcmp(s, "[]") || !strcmp(s, "!") || !strcmp(s, ";") || !strcmp(s, "{}");
}
/* put text. add space when it would join to the previous token */
static void tok(Buf *b, const char *s, size_t n)
{
    if (b->n && n) {
	unsigned char p = b->s[b->n - 1], c = s[0];
	if ((alnum(p) && alnum(c)) || (symch(p) && symch(c)) || (p == ',' && c != ' ' && 0)) bputc(b, ' ');
    }
    bput(b, s, n);
}
static void quoted(Buf *b, const char *s, size_t n, int q);
void write_atom(Buf *b, Word a, int fl)
{
    const char *s = ANAME(a); size_t n = ALEN(a);
    if (!(fl & W_QUOTE) || solo(s, n)) { tok(b, s, n); return; }
    if (b->n && b->s[b->n - 1] == '\'') bputc(b, ' ');
    quoted(b, s, n, '\'');
}
static void quoted(Buf *b, const char *s, size_t n, int q)
{
    bputc(b, q);
    for (size_t i = 0; i < n;) {
	int c, l = u8_get(s + i, &c);
	switch (c) {
	case '\'': bputs(b, q == '"' ? "'" : "\\'"); break; case '"': bputs(b, q == '"' ? "\\\"" : "\""); break; case '\\': bputs(b, "\\\\"); break; case '\n': bputs(b, "\\n"); break;
	case '\t': bputs(b, "\\t"); break; case 7: bputs(b, "\\a"); break; case 8: bputs(b, "\\b"); break;
	case 12: bputs(b, "\\f"); break; case 11: bputs(b, "\\v"); break; case 13: bputs(b, "\\r"); break;
	default: if (c < 32 || c == 127) { char t[16]; snprintf(t, 16, "\\%o\\", c); bputs(b, t); } else bput(b, s + i, l);
	}
	i += l;
    }
    bputc(b, q);
}
static void wt(Buf *b, Word t, int fl, int prec);
static void warg(Buf *b, Word t, int fl) { wt(b, t, fl, 999); }
static void open_par(Buf *b)
{ if (b->n) { unsigned char p = b->s[b->n - 1]; if (alnum(p) || p == '\'') bputc(b, ' '); } bputc(b, '('); }
/* would an operator of priority q after t be taken by the last operator of t? e.g. (fy 1) yf */
static bool absorb(Word t, int fl, int q)
{
    for (int last = 1200;;) {
	DEREF(t); if (TAG(t) != STR) return false;
	Word *p = PTR(t); int ar = FARITY(*p), pr, r; OpDef *o = get_op(FNAME(*p));
	if (*p == F_curly || ((fl & W_NUMVAR) && *p == F_var)) return false;
	if (ar == 2 && o->inf) { pr = o->inf; r = o->tinf == XFY ? pr : pr - 1; } else if (ar == 1 && o->pre) { pr = o->pre; r = o->tpre == FY ? pr : pr - 1; } else return false;
	if (pr > last) return false;	/* it is in () */
	if (r >= q) return true;
	t = p[ar]; last = r;
    }
}
static void left(Buf *b, Word t, int fl, int prec, int q);
static void operand(Buf *b, Word t, int fl, int prec)	/* atom that is an operator needs () */
{
    DEREF(t);
    if (TAG(t) == ATM && !(fl & W_IGNORE)) { OpDef *o = get_op(t); if (o->pre || o->inf || o->post) { bputc(b, '('); write_atom(b, t, fl); bputc(b, ')'); return; } }
    wt(b, t, fl, prec);
}
static void left(Buf *b, Word t, int fl, int prec, int q)
{ if (absorb(t, fl, q)) { open_par(b); wt(b, t, fl, 1200); bputc(b, ')'); } else operand(b, t, fl, prec); }
static Word cyc_name;
static int wmax, wdep;	/* option max_depth: 0 is no limit */
static void wt1(Buf *b, Word t, int fl, int prec);
static void wt(Buf *b, Word t, int fl, int prec)
{
    if (!wmax) { wt1(b, t, fl, prec); return; }
    int d = wdep; if (++wdep > wmax) tok(b, "...", 3); else wt1(b, t, fl, prec);
    wdep = d;
}
static void wt1(Buf *b, Word t, int fl, int prec)
{
    check_c(); DEREF(t);
    char tmp[64];
    switch (TAG(t)) {
    case REF: snprintf(tmp, 64, "_G%lu", (unsigned long)((Word *)t - M.heap)); tok(b, tmp, strlen(tmp)); return;
    case INT: case BOX: if (is_stg(t)) { if (fl & W_QUOTE) quoted(b, SPTR(t), SLEN(t), '"'); else bput(b, SPTR(t), SLEN(t)); return; } { Buf n = { 0 }; num_str(&n, t); tok(b, n.s, n.n); free(n.s); return; }
    case ATM: write_atom(b, t, fl); return;
    case LST: if ((fl & W_IGNORE) && fl_iso) { bputs(b, fl & W_QUOTE ? "'.'(" : ".("); warg(b, PTR(t)[0], fl); bputc(b, ','); warg(b, PTR(t)[1], fl); bputc(b, ')'); return; } {
	bputc(b, '[');
	for (;;) {
	    Word *p = PTR(t); warg(b, p[0], fl); t = deref(p[1]);
	    if (wmax && ++wdep >= wmax && t != NIL) { bputs(b, "|...]"); return; }
	    if (TAG(t) != LST) break;
	    bputc(b, ',');
	}
	if (t != NIL) { bputc(b, '|'); warg(b, t, fl); }
	bputc(b, ']'); return; }
    }
    Word *p = PTR(t), f = *p, n = FNAME(f); int ar = FARITY(f);
    if (n == cyc_name && ar == 1) { Word a = deref(p[1]); if (is_atom(a)) { tok(b, ANAME(a), ALEN(a)); return; } }
    if ((fl & W_NUMVAR) && f == F_var) {
	Word i = deref(p[1]);
	if (TAG(i) == INT && IVAL(i) >= 0) {
	    int k = snprintf(tmp, 64, "%c", (int)('A' + IVAL(i) % 26)); if (IVAL(i) >= 26) k += snprintf(tmp + k, 60, "%ld", (long)(IVAL(i) / 26));
	    tok(b, tmp, k); return; }
    }
    if ((fl & W_NAMES) && ar == 1 && n == atom_s("$varname")) { Word i = deref(p[1]); tok(b, ANAME(i), ALEN(i)); return; }
    if (!(fl & W_IGNORE)) {
	if (f == F_curly) { bputc(b, '{'); wt(b, p[1], fl, 1200); bputc(b, '}'); return; }
	OpDef *o = get_op(n);
	if (ar == 2 && o->inf) {
	    int q = o->inf, l = o->tinf == YFX ? q : q - 1, r = o->tinf == XFY ? q : q - 1; bool par = q > prec;
	    if (par) open_par(b);
	    left(b, p[1], fl, l, q);
	    if (n == ATOM(comma)) bputc(b, ',');
	    else if (n == ATOM(bar)) bputc(b, '|');
	    else {
		int c = (unsigned char)ANAME(n)[0];
		bool sp = alnum(c) || n == ATOM(arrow) || n == ATOM(neck) || n == ATOM(softarrow) || !strcmp(ANAME(n), "-->");
		if (n == ATOM(arrow) || n == ATOM(neck) || n == ATOM(softarrow)|| !strcmp(ANAME(n), "-->")) sp = false;
		if (sp || (fl & W_SPACE)) bputc(b, ' ');
		write_atom(b, n, fl);
		if (sp || (fl & W_SPACE)) bputc(b, ' ');
	    }
	    operand(b, p[2], fl, r);
	    if (par) bputc(b, ')');
	    return;
	}
	if (ar == 1 && o->pre) {
	    int q = o->pre, r = o->tpre == FY ? q : q - 1; bool par = q > prec;
	    if (par) open_par(b);
	    write_atom(b, n, fl);
	    Word a = deref(p[1]);
	    if (n == ATOM(minus)) {	/* - 1 is a number, so - (1). also - (a^2) */
		bool pp = is_num(a); if (pp) { Buf s = { 0 }; num_str(&s, a); pp = s.s[0] != '-'; free(s.s); }
		if (TAG(a) == STR && *PTR(a) != F_curly && !((fl & W_NUMVAR) && *PTR(a) == F_var)) { OpDef *x = get_op(FNAME(*PTR(a))); int k = FARITY(*PTR(a)); pp = (k == 2 && x->inf) || (k == 1 && x->post && !x->pre); }
		if (pp) { bputs(b, " ("); wt(b, a, fl, 1200); bputc(b, ')'); if (par) bputc(b, ')'); return; }
	    }
	    /* operand that begins with '(' must be separated */
	    size_t at = b->n; operand(b, a, fl, r);
	    if (b->n > at && b->s[at] == '(') { bputc(b, ' '); memmove(b->s + at + 1, b->s + at, b->n - at - 1); b->s[at] = ' '; }
	    if (par) bputc(b, ')');
	    return;
	}
	if (ar == 1 && o->post) {
	    int q = o->post, l = o->tpost == YF ? q : q - 1; bool par = q > prec;
	    if (par) open_par(b);
	    left(b, p[1], fl, l, q); write_atom(b, n, fl); if (par) bputc(b, ')');
	    return;
	}
    }
    write_atom(b, n, fl); bputc(b, '(');
    for (int i = 1; i <= ar; i++) { if (i > 1) bputc(b, ','); warg(b, p[i], fl); }
    bputc(b, ')');
}
void write_term(Buf *b, Word t, int flags, int prec) { wmax = flags >> 8; wdep = 0; flags &= 255; if (is_cyclic(t)) cyc_name = atom_s("$CYC"), t = cyc_factor(t, flags & W_NUMVAR); wt(b, t, flags, prec); }
