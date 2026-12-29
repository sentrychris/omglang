mod bench;

type Matrix = Vec<Vec<f64>>;

fn fill(n: usize, seed: usize) -> Matrix {
    (0..n).map(|i| (0..n).map(|j| ((i * seed + j) % 10) as f64).collect()).collect()
}

fn multiply(a: &Matrix, b: &Matrix, n: usize) -> Matrix {
    let mut out = Vec::with_capacity(n);
    for ai in a {
        let mut row = Vec::with_capacity(n);
        for j in 0..n {
            let mut sum = 0.0;
            for k in 0..n {
                sum += ai[k] * b[k][j];
            }
            row.push(sum);
        }
        out.push(row);
    }
    out
}

fn main() {
    let n = bench::size(250) as usize;
    let m = multiply(&fill(n, 3), &fill(n, 7), n);
    let t: f64 = (0..n).map(|i| m[i][i]).sum();
    bench::finish(format!("{t:.1}"));
}
