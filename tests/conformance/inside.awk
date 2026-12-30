# Writes programs of the corpus as ones whose text is the body of a proc: called as it is
# (to FOLDER/NAME.direct.omg), and in a coroutine that stands still at the start of each proc and of each
# block (to FOLDER/NAME.standing.omg). Both print the same if nothing gets lost there. In a program with a
# `yield` it stands still as a task does: co_rest() would hand out a value of a generator.
# awk -v to=FOLDER -f inside.awk PROGRAM...

function write_both(    start, owner) {
    start = ";;;omg\n" head "proc all_of_it() {\n"
    printf "%s%s}\nall_of_it()\n", start, body > (to "/" name ".direct.omg")
    gsub(/<rest>/, rest, resting)
    owner = rest == "co_rest(0)" ? "" : ", 0"
    printf "%s%s}\nalloc all := co_make(all_of_it%s)\nloop co_run(all) { }\nco_value(all)\n", start, resting, owner > (to "/" name ".standing.omg")
    close(to "/" name ".direct.omg")
    close(to "/" name ".standing.omg")
}
FNR == 1 {
    if (name != "") write_both()
    name = FILENAME
    sub(/.*\//, "", name)
    sub(/\.omg$/, "", name)
    head = body = resting = ""
    rest = "co_rest(0)"
}
{ sub(/\r$/, "") }
/^;;;omg/ { next }
/^import / { head = head $0 "\n"; next }
{
    body = body $0 "\n"
    if ($0 ~ /(^|[ \t{])yield /) rest = "co_wait(0)"
    if ($0 ~ /^[ \t]*(return |emit |alloc [A-Za-z_]+ := |[A-Za-z_.]+ := )?proc[ (][^{]*\{[ \t]*$/ ||
        $0 ~ /^[ \t]*(loop|for|if|try|\} else|\} elif) ?[^{]*\{[ \t]*$/) $0 = $0 " <rest>"
    resting = resting $0 "\n"
}
END { write_both() }
