package main

import "fmt"

func fill(n, seed int) [][]float64 {
	rows := make([][]float64, 0, n)
	for i := 0; i < n; i++ {
		row := make([]float64, 0, n)
		for j := 0; j < n; j++ {
			row = append(row, float64((i*seed+j)%10))
		}
		rows = append(rows, row)
	}
	return rows
}

func multiply(a, b [][]float64, n int) [][]float64 {
	out := make([][]float64, 0, n)
	for i := 0; i < n; i++ {
		ai := a[i]
		row := make([]float64, 0, n)
		for j := 0; j < n; j++ {
			sum := 0.0
			for k := 0; k < n; k++ {
				sum += ai[k] * b[k][j]
			}
			row = append(row, sum)
		}
		out = append(out, row)
	}
	return out
}

func main() {
	n := size(250)
	m := multiply(fill(n, 3), fill(n, 7), n)
	t := 0.0
	for i := 0; i < n; i++ {
		t += m[i][i]
	}
	finish(fmt.Sprintf("%.1f", t))
}
