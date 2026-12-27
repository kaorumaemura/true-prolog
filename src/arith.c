/* arithmetic: small int 61 bit, big integer (GMP), double */
#include "tp.h"
#include <math.h>
#include <time.h>
#include <errno.h>
static mpz_t za, zb, zr, zq;
static gmp_randstate_t rs;
enum { O_ADD, O_SUB, O_MUL, O_DIV, O_IDIV, O_MOD, O_REM, O_FDIV, O_MIN, O_MAX, O_POW, O_CARET, O_SHR, O_SHL, O_AND, O_OR,
    O_XOR, O_ATAN2, O_GCD, O_COPYSIGN, O_TRUNCATE2, O_LOG2_, O_CMPFLAGS, O_NEXT, O_LCM, O_GETBIT, O_IADD, O_ISUB, O_IMUL };
enum { U_EVAL, U_NEG, U_ABS, U_SIGN, U_FLOAT, U_INTEGER, U_FIP, U_FFP, U_TRUNC, U_ROUND, U_CEIL, U_FLOOR, U_SIN, U_COS, U_TAN,
    U_ASIN, U_ACOS, U_ATAN, U_EXP, U_LOG, U_LOG2, U_SQRT, U_NOT, U_MSB, U_SUCC, U_RANDOM, U_RANDF, U_SINH, U_COSH, U_TANH,
    U_ASINH, U_ACOSH, U_ATANH, U_ERF, U_ERFC, U_LGAMMA, U_POPCOUNT };
