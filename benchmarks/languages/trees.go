package main

type Tree struct{ left, right *Tree }

func grow(depth int) *Tree {
	if depth == 0 {
		return &Tree{}
	}
	return &Tree{grow(depth - 1), grow(depth - 1)}
}

func count(t *Tree) int {
	if t.left == nil {
		return 1
	}
	return 1 + count(t.left) + count(t.right)
}

func run(depth int) int {
	keep := grow(depth)
	total := 0
	for i := 0; i < 40; i++ {
		total += count(grow(depth - 2))
	}
	return total + count(keep)
}

func main() {
	finish(run(size(17)))
}
