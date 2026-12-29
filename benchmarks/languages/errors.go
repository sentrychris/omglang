package main

import (
	"errors"
	"fmt"
	"strconv"
)

// What went wrong is given back, as is usual in Go.
func inner(i int) (int, error) {
	if i%3 == 0 {
		return 0, errors.New("RuntimeError: no")
	}
	return i, nil
}

func middle(i int) (int, error) {
	label := "turn " + strconv.Itoa(i)
	v, err := inner(i)
	if err != nil {
		return 0, err
	}
	return v + len(label), nil
}

func main() {
	good, bad := 0, 0
	for i := range size(400000) {
		v, err := middle(i)
		if err != nil {
			bad += len(err.Error())
		} else {
			good += v
		}
	}
	finish(fmt.Sprintf("%d %d", good, bad))
}
