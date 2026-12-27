/* reader: clause is tokenized first, then parsed by operator precedence */
#include "tp.h"
int fl_iso = 0;
int fl_dq = 0;			/* 0 codes 1 chars 2 atom */
Word read_names, read_vars, read_single; long read_line;
enum { T_ATM, T_QATM, T_VARN, T_NUM, T_STR, T_BQ, T_PUNC, T_END, T_EOF_ };
typedef struct { int t; Word v; bool lay, fun; size_t s, n; } Tok;	/* lay: layout before. fun: '(' follows */
static Tok *tk; static size_t ntk, captk, ip;
static Buf tb;			/* text of strings and names */
static const char *serr;
typedef struct { size_t s, n; Word v; int cnt; } VarN;
static VarN *vn; static size_t nvn, capvn;

static bool symch(int c) { return c > 0 && c < 128 && strchr("+-*/\\^<>=~:.?@#&$", c); }
static bool alnum(int c) { return c == '_' || (c >= '0' && c <= '9') || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c >= 0xaa; }
static bool upper(int c) { return c == '_' || (c >= 'A' && c <= 'Z'); }
static bool space(int c) { return c == ' ' || (c >= 9 && c <= 13) || c == 0xa0 || c == 0x3000; }
static Tok *add(int t, Word v)
{
    if (ntk == captk) tk = realloc(tk, (captk = captk ? captk * 2 : 256) * sizeof *tk);
    tk[ntk] = (Tok){ t, v, false, false, 0, 0 }; return &tk[ntk++];
}
static int hexv(int c) { return c >= '0' && c <= '9' ? c - '0' : c >= 'a' && c <= 'z' ? c - 'a' + 10 : c >= 'A' && c <= 'Z' ? c - 'A' + 10 : 99; }
/* one char of quoted. -1 end quote, -2 error, -3 nothing (continuation) */
static int qchar(Stream *s, int q)
{
    int c = sgetc(s);
    if (c < 0) { serr = "end_of_file_in_quoted"; return -2; }
    if (c == q) { if (speekc(s) == q) { sgetc(s); return q; } return -1; }
    if (c == '\n') { serr = "newline_in_quoted"; return -2; }
    if (c != '\\') { if (fl_iso && c < 32) { serr = "illegal_character"; return -2; } return c; }
    c = sgetc(s);
    if (fl_iso && (c == 'e' || c == 's' || c == 'u' || c == 'U')) { serr = "undefined_char_escape"; return -2; }
    switch (c) {
    case 'n': return 10; case 't': return 9; case 'r': return 13; case 'a': return 7; case 'b': return 8; case 'f': return 12;
    case 'v': return 11; case 'e': return 27; case 's': return ' '; case '0' ... '7': case 'x': {
	int base = c == 'x' ? 16 : 8; long v = c == 'x' ? 0 : c - '0'; int k = c != 'x';
	while (hexv(speekc(s)) < base) { v = v * base + hexv(sgetc(s)); k++; if (v > 0x10ffff) { serr = "illegal_character_code"; return -2; } }
	if (!k) { serr = "undefined_char_escape(x)"; return -2; }
	if (speekc(s) == '\\') sgetc(s); else { serr = "undefined_char_escape"; return -2; }
	return v; }
    case 'u': case 'U': { long v = 0; for (int i = c == 'u' ? 4 : 8; i; i--) { int h = hexv(sgetc(s)); if (h > 15) { serr = "illegal_escape_sequence"; return -2; } v = v * 16 + h; } return v; }
    case '\n': return -3;
    case 'c': if (fl_iso) break; for (int d; (d = speekc(s)) == ' ' || (d >= 9 && d <= 13);) sgetc(s); return -3;	/* skip white space */
    case '\\': case '\'': case '"': case '`': return c;
    }
    serr = "undefined_char_escape"; return -2;
}
static bool quoted(Stream *s, int q, Tok *t)
{
    t->s = tb.n;
    for (;;) { int c = qchar(s, q); if (c == -1) break; if (c == -2) return false; if (c != -3) bputc(&tb, c); }
    t->n = tb.n - t->s; return true;
}
static bool digits(Stream *s, int base, Buf *b)
{
    bool any = b->n > 0;
    for (;;) {
	int c = sgetc(s);
	if (hexv(c) < base) { bputc(b, c); any = true; }
	else if (c == '_' && any && !fl_iso) { int d = speekc(s); if (hexv(d) < base) continue; sungetc(s, c); return any; }
	else { sungetc(s, c); return any; }
    }
}
static bool number(Stream *s, int c)
{
    static Buf b; b.n = 0; bputc(&b, c);
    if (c == '0') {
	int d = sgetc(s);
	if (d == '\'') {
	    int e = sgetc(s);
	    if (e == '\'') { if (speekc(s) == '\'') { sgetc(s); add(T_NUM, MKINT('\'')); return true; } if (!fl_iso) { add(T_NUM, MKINT('\'')); return true; } sungetc(s, e); sungetc(s, d); goto dec; }
	    if (e == '\\') { if (speekc(s) == '\n') { sungetc(s, e); sungetc(s, d); goto dec; }	/* 0 '\<newline>...' */
		sungetc(s, e); int v = qchar(s, -5); if (v < 0) return false; add(T_NUM, MKINT(v)); return true; }
	    if (e < 0 || e == '\n' || (fl_iso && e < 32)) { serr = "illegal_number"; return false; }
	    add(T_NUM, MKINT(e)); return true;
	}
	int base = d == 'x' ? 16 : d == 'o' ? 8 : d == 'b' ? 2 : 0;
	if (base && hexv(speekc(s)) < base) { b.n = 0; digits(s, base, &b); add(T_NUM, parse_num(b.s, b.n, base)); return true; }
	sungetc(s, d);
    }
dec:
    digits(s, 10, &b); int d = sgetc(s);
    if (d == '\'' && b.n <= 2 && !fl_iso) {
	int r = atoi(b.s); if (r >= 2 && r <= 36 && hexv(speekc(s)) < r) { b.n = 0; digits(s, r, &b); add(T_NUM, parse_num(b.s, b.n, r)); return true; }
    }
    if (d == ' ' && !fl_iso && b.n <= 3) {	/* 1 000 000 */
	while (d == ' ') {
	    int x[3], k = 0; while (k < 3 && hexv(speekc(s)) < 10) x[k++] = sgetc(s);
	    int z = speekc(s); bool ok = k == 3 && !(z >= 0 && alnum(z));
	    if (!ok) while (k > 0) sungetc(s, x[--k]);
	    if (!ok) break;
	    for (int i = 0; i < 3; i++) bputc(&b, x[i]);
	    d = sgetc(s);
	}
	sungetc(s, d); add(T_NUM, parse_num(b.s, b.n, 10)); return true;
    }
    if (d == 'r' && !fl_iso && hexv(speekc(s)) < 10) {	/* 1r3 */
	bputc(&b, 'r'); digits(s, 10, &b); Word w = parse_rat(b.s, b.n); if (!w) { serr = "illegal_number"; return false; }
	add(T_NUM, w); return true;
    }
    if ((d == 'e' || d == 'E') && !fl_iso) {	/* 1e10 */
	int x = sgetc(s), y = speekc(s);
	if ((x >= '0' && x <= '9') || ((x == '+' || x == '-') && y >= '0' && y <= '9')) {
	    bputc(&b, '.'); bputc(&b, '0'); bputc(&b, 'e'); bputc(&b, x); digits(s, 10, &b);
	    Word w = parse_num(b.s, b.n, 0); if (!w) { serr = "illegal_number"; return false; }
	    add(T_NUM, w); return true;
	}
	sungetc(s, x);
    }
    if (d == '.') {
	int e = speekc(s);
	if (e >= '0' && e <= '9') {
	    bputc(&b, '.'); digits(s, 10, &b); d = sgetc(s);
	    if (d == 'e' || d == 'E') {
		int x = sgetc(s);
		if (x >= '0' && x <= '9') { bputc(&b, 'e'); bputc(&b, x); digits(s, 10, &b); }
		else if (x == '+' || x == '-') {
		    if (hexv(speekc(s)) < 10) { bputc(&b, 'e'); bputc(&b, x); digits(s, 10, &b); } else { sungetc(s, x); sungetc(s, d); }
		} else { sungetc(s, x); sungetc(s, d); }
	    } else sungetc(s, d);
	    if (!fl_iso && (speekc(s) == 'I' || speekc(s) == 'N')) {	/* 1.0Inf 1.5NaN */
		int x[3]; for (int i = 0; i < 3; i++) x[i] = sgetc(s); bool in = x[0] == 'I' && x[1] == 'n' && x[2] == 'f', na = x[0] == 'N' && x[1] == 'a' && x[2] == 'N';
		if ((in || na) && !alnum(speekc(s))) { add(T_NUM, mkflt(in ? __builtin_inf() : __builtin_nan(""))); return true; }
		for (int i = 3; i-- > 0;) sungetc(s, x[i]);
	    }
	    Word w = parse_num(b.s, b.n, 0); if (!w) { serr = "illegal_number"; return false; }
	    add(T_NUM, w); return true;
	}
    }
    sungetc(s, d); add(T_NUM, parse_num(b.s, b.n, 10)); return true;
}
/* read tokens until end. false = syntax error */
/* char_conversion is for text out of quotes */
static inline int conv(int c) { return fl_conv && c >= 0 && c < 256 && conv_tab[c] ? conv_tab[c] : c; }
static inline int cget(Stream *s) { return conv(sgetc(s)); }
static inline int cpeek(Stream *s) { return conv(speekc(s)); }
static bool tokenize(Stream *s)
{
    bool lay = false;
    for (;;) {
	int c = cget(s); size_t k = ntk;
	if (c < 0) { add(ntk ? T_END : T_EOF_, 0); if (ntk > 1) { serr = "end_of_file"; return false; } return true; }
	if (space(c)) { lay = true; continue; }
	if (c == '%') { while (c >= 0 && c != '\n') c = cget(s); lay = true; continue; }
	if (c == '/' && cpeek(s) == '*') {
	    cget(s); int p = 0;
	    while ((c = cget(s)) >= 0 && !(p == '*' && c == '/')) p = c;
	    if (c < 0) { serr = "end_of_file_in_block_comment"; return false; }
	    lay = true; continue;
	}
	if (!ntk) read_line = s->line;
	if (c >= '0' && c <= '9') { if (!number(s, c)) return false; }
	else if (c == '"' || c == '`' || c == '\'') {
	    add(c == '"' ? T_STR : c == '`' ? T_BQ : T_QATM, 0);
	    if (fl_iso && c == '`') { serr = "illegal_character"; return false; }
	    if (!quoted(s, c, &tk[k])) return false;
	    if (c == '\'') tk[k].v = atom_n(tb.n ? tb.s + tk[k].s : "", tk[k].n);
	} else if (alnum(c)) {
	    size_t b = tb.n; bool u = upper(c); bputc(&tb, c);
	    while (alnum(cpeek(s))) bputc(&tb, cget(s));
	    Tok *t = add(u ? T_VARN : T_ATM, 0); t->s = b; t->n = tb.n - b; if (!u) t->v = atom_n(tb.s + b, t->n);
	} else if (strchr("()[]{},|", c)) {
	    if (c == '|' && cpeek(s) == '|') { cget(s); add(T_ATM, atom_s("||")); } else add(T_PUNC, c);
	} else if (c == '!') add(T_ATM, ATOM(cut));
	else if (c == ';') add(T_ATM, ATOM(semi));
	else if (symch(c)) {
	    if (c == '.') { int d = cpeek(s); if (d < 0 || space(d) || d == '%') { add(T_END, 0)->lay = lay; return true; } }
	    size_t b = tb.n; bputc(&tb, c);
	    while (symch(cpeek(s))) bputc(&tb, cget(s));
	    Word a = atom_n(tb.s + b, tb.n - b); add(T_ATM, a);
	} else { serr = "illegal_character"; return false; }
	tk[k].lay = lay; tk[k].fun = cpeek(s) == '('; lay = false;
    }
}
/* ---- parser ---- */
#define FAILP(m) do { if (!serr) serr = m; return false; } while (0)
static bool parse(int max, Word *r, int *pr);
static bool punc(int c) { return tk[ip].t == T_PUNC && tk[ip].v == (Word)c; }
static bool expect(int c) { if (punc(c)) { ip++; return true; } if (!serr) serr = "illegal_start_of_term"; return false; }
static bool termstart(void)	/* token can start a term? */
{ Tok *t = &tk[ip]; return t->t < T_PUNC || (t->t == T_PUNC && (t->v == '(' || t->v == '[' || t->v == '{')); }
static Word var_of(Tok *t)
{
    if (t->n == 1 && tb.s[t->s] == '_') return mkvar();
    for (size_t i = 0; i < nvn; i++) if (vn[i].n == t->n && !memcmp(tb.s + vn[i].s, tb.s + t->s, t->n)) { vn[i].cnt++; return vn[i].v; }
    if (nvn == capvn) vn = realloc(vn, (capvn = capvn ? capvn * 2 : 64) * sizeof *vn);
    vn[nvn++] = (VarN){ t->s, t->n, mkvar(), 1 }; return vn[nvn - 1].v;
}
/* operator as atom needs () when it is an operand (strict only). alone in () {} or as argument it is allowed */
static bool lone(const char *next)
{
    Tok *t = &tk[ip], *u = t + 1;
    if ((t->t != T_ATM && t->t != T_QATM) || t->fun || *next == 0) return false;
    return u->t == T_END ? strchr(next, '.') != NULL : u->t == T_PUNC && strchr(next, (int)u->v);
}
/* f(a:-b) and [a:-b]: SWI accepts operators above 999 as argument, where ',' (and '|' in list) ends it */
static int stopc;	/* 1: ',' ends term, 2: '|' too */
static bool term(int max, Word *r, int *p, const char *next) { if (lone(next)) { *r = tk[ip++].v; *p = 0; return true; } int s = stopc; stopc = 0; if (max == 999 && !fl_iso) { stopc = next[1] == ')' ? 1 : 2; max = 1200; } bool ok = parse(max, r, p); stopc = s; return ok; }
static bool args(Word name, Word *r)	/* after '(' */
{
    Word sm[16], *a = sm; size_t n = 0, cap = 16; int p; bool ok = true;
    for (;;) {
	Word w; if (!term(999, &w, &p, ",)")) { ok = false; break; }
	if (n == cap) { Word *b = malloc(cap * 2 * 8); memcpy(b, a, n * 8); if (a != sm) free(a); a = b; cap *= 2; }
	a[n++] = w;
	if (punc(',')) { ip++; continue; }
	if (!punc(')')) { if (!serr) serr = "cannot_start_term"; ok = false; }
	ip++; break;
    }
    if (ok && n > MAXARITY) { serr = "max_arity"; ok = false; }
    if (ok) {
	if (n == 2 && name == ATOM(dot)) *r = mkcons(a[0], a[1]);
	else { need(n + 1); Word *h = M.H; M.H += n + 1; h[0] = functor(name, n); memcpy(h + 1, a, n * 8); *r = MK(h, STR); }
    }
    if (a != sm) free(a);
    return ok;
}
static bool list(Word *r)	/* after '[' */
{
    Word *a = NULL, tail = NIL; size_t n = 0, cap = 0; int p; bool ok = true;
    for (;;) {
	Word w; if (!term(999, &w, &p, ",|]")) { ok = false; break; }
	if (n == cap) a = realloc(a, (cap = cap ? cap * 2 : 16) * 8);
	a[n++] = w;
	if (punc(',')) { ip++; continue; }
	if (punc('|')) { ip++; ok = term(999, &tail, &p, "]"); }
	if (ok) ok = expect(']');
	break;
    }
    if (ok) *r = mklist(a, n, tail);
    free(a); return ok;
}
static bool is_infix(void)
{
    Tok *t = &tk[ip];
    if (t->t == T_PUNC) return t->v == ',' || t->v == '|';
    if (t->t == T_ATM || t->t == T_QATM) { OpDef *o = get_op(t->v); return o->inf || o->post; }
    return false;
}
static bool prim(int max, Word *r, int *pr)
{
    check_c();
    Tok t = tk[ip++]; *pr = 0;
    switch (t.t) {
    case T_NUM: *r = t.v; return true;
    case T_VARN: *r = var_of(&t); return true;
    case T_STR: *r = fl_dq == 0 ? mkcodes(tb.s + t.s, t.n, NIL) : fl_dq == 1 ? mkchars(tb.s + t.s, t.n, NIL) : fl_dq == 3 ? mkstg(tb.n ? tb.s + t.s : "", t.n) : atom_n(tb.n ? tb.s + t.s : "", t.n); return true;
    case T_BQ: *r = mkcodes(tb.s + t.s, t.n, NIL); return true;
    case T_PUNC: {
	int p;
	if (t.v == '(') return term(1200, r, &p, ")") && expect(')');
	if (t.v == '[') {
	    if (punc(']')) { t.fun = tk[ip].fun; ip++; t.v = NIL; goto atom; }
	    return list(r);
	}
	if (t.v == '{') {
	    if (punc('}')) { t.fun = tk[ip].fun; ip++; t.v = ATOM(curly); goto atom; }
	    Word w; if (!term(1200, &w, &p, "}") || !expect('}')) return false;
	    *r = mkstr(F_curly, w); return true;
	}
	FAILP("illegal_start_of_term"); }
    case T_END: case T_EOF_: ip--; FAILP("unexpected_end_of_clause");
    }
atom:
    if (t.fun) { ip++; return args(t.v, r); }
    if (t.t != T_PUNC && t.v == ATOM(minus) && tk[ip].t == T_NUM) {	/* also with layout: - 1 */ *r = ar1(1, tk[ip++].v); return true; }
    OpDef *o = get_op(t.v);
    if (o->pre && t.t != T_PUNC) {
	size_t save = ip; Word *h = M.H; int p = o->pre, am, q; Word w;
	if (termstart()) {
	    bool inf = is_infix() && !tk[ip].fun;
	    if (inf) {	/* e.g. "- = x": is operand after the infix operator? */
		OpDef *n = get_op(tk[ip].v); ip++; bool ts = termstart(); ip--;
		if (ts && !n->pre) goto plain;
	    }
	    if (p > max) goto plain;
	    am = o->tpre == FY ? p : p - 1;
	    if (parse(am, &w, &q)) { *r = mkstr(functor(t.v, 1), w); *pr = p; return true; }
	    size_t e = ip; const char *se = serr; ip = save; M.H = h; serr = NULL;
	    if (!is_infix()) { ip = e; serr = se; return false; }
	}
    }
plain:
    if (fl_iso && t.t != T_PUNC && (o->pre || o->inf || o->post)) FAILP("operator_as_operand");
    *r = t.v;
    return true;
}
static bool parse(int max, Word *r, int *pr)
{
    Word l; int lp;
    if (!prim(max, &l, &lp)) return false;
    for (;;) {
	Tok *t = &tk[ip]; Word n;
	if (t->t == T_PUNC && t->v == ',') { if (stopc) break; n = ATOM(comma); }
	else if (t->t == T_PUNC && t->v == '|') { if (stopc == 2) break; n = ATOM(bar); }
	else if (t->t == T_ATM || t->t == T_QATM) n = t->v;
	else break;
	OpDef *o = get_op(n);
	if (o->inf) {
	    int p = o->inf, la = o->tinf == YFX ? p : p - 1, ra = o->tinf == XFY ? p : p - 1;
	    if (p <= max && lp <= la) {
		size_t save = ip; Word *h = M.H; Word w; int q; ip++;
		if (parse(ra, &w, &q)) {
		    l = n == ATOM(dot) ? mkcons(l, w) : mkstr(functor(n, 2), l, w); lp = p; continue;
		}
		if (!o->post) return false;
		ip = save; M.H = h; serr = NULL;
	    }
	}
	if (o->post) {
	    int p = o->post, la = o->tpost == YF ? p : p - 1;
	    if (p <= max && lp <= la) { ip++; l = mkstr(functor(n, 1), l); lp = p; continue; }
	}
	break;
    }
    *r = l; *pr = lp; return true;
}
Word read_term(Stream *s)
{
    ntk = ip = nvn = 0; tb.n = 0; serr = NULL; read_line = s->line;
    Word r; int p;
    if (!tokenize(s)) {
	/* skip to end of clause */
	int c, q = ' '; if (strcmp(serr, "end_of_file"))
	while ((c = sgetc(s)) >= 0) { if (space(c) && q == '.') break; q = c; }
	read_names = read_vars = read_single = NIL; syntax_err(serr);
    }
    read_names = read_vars = read_single = NIL;
    if (tk[0].t == T_EOF_) return ATOM(eof);
    if (!term(1200, &r, &p, ".") || tk[ip].t != T_END) syntax_err(serr ? serr : "operator_expected");
    for (size_t i = nvn; i-- > 0;) {
	Word e = mkstr(F_eq, atom_n(tb.s + vn[i].s, vn[i].n), vn[i].v);
	read_names = mkcons(e, read_names); read_vars = mkcons(vn[i].v, read_vars);
	if (vn[i].cnt == 1 && tb.s[vn[i].s] != '_') read_single = mkcons(e, read_single);
    }
    return r;
}
Word parse_string(const char *p, size_t n)
{
    Buf b = { 0 }; bput(&b, p, n); bputs(&b, " .\n"); Stream s = { .mem = b.s, .mlen = b.n, .line = 1, .used = true };
    jmp_buf jb, *old = M.jb; M.jb = &jb;
    if (setjmp(jb)) { M.jb = old; free(b.s); longjmp(*old, 1); }
    Word r = read_term(&s); M.jb = old; free(b.s); return r;
}
