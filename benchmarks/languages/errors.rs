mod bench;

fn inner(i: i64) -> Result<i64, String> {
    if i % 3 == 0 {
        return Err("RuntimeError: no".to_string());
    }
    Ok(i)
}

fn middle(i: i64) -> Result<i64, String> {
    let label = format!("turn {i}");
    Ok(inner(i)? + label.len() as i64)
}

fn run(n: i64) -> String {
    let (mut good, mut bad) = (0, 0);
    for i in 0..n {
        match middle(i) {
            Ok(v) => good += v,
            Err(err) => bad += err.len(),
        }
    }
    format!("{good} {bad}")
}

fn main() {
    bench::finish(run(bench::size(400000)));
}
