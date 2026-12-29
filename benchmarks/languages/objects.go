package main

type Shape interface {
	area() int
	scaled() int
}

type Square struct{ w, scale int }
type Strip struct{ w, scale int }

func (s *Square) area() int   { return s.w * s.w }
func (s *Square) scaled() int { return s.area() * s.scale }
func (s *Strip) area() int    { return s.w * 3 }
func (s *Strip) scaled() int  { return s.area() * s.scale }

func run(n int) int {
	shapes := []Shape{}
	for i := 0; i < 100; i++ {
		if i%2 == 0 {
			shapes = append(shapes, &Square{i, 1})
		} else {
			shapes = append(shapes, &Strip{i, 2})
		}
	}
	total := 0
	for i := 0; i < n; i++ {
		total += shapes[i%100].scaled()
	}
	return total
}

func main() {
	finish(run(size(1500000)))
}
