# std/template against Jinja, and templates that are made to take long.
# Sourced by tests/library.sh.

template_data="$REPO_ROOT/tests/library/template"

if command -v python3 >/dev/null 2>&1 && python3 -c "import jinja2" 2>/dev/null; then
    # The two differ on purpose in a few things that random templates come across:
    # what is no number is an error for int, and filters make a text of HTML.
    # Of 1,000 that are about 4.
    python3 "$template_data/random_templates.py" 5 1500 "$TMPDIR_TEST/random.json"
    template_said=$("$OMG_NATIVE" "$template_data/compare.omg" "$TMPDIR_TEST/random.json" 2>&1 | tail -n 1 | tr -d '\r')
    template_other=$(printf '%s\n' "$template_said" | sed -n 's/^1500 templates, \([0-9]*\) other than in Jinja.*/\1/p')
    if [ "${template_other:-1500}" -le 15 ]; then pass "std/template, random templates as in Jinja"; else fail "std/template, random templates as in Jinja" "$template_said"; fi
fi

# Templates from strangers that want time or memory, with a fifth of the usual limits. Each
# has to end, with an error or without, long before the time that is given here for all.
cat > "$TMPDIR_TEST/hostile.omg" <<'OMG'
import "std/template" as template
proc times(s, n) { return list_join(list_repeat(s, n), "") }
alloc big := times("a", 100000)
for text in ["{% for a in range(1000) %}{% for b in range(1000) %}{% for c in range(1000) %}x{% end %}{% end %}{% end %}",
    "{% set x = 'ab' %}" + times("{% set x = x ~ x %}", 50),
    "{% set x = 'aa' %}" + times("{% set x = x | replace('a', x) %}", 10),
    "{% set x = [1] %}" + times("{% set x = [x, x] %}", 60) + "{{ x }}",
    "{% set x = [1] %}{% set y = [1] %}" + times("{% set x = [x, x] %}{% set y = [y, y] %}", 60) + "{{ x == y }}",
    "{% set x = [1] %}{% for i in range(1000000) %}{% set x = [x] %}{% end %}{{ x | json }}",
    "{% macro a(n) %}{% if n %}{{ a(n - 1) }}{{ a(n - 1) }}{% end %}{% end %}{{ a(50) }}",
    "{% for i in range(1000000) %}{% if 'aaab' in big %}{% end %}{% end %}",
    "{% for i in range(1000000) %}{% if big[:50000] ~ 'b' in big %}{% end %}{% end %}",
    "{% for i in range(1000000) %}{% set x = big | upper %}{% end %}",
    "{% for i in range(1000000) %}{% if i in range(100000) %}{% end %}{% end %}",
    "{% for i in range(1000000) %}{% set x = 1e300 | fixed(20) %}{% end %}",
    "<a href='{% for i in range(1000000) %}{{ ' ' }}{% end %}'>",
    "<a {{ 'x' }}='{% for i in range(1000000) %}{{ 'x' }}{% end %}'>",
    "<a " + times("?a{{ e }}", 30000), times("{{", 100000), times("{#", 100000), "{% raw %}" + times("{%endra", 100000), times("{% if 1 %}", 100000), "{{ " + times("(", 100000), "{{ e" + times(".e", 100000) + " }}", "{{ e" + times("|upper", 100000) + " }}"] {
    try { template.render(text, {big: big, e: ""}, {steps: 2000000, size: 20000000}) } except e { if e[:21] != "ValueError: template:" { emit f"{text[:60]}: {e}" } }
}
emit "done"
OMG
template_said=$(timeout 180 "$OMG_NATIVE" "$TMPDIR_TEST/hostile.omg" 2>&1 | tr -d '\r')
if [ "$template_said" = done ]; then pass "std/template, templates that are made to take long"; else fail "std/template, templates that are made to take long" "$template_said"; fi
