mod bench;

fn run(n: i64) -> String {
    let lines: Vec<String> =
        (0..n).map(|i| format!("line {i}: the quick brown fox, number {}", i * 7 % 1000)).collect();
    let text = lines.join("\n");
    let (mut words, mut upper) = (0, 0);
    for line in text.split('\n').collect::<Vec<_>>() {
        words += line.split(' ').collect::<Vec<_>>().len();
        let up = line.to_uppercase();
        if up.ends_with('7') {
            upper += 1;
        }
    }
    let digits = text.chars().filter(|c| ('0'..='9').contains(c)).count();
    format!("{} {words} {upper} {digits}", text.chars().count())
}

fn main() {
    bench::finish(run(bench::size(40000)));
}
