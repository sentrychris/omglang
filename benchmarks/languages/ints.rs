mod bench;

fn longest(n: i64) -> String {
    let (mut best, mut best_at) = (0, 0);
    for start in 1..n {
        let (mut v, mut steps) = (start, 0);
        while v != 1 {
            v = if v & 1 == 0 { v >> 1 } else { v * 3 + 1 };
            steps += 1;
        }
        if steps > best {
            best = steps;
            best_at = start;
        }
    }
    format!("{best_at} {best}")
}

fn main() {
    bench::finish(longest(bench::size(300000)));
}
