class Calls {
    static long fib(long n) {
        if (n < 2) return n;
        return fib(n - 1) + fib(n - 2);
    }

    public static void main(String[] args) throws Exception {
        Bench.finish(fib(Bench.size(args, 32)));
    }
}
