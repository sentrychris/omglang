package main

import (
	"fmt"
	"strings"
)

func run(n int) string {
	lines := []string{}
	for i := 0; i < n; i++ {
		lines = append(lines, fmt.Sprintf("line %d: the quick brown fox, number %d", i, i*7%1000))
	}
	text := strings.Join(lines, "\n")
	words, upper, digits := 0, 0, 0
	for _, line := range strings.Split(text, "\n") {
		words += len(strings.Split(line, " "))
		up := strings.ToUpper(line)
		if strings.HasSuffix(up, "7") {
			upper++
		}
	}
	for _, c := range text {
		if c >= '0' && c <= '9' {
			digits++
		}
	}
	return fmt.Sprintf("%d %d %d %d", len(text), words, upper, digits)
}

func main() {
	finish(run(size(40000)))
}
