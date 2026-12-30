// primes.go COPIES: how many primes there are in 200 pieces of the numbers to 2,000,000.
package main

import (
	"fmt"
	"os"
	"strconv"
)

func primesIn(piece int) int {
	found := 0
	for n := piece * 10000; n < (piece+1)*10000; n++ {
		if n < 2 {
			continue
		}
		d := 2
		for d*d <= n && n%d != 0 {
			d++
		}
		if d*d > n {
			found++
		}
	}
	return found
}

func main() {
	copies, _ := strconv.Atoi(os.Args[1])
	pieces := make(chan int)
	results := make(chan int)
	for i := 0; i < copies; i++ {
		go func() {
			for piece := range pieces {
				results <- primesIn(piece)
			}
		}()
	}
	go func() {
		for i := 0; i < 200; i++ {
			pieces <- i
		}
		close(pieces)
	}()
	all := 0
	for i := 0; i < 200; i++ {
		all += <-results
	}
	fmt.Println(all)
}
