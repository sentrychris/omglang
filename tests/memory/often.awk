# The runtime of machine code (x64/core.omg) as tests want it: it searches for values that
# hold each other all the time, in tiny steps, and everything that is large is large
# sooner. Ends with an error if one of the places is no longer there.
BEGIN { if (!every) every = 7 }
# At every seventh chance (or -v every=N) something is done: a search of the young, the
# first step of one of all, or the next step, mostly with 1 to 60 units.
/^    if rt_cycles_due \{$/ {
    print "    rt_chances := rt_chances + 1"
    print "    if rt_chances % " every " == 0 {"
    print "        rt_cycles_due := rt_chances // " every " % 4 == 0 ? DUE_YOUNG : DUE_ALL"
    print "        rt_step_wait := 0"
    n++; next
}
/^    if units < STEP_UNITS \{ return STEP_UNITS \}$/ { print "    if units < STEP_UNITS { return rt_chances % 5 == 0 ? 3000 : rt_chances * 7919 % 60 + 1 }"; n++; next }
# Every other page counts as full after its first search, however much of it is
# in use, and pages become old without a search as well.
/^    return room < NODE_PAGE >> 3$/ { print "    return room == 0 or (page >> 14) & 1"; n++; next }
/^alloc AGE_OLD := 2$/ { print "alloc AGE_OLD := 1"; n++; next }
/^alloc NODE_FIRST := / { print "alloc NODE_FIRST := 40000"; n++; next }
/^alloc LARGE_NODE := / { print "alloc LARGE_NODE := 20"; n++; next }
/^alloc STEP_ITEMS := / { print "alloc STEP_ITEMS := 3"; n++; next }
/^alloc RING_SMALL := / { print "alloc RING_SMALL := 5"; n++; next }
/^alloc RING_ITEMS := / { print "alloc RING_ITEMS := 2"; n++; next }
# Often only single nodes are tested before the rings are looked for.
/^    alloc most := rt_group \+ TOGETHER_MOST \* 16$/ { print "    alloc most := rt_group + (rt_chances % 3 == 0 ? TOGETHER_MOST : 1) * 16"; n++; next }
/^alloc STACK_PIECE := / { print "alloc STACK_PIECE := 64"; n++; next }
/^    rt_miscounted := 1$/ { print "    os_die(\"a count is too small\\n\")"; n++; next }
/^alloc rt_miscounted := 0$/ { print "alloc rt_chances := 0" }
{ print }
END { exit n != 17 }
