mod bench;

struct Tree {
    left: Option<Box<Tree>>,
    right: Option<Box<Tree>>,
}

fn make(depth: i64) -> Box<Tree> {
    if depth == 0 {
        return Box::new(Tree { left: None, right: None });
    }
    Box::new(Tree { left: Some(make(depth - 1)), right: Some(make(depth - 1)) })
}

fn count(t: &Tree) -> i64 {
    match (&t.left, &t.right) {
        (Some(left), Some(right)) => 1 + count(left) + count(right),
        _ => 1,
    }
}

fn run(depth: i64) -> i64 {
    let keep = make(depth);
    let mut total = 0;
    for _ in 0..40 {
        total += count(&make(depth - 2));
    }
    total + count(&keep)
}

fn main() {
    bench::finish(run(bench::size(17)));
}
