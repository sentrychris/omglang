class Trees {
    record Tree(Tree left, Tree right) {}

    static Tree make(int depth) {
        if (depth == 0) return new Tree(null, null);
        return new Tree(make(depth - 1), make(depth - 1));
    }

    static int count(Tree t) {
        if (t.left == null) return 1;
        return 1 + count(t.left) + count(t.right);
    }

    static int run(int depth) {
        Tree keep = make(depth);
        int total = 0;
        for (int i = 0; i < 40; i++) total += count(make(depth - 2));
        return total + count(keep);
    }

    public static void main(String[] args) throws Exception {
        Bench.finish(run(Bench.size(args, 17)));
    }
}
