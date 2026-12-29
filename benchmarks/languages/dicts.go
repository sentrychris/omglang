package main

import (
	"fmt"
	"strconv"
)

func run(n int) string {
	counts := map[string]int{}
	x := 12345
	for i := 0; i < n; i++ {
		x = (x*1103515245 + 12345) & 0x7fffffff
		counts["w"+strconv.Itoa(x%50021)]++
	}
	most := 0
	for _, v := range counts {
		if v > most {
			most = v
		}
	}
	before := len(counts)
	for i := 0; i < 2000; i++ {
		delete(counts, "w"+strconv.Itoa(i))
	}
	return fmt.Sprintf("%d %d %d", before, len(counts), most)
}

func main() {
	finish(run(size(1500000)))
}
