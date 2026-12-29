import java.util.ArrayList;
import java.util.List;

class Sort {
    static Object run(int n) {
        List<Long> xs = new ArrayList<>();
        long x = 42;
        for (int i = 0; i < n; i++) {
            x = (x * 1103515245 + 12345) & 0x7fffffff;
            xs.add(x);
        }
        xs.sort((a, b) -> Long.compare(a, b));
        long sum = 0;
        for (int i = 0; i < n; i++) {
            if (i > 0 && xs.get(i - 1) > xs.get(i)) return "not sorted";
            sum = (sum * 31 + xs.get(i)) & 0xffffffffL;
        }
        return sum;
    }

    public static void main(String[] args) throws Exception {
        Bench.finish(run(Bench.size(args, 300000)));
    }
}
