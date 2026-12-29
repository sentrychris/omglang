// What the Rust programs share: see ../lib/bench.omg.
use std::{env, fmt::Display, fs};

pub fn size(fallback: i64) -> i64 {
    env::args().nth(1).map_or(fallback, |a| a.parse().unwrap())
}

pub fn finish(answer: impl Display) {
    println!("{answer}");
    let Ok(path) = env::var("OMG_BENCH_RSS") else { return };
    let Ok(text) = fs::read_to_string("/proc/self/status") else { return };
    if let Some((_, rest)) = text.split_once("VmHWM:") {
        fs::write(path, rest.split_whitespace().next().unwrap()).unwrap();
    }
}
