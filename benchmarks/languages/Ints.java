class Ints {
    static String longest(int n) {
        long best = 0, bestAt = 0;
        for (long start = 1; start < n; start++) {
            long v = start, steps = 0;
            while (v != 1) {
                if ((v & 1) == 0) v = v >> 1;
                else v = v * 3 + 1;
                steps++;
            }
            if (steps > best) {
                best = steps;
                bestAt = start;
            }
        }
        return bestAt + " " + best;
    }

    public static void main(String[] args) throws Exception {
        Bench.finish(longest(Bench.size(args, 300000)));
    }
}
