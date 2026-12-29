package main

import "slices"

func run(n int) any {
	xs := []int{}
	x := 42
	for i := 0; i < n; i++ {
		x = (x*1103515245 + 12345) & 0x7fffffff
		xs = append(xs, x)
	}
	slices.SortFunc(xs, func(a, b int) int { return a - b })
	sum := 0
	for i, v := range xs {
		if i > 0 && xs[i-1] > v {
			return "not sorted"
		}
		sum = (sum*31 + v) & 0xffffffff
	}
	return sum
}

func main() {
	finish(run(size(300000)))
}
