package main

import "fmt"

func longest(n int) string {
	best, bestAt := 0, 0
	for start := 1; start < n; start++ {
		v, steps := start, 0
		for v != 1 {
			if v&1 == 0 {
				v = v >> 1
			} else {
				v = v*3 + 1
			}
			steps++
		}
		if steps > best {
			best = steps
			bestAt = start
		}
	}
	return fmt.Sprintf("%d %d", bestAt, best)
}

func main() {
	finish(longest(size(300000)))
}
