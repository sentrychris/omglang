class Sieve {
    static int sieve(int n) {
        byte[] composite = new byte[n + 1];
        int count = 0;
        for (int i = 2; i <= n; i++) {
            if (composite[i] != 0) continue;
            count++;
            for (long j = (long) i * i; j <= n; j += i) composite[(int) j] = 1;
        }
        return count;
    }

    public static void main(String[] args) throws Exception {
        Bench.finish(sieve(Bench.size(args, 20000000)));
    }
}
