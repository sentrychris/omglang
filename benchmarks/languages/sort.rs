mod bench;

fn run(n: i64) -> String {
    let mut xs: Vec<i64> = Vec::new();
    let mut x: i64 = 42;
    for _ in 0..n {
        x = (x * 1103515245 + 12345) & 0x7fffffff;
        xs.push(x);
    }
    xs.sort_by(|a, b| a.cmp(b));
    let mut sum: i64 = 0;
    for i in 0..xs.len() {
        if i > 0 && xs[i - 1] > xs[i] {
            return "not sorted".to_string();
        }
        sum = (sum * 31 + xs[i]) & 0xffffffff;
    }
    sum.to_string()
}

fn main() {
    bench::finish(run(bench::size(300000)));
}
