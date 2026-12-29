# Writes a program of the corpus as one whose text is the body of a proc: called as it is
# (to DIRECT), and in a coroutine that stands still at the start of each proc and of each
# block (to STANDING). Both print the same if nothing gets lost there.
# awk -v direct=FILE -v standing=FILE -f inside.awk PROGRAM

{ sub(/\r$/, "") }
/^;;;omg/ { next }
/^import / { head = head $0 "\n"; next }
{
    body = body $0 "\n"
    if ($0 ~ /^[ \t]*(return |emit |alloc [A-Za-z_]+ := |[A-Za-z_.]+ := )?proc[ (][^{]*\{[ \t]*$/ ||
        $0 ~ /^[ \t]*(loop|for|if|try|\} else|\} elif) ?[^{]*\{[ \t]*$/) $0 = $0 " co_rest(0)"
    resting = resting $0 "\n"
}
END {
    start = ";;;omg\n" head "proc all_of_it() {\n"
    printf "%s%s}\nall_of_it()\n", start, body > direct
    printf "%s%s}\nalloc all := co_make(all_of_it)\nloop co_run(all) { }\nco_value(all)\n", start, resting > standing
}
