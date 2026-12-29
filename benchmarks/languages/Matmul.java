import java.util.Locale;

class Matmul {
    static double[][] fill(int n, int seed) {
        double[][] rows = new double[n][n];
        for (int i = 0; i < n; i++) {
            for (int j = 0; j < n; j++) rows[i][j] = (i * seed + j) % 10;
        }
        return rows;
    }

    static double[][] multiply(double[][] a, double[][] b, int n) {
        double[][] out = new double[n][n];
        for (int i = 0; i < n; i++) {
            double[] ai = a[i];
            for (int j = 0; j < n; j++) {
                double sum = 0;
                for (int k = 0; k < n; k++) sum += ai[k] * b[k][j];
                out[i][j] = sum;
            }
        }
        return out;
    }

    public static void main(String[] args) throws Exception {
        int n = Bench.size(args, 250);
        double[][] m = multiply(fill(n, 3), fill(n, 7), n);
        double t = 0;
        for (int i = 0; i < n; i++) t += m[i][i];
        Bench.finish(String.format(Locale.ROOT, "%.1f", t));
    }
}
