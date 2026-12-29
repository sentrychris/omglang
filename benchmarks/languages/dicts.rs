mod bench;
use std::collections::HashMap;

fn run(n: i64) -> String {
    let mut counts: HashMap<String, i64> = HashMap::new();
    let mut x: i64 = 12345;
    for _ in 0..n {
        x = (x * 1103515245 + 12345) & 0x7fffffff;
        *counts.entry(format!("w{}", x % 50021)).or_insert(0) += 1;
    }
    let most = counts.values().copied().max().unwrap_or(0);
    let before = counts.len();
    for i in 0..2000 {
        counts.remove(&format!("w{i}"));
    }
    format!("{before} {} {most}", counts.len())
}

fn main() {
    bench::finish(run(bench::size(1500000)));
}
