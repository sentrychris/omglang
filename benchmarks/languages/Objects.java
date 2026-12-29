class Objects {
    static class Shape {
        final long w;
        long scale = 1;

        Shape(long w) {
            this.w = w;
        }

        long area() {
            return 0;
        }

        long scaled() {
            return area() * scale;
        }
    }

    static class Square extends Shape {
        Square(long w) {
            super(w);
        }

        @Override
        long area() {
            return w * w;
        }
    }

    static class Strip extends Shape {
        Strip(long w) {
            super(w);
            scale = 2;
        }

        @Override
        long area() {
            return w * 3;
        }
    }

    static long run(int n) {
        Shape[] shapes = new Shape[100];
        for (int i = 0; i < 100; i++) shapes[i] = i % 2 == 0 ? new Square(i) : new Strip(i);
        long total = 0;
        for (int i = 0; i < n; i++) total += shapes[i % 100].scaled();
        return total;
    }

    public static void main(String[] args) throws Exception {
        Bench.finish(run(Bench.size(args, 1500000)));
    }
}
