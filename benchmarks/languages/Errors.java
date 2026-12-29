class Errors {
    static int inner(int i) {
        if (i % 3 == 0) throw new RuntimeException("RuntimeError: no");
        return i;
    }

    static int middle(int i) {
        String label = "turn " + i;
        return inner(i) + label.length();
    }

    static String run(int n) {
        long good = 0, bad = 0;
        for (int i = 0; i < n; i++) {
            try {
                good += middle(i);
            } catch (RuntimeException err) {
                bad += err.getMessage().length();
            }
        }
        return good + " " + bad;
    }

    public static void main(String[] args) throws Exception {
        Bench.finish(run(Bench.size(args, 400000)));
    }
}
