// What the Go programs share: see ../lib/bench.omg.
package main

import (
	"fmt"
	"os"
	"strconv"
	"strings"
)

func size(fallback int) int {
	if len(os.Args) > 1 {
		n, _ := strconv.Atoi(os.Args[1])
		return n
	}
	return fallback
}

func finish(answer any) {
	fmt.Println(answer)
	path := os.Getenv("OMG_BENCH_RSS")
	if path == "" {
		return
	}
	text, err := os.ReadFile("/proc/self/status")
	if err != nil {
		return
	}
	_, rest, _ := strings.Cut(string(text), "VmHWM:")
	os.WriteFile(path, []byte(strings.Fields(rest)[0]), 0o644)
}
