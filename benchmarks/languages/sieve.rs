mod bench;

fn sieve(n: usize) -> usize {
    let mut composite = vec![0u8; n + 1];
    let mut count = 0;
    for i in 2..=n {
        if composite[i] != 0 {
            continue;
        }
        count += 1;
        let mut j = i * i;
        while j <= n {
            composite[j] = 1;
            j += i;
        }
    }
    count
}

fn main() {
    bench::finish(sieve(bench::size(20000000) as usize));
}