enum { C_PI, C_E, C_INF, C_NAN, C_EPS, C_MAXTAG, C_MINTAG, C_CPU, C_REAL, C_RANDOM, C_RANDF, C_MAXI, C_MINI };
static struct { const char *n; int ar, op; } fns[] = {
    {"+",2,O_ADD},{"-",2,O_SUB},{"*",2,O_MUL},{"/",2,O_DIV},{"//",2,O_IDIV},{"mod",2,O_MOD},{"rem",2,O_REM},{"div",2,O_FDIV},
    {"min",2,O_MIN},{"max",2,O_MAX},{"**",2,O_POW},{"^",2,O_CARET},{">>",2,O_SHR},{"<<",2,O_SHL},{"/\\",2,O_AND},{"\\/",2,O_OR},
    {"xor",2,O_XOR},{"atan2",2,O_ATAN2},{"atan",2,O_ATAN2},{"gcd",2,O_GCD},{"lcm",2,O_LCM},{"$add",2,O_IADD},{"$sub",2,O_ISUB},{"$mul",2,O_IMUL},{"getbit",2,O_GETBIT},{"nexttoward",2,O_NEXT},{"erf",1,U_ERF},{"erfc",1,U_ERFC},{"lgamma",1,U_LGAMMA},{"popcount",1,U_POPCOUNT},{"copysign",2,O_COPYSIGN},{"truncate",1,U_TRUNC},
    {"+",1,U_EVAL},{"-",1,U_NEG},{"abs",1,U_ABS},{"sign",1,U_SIGN},{"float",1,U_FLOAT},{"integer",1,U_INTEGER},
    {"float_integer_part",1,U_FIP},{"float_fractional_part",1,U_FFP},{"round",1,U_ROUND},{"ceiling",1,U_CEIL},{"floor",1,U_FLOOR},
    {"sin",1,U_SIN},{"cos",1,U_COS},{"tan",1,U_TAN},{"asin",1,U_ASIN},{"acos",1,U_ACOS},{"atan",1,U_ATAN},{"exp",1,U_EXP},
    {"log",1,U_LOG},{"log2",1,U_LOG2},{"sqrt",1,U_SQRT},{"\\",1,U_NOT},{"msb",1,U_MSB},{"succ",1,U_SUCC},{"random",1,U_RANDOM},
    {"random_float",0,C_RANDF},{"sinh",1,U_SINH},{"cosh",1,U_COSH},{"tanh",1,U_TANH},{"asinh",1,U_ASINH},{"acosh",1,U_ACOSH},{"atanh",1,U_ATANH},
    {"log",2,O_LOG2_},
    {"pi",0,C_PI},{"e",0,C_E},{"inf",0,C_INF},{"nan",0,C_NAN},{"epsilon",0,C_EPS},{"max_tagged_integer",0,C_MAXTAG},
    {"min_tagged_integer",0,C_MINTAG},{"cputime",0,C_CPU},{"realtime",0,C_REAL},{"random",0,C_RANDOM},
};
#define NOPT 4096
static struct { Word n; int op; } tab[3][NOPT];
void init_arith(void)
{
    mpz_inits(za, zb, zr, zq, NULL); gmp_randinit_default(rs); gmp_randseed_ui(rs, time(NULL));
    for (size_t i = 0; i < sizeof fns / sizeof *fns; i++) {
	Word a = atom_s(fns[i].n); size_t h = AIDX(a) % NOPT;
	while (tab[fns[i].ar][h].n) h = (h + 1) % NOPT;
	tab[fns[i].ar][h].n = a; tab[fns[i].ar][h].op = fns[i].op;
    }
}
int arith_op(Word name, int ar)
{
    if (ar > 2 || TAG(name) != ATM) return -1;
    for (size_t h = AIDX(name) % NOPT; tab[ar][h].n; h = (h + 1) % NOPT) if (tab[ar][h].n == name) return tab[ar][h].op;
    return -1;
}
static void toz(mpz_t z, Word w)
{
    if (TAG(w) == INT) { mpz_set_si(z, IVAL(w)); return; }
    Word *p = PTR(w); int n = HSIZE(*p);
    memcpy(mpz_limbs_write(z, n), p + 1, n * 8); mpz_limbs_finish(z, HKIND(*p) == K_BIGN ? -n : n);
}
static Word flt(double d)
{
    if (isnan(d)) eval_err("undefined");
    if (isinf(d)) eval_err("float_overflow");
    return mkflt(d);
}
static double tod(Word w)
{
    if (TAG(w) == INT) return (double)IVAL(w);
    if (is_flt(w)) return fval(w);
    toz(za, w); double d = mpz_get_d(za);
    /* mpz_get_d truncates: round to nearest */
    if (isinf(d)) eval_err("float_overflow");
    mpz_set_d(zq, d); mpz_sub(zq, za, zq);
    if (mpz_sgn(zq)) {
	double e = nextafter(d, mpz_sgn(za) > 0 ? INFINITY : -INFINITY);
	if (isinf(e)) return d;
	mpz_set_d(zr, e); mpz_sub(zr, zr, za);
	int c = mpz_cmpabs(zq, zr); uint64_t u; memcpy(&u, &d, 8);
	if (c > 0 || (c == 0 && (u & 1))) d = e;
    }
    return d;
}
static Word need_int(Word w) { if (!is_int(w)) type_err("integer", w); return w; }
int num_cmp(Word a, Word b)	/* 2 = not ordered (nan) */
{
    if (TAG(a) == INT && TAG(b) == INT) return IVAL(a) < IVAL(b) ? -1 : IVAL(a) > IVAL(b);
    bool fa = is_flt(a), fb = is_flt(b);
    if (fa && fb) { double x = fval(a), y = fval(b); return x < y ? -1 : x > y ? 1 : x == y ? 0 : 2; }
    if (fa || fb) {
	double d = fval(fa ? a : b); if (isnan(d)) return 2;
	toz(za, fa ? b : a);
	int c = isinf(d) ? (d > 0 ? -1 : 1) : mpz_cmp_d(za, d);	/* exact */
	c = c < 0 ? -1 : c > 0; return fa ? -c : c;
    }
    toz(za, a); toz(zb, b); int c = mpz_cmp(za, zb); return c < 0 ? -1 : c > 0;
}
static void mul_limit(size_t bits) { if (bits > (size_t)1 << 32) res_err("memory"); }
static Word ipow(Word a, Word b)
{
    toz(za, a);
    if (TAG(b) == INT && IVAL(b) >= 0) {
	if (mpz_cmpabs_ui(za, 1) > 0) mul_limit(mpz_sizeinbase(za, 2) * (size_t)IVAL(b));
	mpz_pow_ui(zr, za, mpz_cmpabs_ui(za, 1) > 0 ? (unsigned long)IVAL(b) : (unsigned long)(IVAL(b) & 1) + (IVAL(b) ? 2 : 0));
	return mkbig(zr);
    }
    toz(zb, b);
    if (mpz_cmp_ui(za, 1) == 0) return MKINT(1);
    if (mpz_cmp_si(za, -1) == 0) return MKINT(mpz_even_p(zb) ? 1 : -1);
    if (mpz_sgn(zb) > 0) { if (mpz_sgn(za) == 0) return MKINT(0); res_err("memory"); }
    return 0;			/* negative exponent */
}
static Word fpow(double x, double y)
{
    if (x == 0 && y < 0) eval_err("zero_divisor");
    if (x < 0 && y != floor(y)) eval_err("undefined");
    return flt(pow(x, y));
}
static Word shift(Word a, Word b, bool left)
{
    if (TAG(need_int(b)) != INT) res_err("memory");
    Int n = IVAL(b); if (n < 0) { left = !left; n = -n; }
    if (!left) {
	if (TAG(a) == INT) return MKINT(n > 62 ? (IVAL(a) < 0 ? -1 : 0) : IVAL(a) >> n);
	toz(za, a); mpz_fdiv_q_2exp(zr, za, n); return mkbig(zr);
    }
    if (TAG(a) == INT && n < 60) { Int x = IVAL(a), y = (Int)((uint64_t)x << n); if (y >> n == x && FITS(y)) return MKINT(y); }
    toz(za, a); if (mpz_sgn(za) == 0) return a;
    mul_limit(n); mpz_mul_2exp(zr, za, n); return mkbig(zr);
}
Word ar2(int op, Word a, Word b)
{
    DEREF(a); DEREF(b);
    if (!is_num(a)) a = eval(a);
    if (!is_num(b)) b = eval(b);
    if (TAG(a) == INT && TAG(b) == INT) {
	Int x = IVAL(a), y = IVAL(b), r;
	switch (op) {
	case O_ADD: return mkint(x + y);
	case O_SUB: return mkint(x - y);
	case O_MUL: if (__builtin_mul_overflow(x, y, &r)) break; return mkint(r);
	case O_IDIV: if (!y) eval_err("zero_divisor"); return mkint(x / y);
	case O_REM: if (!y) eval_err("zero_divisor"); return MKINT(y == -1 ? 0 : x % y);
	case O_MOD: if (!y) eval_err("zero_divisor"); r = y == -1 ? 0 : x % y; if (r && (r ^ y) < 0) r += y; return MKINT(r);
	case O_FDIV: if (!y) eval_err("zero_divisor"); r = x / y; if (x % y && (x ^ y) < 0) r--; return mkint(r);
	case O_DIV: if (!y) eval_err("zero_divisor"); if (x % y == 0) return mkint(x / y); return flt((double)x / (double)y);
	case O_MIN: return x <= y ? a : b;
	case O_MAX: return x >= y ? a : b;
	case O_AND: return MKINT(x & y);
	case O_OR: return MKINT(x | y);
	case O_XOR: return MKINT(x ^ y);
	case O_GCD: { Int t; x = x < 0 ? -x : x; y = y < 0 ? -y : y; while (y) { t = x % y; x = y; y = t; } return mkint(x); }
	}
    }
    bool f = is_flt(a) || is_flt(b);
    switch (op) {
    case O_IADD: case O_ISUB: case O_IMUL:	/* for clpfd: infinite bounds */
	if (!f) return ar2(op == O_IADD ? O_ADD : op == O_ISUB ? O_SUB : O_MUL, a, b);
	{ double x = tod(a), y = tod(b); return op == O_IADD ? mkflt(x + y) : op == O_ISUB ? mkflt(x - y) : x == 0 || y == 0 ? MKINT(0) : mkflt(x * y); }
    case O_ADD: if (f) return flt(tod(a) + tod(b)); toz(za, a); toz(zb, b); mpz_add(zr, za, zb); return mkbig(zr);
    case O_SUB: if (f) return flt(tod(a) - tod(b)); toz(za, a); toz(zb, b); mpz_sub(zr, za, zb); return mkbig(zr);
    case O_MUL: if (f) return flt(tod(a) * tod(b)); toz(za, a); toz(zb, b); mul_limit(mpz_sizeinbase(za, 2) + mpz_sizeinbase(zb, 2)); mpz_mul(zr, za, zb); return mkbig(zr);
    case O_DIV:
	if (f) { double y = tod(b); if (y == 0) { if (tod(a) == 0) eval_err("undefined"); eval_err("zero_divisor"); } return flt(tod(a) / y); }
	toz(za, a); toz(zb, b); if (!mpz_sgn(zb)) eval_err("zero_divisor");
	if (mpz_divisible_p(za, zb)) { mpz_divexact(zr, za, zb); return mkbig(zr); }
	{ mpq_t q; mpq_init(q); mpz_set(mpq_numref(q), za); mpz_set(mpq_denref(q), zb); mpq_canonicalize(q); double d = mpq_get_d(q); mpq_clear(q); return flt(d); }
    case O_MIN: case O_MAX: { int c = num_cmp(a, b); if (c == 2) return is_flt(a) && isnan(fval(a)) ? a : b;
	if (!c) return is_flt(a) ? a : b; return (c < 0) == (op == O_MIN) ? a : b; }
    case O_NEXT: return flt(nexttoward(tod(a), tod(b)));
    case O_POW: case O_CARET:
	if (f) return fpow(tod(a), tod(b));
	{ Word r = ipow(a, b); if (r) return r; if (a == MKINT(0)) eval_err("zero_divisor");
	  if (op == O_CARET) type_err("float", a);
	  return fpow(tod(a), tod(b)); }
    case O_ATAN2: { double x = tod(a), y = tod(b); if (x == 0 && y == 0) eval_err("undefined"); return flt(atan2(x, y)); }
    case O_COPYSIGN: return flt(copysign(tod(a), tod(b)));
    case O_LOG2_: { double x = tod(a), y = tod(b); if (x <= 0 || y <= 0) eval_err("undefined"); return flt(log(y) / log(x)); }
    }
    need_int(a); need_int(b);
    if (op == O_SHL || op == O_SHR) return shift(a, b, op == O_SHL);
    toz(za, a); toz(zb, b);
    switch (op) {
    case O_IDIV: case O_REM: case O_MOD: case O_FDIV:
	if (!mpz_sgn(zb)) eval_err("zero_divisor");
	if (op == O_IDIV) mpz_tdiv_q(zr, za, zb); else if (op == O_REM) mpz_tdiv_r(zr, za, zb);
	else if (op == O_MOD) mpz_fdiv_r(zr, za, zb); else mpz_fdiv_q(zr, za, zb);
	break;
    case O_AND: mpz_and(zr, za, zb); break;
    case O_OR: mpz_ior(zr, za, zb); break;
    case O_XOR: mpz_xor(zr, za, zb); break;
    case O_GCD: mpz_gcd(zr, za, zb); break;
    case O_LCM: mpz_lcm(zr, za, zb); break;
    case O_GETBIT: if (mpz_sgn(za) < 0) type_err("not_less_than_zero", a); if (mpz_sgn(zb) < 0) type_err("not_less_than_zero", b); return MKINT(mpz_fits_ulong_p(zb) ? mpz_tstbit(za, mpz_get_ui(zb)) : 0);
    }
    return mkbig(zr);
}
static Word d2i(double d) { if (isnan(d) || isinf(d)) eval_err("undefined"); if (fabs(d) < 1e18) return MKINT((Int)d); mpz_set_d(zr, d); return mkbig(zr); }
Word ar1(int op, Word a)
{
    DEREF(a);
    if (!is_num(a)) a = eval(a);
    bool f = is_flt(a); double d;
    switch (op) {
    case U_EVAL: return a;
    case U_NEG: if (TAG(a) == INT) return mkint(-IVAL(a)); if (f) return mkflt(-fval(a)); toz(za, a); mpz_neg(zr, za); return mkbig(zr);
    case U_ABS: if (TAG(a) == INT) return IVAL(a) < 0 ? mkint(-IVAL(a)) : a; if (f) return mkflt(fabs(fval(a))); toz(za, a); mpz_abs(zr, za); return mkbig(zr);
    case U_SIGN: if (f) { d = fval(a); return mkflt(d > 0 ? 1.0 : d < 0 ? -1.0 : 0.0); } toz(za, a); return MKINT(mpz_sgn(za));
    case U_FLOAT: return f ? a : flt(tod(a));
    case U_INTEGER: return f ? d2i(round(fval(a))) : a;
    case U_FIP: if (!f) return a; return mkflt(trunc(fval(a)));
    case U_FFP: if (!f) return MKINT(0); d = fval(a); return mkflt(d - trunc(d));
    case U_TRUNC: return f ? d2i(trunc(fval(a))) : a;
    case U_ROUND: return f ? d2i(round(fval(a))) : a;
    case U_CEIL: return f ? d2i(ceil(fval(a))) : a;
    case U_FLOOR: return f ? d2i(floor(fval(a))) : a;
    case U_SUCC: need_int(a); return ar2(O_ADD, a, MKINT(1));
    case U_NOT: need_int(a); if (TAG(a) == INT) return MKINT(~IVAL(a)); toz(za, a); mpz_com(zr, za); return mkbig(zr);
    case U_MSB: need_int(a); toz(za, a); if (mpz_sgn(za) <= 0) type_err("not_less_than_one", a); return MKINT(mpz_sizeinbase(za, 2) - 1);
    case U_POPCOUNT: need_int(a); toz(za, a); if (mpz_sgn(za) < 0) type_err("not_less_than_zero", a); return MKINT(mpz_popcount(za));
    case U_RANDOM: need_int(a); toz(za, a); if (mpz_sgn(za) <= 0) type_err("not_less_than_one", a); mpz_urandomm(zr, rs, za); return mkbig(zr);
    }
    d = tod(a);
    switch (op) {
    case U_SIN: return flt(sin(d)); case U_COS: return flt(cos(d)); case U_TAN: return flt(tan(d));
    case U_ASIN: if (d < -1 || d > 1) eval_err("undefined"); return flt(asin(d));
    case U_ACOS: if (d < -1 || d > 1) eval_err("undefined"); return flt(acos(d));
    case U_ATAN: return flt(atan(d)); case U_EXP: return flt(exp(d));
    case U_LOG: case U_LOG2:
	if (d <= 0) { if (d == 0 && !f) eval_err("undefined"); eval_err("undefined"); }
	return flt(op == U_LOG ? log(d) : log2(d));
    case U_SQRT: if (d < 0) eval_err("undefined"); return flt(sqrt(d));
    case U_SINH: return flt(sinh(d)); case U_COSH: return flt(cosh(d)); case U_TANH: return flt(tanh(d));
    case U_ASINH: return flt(asinh(d)); case U_ERF: return flt(erf(d)); case U_ERFC: return flt(erfc(d)); case U_LGAMMA: return flt(lgamma(d));
    case U_ACOSH: if (d < 1) eval_err("undefined"); return flt(acosh(d));
    case U_ATANH: if (d <= -1 || d >= 1) eval_err("undefined"); return flt(atanh(d));
    }
    return a;
}
static Word ar0(int op)
{
    switch (op) {
    case C_PI: return mkflt(M_PI); case C_E: return mkflt(M_E); case C_INF: return mkflt(INFINITY); case C_NAN: return mkflt(NAN);
    case C_EPS: return mkflt(2.220446049250313e-16); case C_MAXTAG: return MKINT(IMAX); case C_MINTAG: return MKINT(IMIN);
    case C_CPU: return mkflt((double)clock() / CLOCKS_PER_SEC); case C_REAL: return MKINT(time(NULL));
    default: mpz_urandomb(zr, rs, 53); return mkflt(mpz_get_d(zr) / 9007199254740992.0);
    }
}
Word eval(Word t)
{
    DEREF(t);
    switch (TAG(t)) {
    case INT: return t;
    case REF: inst_err();
    case BOX: if (is_stg(t)) { int c; if (!SLEN(t) || (size_t)u8_get(SPTR(t), &c) != SLEN(t)) type_err("character", t); return MKINT(c); } return t;
    case LST: { Word *p = PTR(t), n = p[1]; DEREF(n); if (n != NIL) type_err("evaluable", t); return eval(p[0]); }
    case ATM: { int op = arith_op(t, 0); if (op < 0) type_err("evaluable", pi_of(functor(t, 0))); return ar0(op); }
    }
    { char c; if (&c < M.climit) { if (is_cyclic(t)) type_err("expression", t); check_c(); } }
    Word *p = PTR(t); int n = FARITY(*p), op = n > 2 ? -1 : arith_op(FNAME(*p), n);
    if (n == 3 && FNAME(*p) == atom_s("powm")) { Word a = need_int(eval(p[1])), b = need_int(eval(p[2])), c = need_int(eval(p[3])); toz(za, a); toz(zb, b); toz(zq, c); if (mpz_sgn(zb) < 0 || mpz_sgn(zq) <= 0) eval_err("undefined"); mpz_powm(zr, za, zb, zq); return mkbig(zr); }
    if (op < 0) type_err("evaluable", pi_of(*p));
    if (n == 1) return ar1(op, eval(p[1]));
    Word a = eval(p[1]); return ar2(op, a, eval(p[2]));
}
/* ---- number <-> text ---- */
Word parse_num(const char *s, size_t n, int base)	/* digits only. base 0 = float */
{
    char t[64], *q = n < 60 ? t : malloc(n + 1); size_t k = 0;
    for (size_t i = 0; i < n; i++) if (s[i] != '_') q[k++] = s[i];
    q[k] = 0; Word w;
    if (!base) { double d = strtod(q, NULL); w = isinf(d) ? 0 : mkflt(d); }
    else { if (mpz_set_str(zr, q, base)) w = 0; else w = mkbig(zr); }
    if (q != t) free(q);
    return w;
}
void num_str(Buf *b, Word w)
{
    char t[64];
    if (TAG(w) == INT) { snprintf(t, 64, "%ld", (long)IVAL(w)); bputs(b, t); }
    else if (is_flt(w)) {
	double d = fval(w);
	if (isinf(d) || isnan(d)) { bputs(b, isnan(d) ? "1.5NaN" : d > 0 ? "1.0Inf" : "-1.0Inf"); return; }
	for (int p = fabs(d) < 2.3e-308 ? 1 : 15; p <= 17; p++) { snprintf(t, 64, "%.*g", p, d); if (strtod(t, NULL) == d) break; }
	if (!strpbrk(t, ".")) {
	    char *e = strchr(t, 'e');
	    if (e) { char u[64]; strcpy(u, e); strcpy(e, ".0"); strcat(t, u); } else strcat(t, ".0");
	}
	char *e = strchr(t, 'e'); if (e) { e++; if (*e == '+') memmove(e, e + 1, strlen(e)); else if (*e == '-') e++; while (*e == '0' && e[1]) memmove(e, e + 1, strlen(e)); }
	bputs(b, t);
    } else { toz(za, w); char *s = mpz_get_str(NULL, 10, za); bputs(b, s); free(s); }
}
/* largest R whose N-th power is not above |I|, for nth_integer_root_and_remainder/4 */
Word int_root(Word n, Word i, Word *rem)
{
    if (TAG(need_int(n)) != INT || IVAL(n) < 1) type_err("not_less_than_one", n);
    toz(za, need_int(i)); if (mpz_sgn(za) < 0 && !(IVAL(n) & 1)) eval_err("undefined");
    mpz_t r; mpz_init(r); mpz_rootrem(zq, r, za, IVAL(n)); Word w = mkbig(zq); *rem = mkbig(r); mpz_clear(r); return w;
}
void arith_seed(unsigned long n) { gmp_randseed_ui(rs, n); }
