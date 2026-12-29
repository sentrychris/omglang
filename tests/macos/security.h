/* What macos.omg wants of Security.framework and CoreFoundation, for machrun.c: what a
 * person and an administrator have set for certificates. The file MACHRUN_TRUST has it, a
 * line for each certificate of a domain:
 *
 *   user|admin NAME own|other SETTING...
 *
 * "own" is a certificate that signs itself. A setting is a number, the result of it (1 trust
 * as a root, 2 trust, 3 never, 4 ask), or "-" for a setting without one, and behind it what
 * it is for: /tls or /mail, /app for one program, /name for one server. A line
 * "user fails" is a domain that cannot be read. A certificate is its name in bytes. Without
 * the file nobody has set anything. What a program does not give back ends it with 99. */

typedef struct { char domain[8], name[40], signs[8], rest[80]; } Trust;
static Trust trust[33];
static int trust_n = -1;
static Obj *trust_ssl, *trust_oid;

static Obj *ms_new(int kind, const char *name) { Obj *o = mw_make(kind, name); trust_out += o->counted = 1; return o; }
static int ms_domain(L domain) {
    static char line[200];
    int here = 0;
    if (trust_n < 0) {
        FILE *f = getenv("MACHRUN_TRUST") ? fopen(getenv("MACHRUN_TRUST"), "r") : NULL;
        trust_n = 0;
        while (f && fgets(line, sizeof line, f)) {
            Trust *t = &trust[trust_n];
            if (*line == '#' || sscanf(line, "%7s %39s %7s %79[^\n]", t->domain, t->name, t->signs, t->rest) < 2) continue;
            if (++trust_n == 32) stop("too many certificates");
        }
        if (f) fclose(f);
    }
    if (domain != 0 && domain != 1) stop("domain %ld", domain);
    for (int i = 0; i < trust_n; i++) if (!strcmp(trust[i].domain, domain ? "admin" : "user")) {
        if (!strcmp(trust[i].name, "fails")) return -1;
        here++;
    }
    return here;
}
static Obj *ms_is(L o, int kind, const char *what) {
    Obj *x = (Obj *)o;
    if (!x || x->magic != MAGIC || x->kind != kind || x->refs < 1) stop("%s of something else", what);
    return x;
}
FN(SecTrustSettingsCopyCertificates) {
    int n = ms_domain(a);
    if (n <= 0) return n ? 0x7F00000000L | (unsigned)-50 : 0x7F00000000L | (unsigned)-25263;
    Obj *all = ms_new(K_ARRAY, "certificates");
    for (int i = 0; i < trust_n; i++) if (!strcmp(trust[i].domain, a ? "admin" : "user")) {
        Obj *cert = mw_make(K_OBJECT, "certificate");
        cert->text = trust[i].name; cert->type = trust[i].signs[1] == 'w';
        if (all->n == 16) stop("too many certificates in a domain");
        all->args[all->n++] = (L)cert;
    }
    *(Obj **)b = all;
    return 0x7F00000000;
}
FN(SecTrustSettingsCopyTrustSettings) {
    Obj *cert = ms_is(a, K_OBJECT, "settings");
    for (int i = 0; i < trust_n; i++) {
        char *p = trust[i].rest, word[20];
        int used;
        if (strcmp(trust[i].name, cert->text) || strcmp(trust[i].domain, b ? "admin" : "user")) continue;
        Obj *all = ms_new(K_ARRAY, "settings");
        for (; sscanf(p, "%19s%n", word, &used) == 1; p += used) {
            Obj *s = mw_make(K_DICT, "setting");
            s->n = *word == '-' ? 0 : atoi(word);
            s->text = strdup(strchr(word, '/') ? strchr(word, '/') + 1 : "");
            all->args[all->n++] = (L)s;
        }
        *(Obj **)c = all;
        return 0x7F00000000;
    }
    return 0x7F00000000L | (unsigned)-25300;                       /* errSecItemNotFound */
}
FN(CFArrayGetCount) { return ms_is(a, K_ARRAY, "the length")->n; }
FN(CFArrayGetValueAtIndex) {
    Obj *o = ms_is(a, K_ARRAY, "a place");
    if (b < 0 || b >= o->n) stop("place %ld of %ld", b, o->n);
    return o->args[b];
}
FN(SecCertificateCopyData) {
    Obj *o = ms_new(K_BOARD, "data");
    o->text = ms_is(a, K_OBJECT, "the bytes")->text;
    return (L)o;
}
FN(CFDataGetBytePtr) { return (L)ms_is(a, K_BOARD, "the bytes")->text; }
FN(CFDataGetLength) { return strlen(ms_is(a, K_BOARD, "the length")->text); }
static L ms_text(const char *text) { Obj *o = ms_new(K_STRING, "text"); o->text = strdup(text); return (L)o; }
FN(SecCertificateCopyNormalizedSubjectSequence) { return ms_text(ms_is(a, K_OBJECT, "the name")->text); }
FN(SecCertificateCopyNormalizedIssuerSequence) { Obj *o = ms_is(a, K_OBJECT, "the name"); return ms_text(o->type ? o->text : "an office"); }
FN(CFEqual) { return 0x7F00 | !strcmp(ms_is(a, K_STRING, "a text")->text, ms_is(b, K_STRING, "a text")->text); }
FN(CFStringCreateWithCString) {
    if (a || c != 0x08000100) stop("a text that is not UTF-8");
    return ms_text((char *)b);
}
FN(CFDictionaryGetValue) {
    Obj *o = ms_is(a, K_DICT, "a field"), *key = ms_is(b, K_STRING, "a field");
    const char *k = key->text;
    if (!strcmp(o->name, "policy")) return key == trust_oid ? (L)o->to : 0;
    if (!strcmp(k, "kSecTrustSettingsResult")) { if (!o->n) return 0; Obj *n = mw_make(K_NUMBER, "number"); n->n = o->n; return (L)n; }
    if (!strcmp(k, "kSecTrustSettingsApplication")) return strcmp(o->text, "app") ? 0 : (L)o;
    if (!strcmp(k, "kSecTrustSettingsPolicyString")) return strcmp(o->text, "name") ? 0 : (L)o;
    if (!strcmp(k, "kSecTrustSettingsPolicy")) return strcmp(o->text, "tls") && strcmp(o->text, "mail") ? 0 : (L)o;
    stop("a setting has no %s", k);
}
FN(CFNumberGetValue) {
    if (b != 3) stop("another kind of number");
    *(int *)c = ms_is(a, K_NUMBER, "a number")->n;
    return 0x7F01;
}
FN(SecPolicyCopyProperties) {
    Obj *p = ms_new(K_DICT, "policy");
    p->to = strcmp(ms_is(a, K_DICT, "a policy")->text, "tls") ? mw_str("mail") : mw_str("1.2.840.113635.100.1.3");
    return (L)p;
}

static const struct { const char *name; L (*fn)(A); } security[] = {
#define T(x) { #x, m_##x },
    T(SecTrustSettingsCopyCertificates) T(SecTrustSettingsCopyTrustSettings) T(SecCertificateCopyData)
        T(SecCertificateCopyNormalizedSubjectSequence) T(SecCertificateCopyNormalizedIssuerSequence) T(SecPolicyCopyProperties)
            T(CFArrayGetCount) T(CFArrayGetValueAtIndex) T(CFDataGetBytePtr) T(CFDataGetLength) T(CFEqual)
                T(CFStringCreateWithCString) T(CFDictionaryGetValue) T(CFNumberGetValue)
#undef T
};
/* dlsym for these, or 0. */
static L security_find(const char *name) {
    if (!trust_oid) { trust_oid = mw_str("SecPolicyOid"); trust_ssl = mw_str("1.2.840.113635.100.1.3"); }
    if (!strcmp(name, "kSecPolicyOid")) return (L)&trust_oid;
    if (!strcmp(name, "kSecPolicyAppleSSL")) return (L)&trust_ssl;
    for (size_t i = 0; i < sizeof security / sizeof *security; i++) if (!strcmp(security[i].name, name)) return (L)security[i].fn;
    return 0;
}
