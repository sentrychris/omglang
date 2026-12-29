mod bench;

trait Shape {
    fn scale(&self) -> i64 {
        1
    }
    fn area(&self) -> i64;
    fn scaled(&self) -> i64 {
        self.area() * self.scale()
    }
}

struct Square {
    w: i64,
}

impl Shape for Square {
    fn area(&self) -> i64 {
        self.w * self.w
    }
}

struct Strip {
    w: i64,
}

impl Shape for Strip {
    fn scale(&self) -> i64 {
        2
    }
    fn area(&self) -> i64 {
        self.w * 3
    }
}

fn run(n: usize) -> i64 {
    let mut shapes: Vec<Box<dyn Shape>> = Vec::new();
    for w in 0..100 {
        if w % 2 == 0 {
            shapes.push(Box::new(Square { w }));
        } else {
            shapes.push(Box::new(Strip { w }));
        }
    }
    let mut total = 0;
    for i in 0..n {
        total += shapes[i % 100].scaled();
    }
    total
}

fn main() {
    bench::finish(run(bench::size(1500000) as usize));
}
