import java.util.HashMap;
import java.util.Map;

class Dicts {
    static String run(int n) {
        Map<String, Integer> counts = new HashMap<>();
        long x = 12345;
        for (int i = 0; i < n; i++) {
            x = (x * 1103515245 + 12345) & 0x7fffffff;
            counts.merge("w" + x % 50021, 1, Integer::sum);
        }
        int most = 0;
        for (int v : counts.values()) most = Math.max(most, v);
        int before = counts.size();
        for (int i = 0; i < 2000; i++) counts.remove("w" + i);
        return before + " " + counts.size() + " " + most;
    }

    public static void main(String[] args) throws Exception {
        Bench.finish(run(Bench.size(args, 1500000)));
    }
}
