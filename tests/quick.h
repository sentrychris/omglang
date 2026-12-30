/* For programs of tests that go through gcc with -O0 (QUICK_C_FLAGS in tests/lib.sh). Without optimising, gcc translates
 * also the procs of a file that nobody calls, unless they are `inline`: 680 of the runtime's, 0.6 of
 * the 0.7 seconds that a small program takes. clang leaves them out by itself. */
#if defined(__GNUC__) && !defined(__clang__)
#define static static inline
#endif
