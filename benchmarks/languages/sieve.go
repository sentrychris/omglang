package main

func sieve(n int) int {
	composite := make([]byte, n+1)
	count := 0
	for i := 2; i <= n; i++ {
		if composite[i] != 0 {
			continue
		}
		count++
		for j := i * i; j <= n; j += i {
			composite[j] = 1
		}
	}
	return count
}

func main() {
	finish(sieve(size(20000000)))
}
