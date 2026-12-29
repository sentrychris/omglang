package main

import (
	"encoding/json"
	"fmt"
)

type Row struct {
	ID    int      `json:"id"`
	Name  string   `json:"name"`
	Tags  []string `json:"tags"`
	Price float64  `json:"price"`
	OK    bool     `json:"ok"`
}

func run(n int) string {
	rows := []Row{}
	for i := 0; i < n; i++ {
		rows = append(rows, Row{i, fmt.Sprintf("item %d", i), []string{"a", "b\n"}, float64(i) + 0.5, i%3 == 0})
	}
	text, _ := json.Marshal(rows)
	// Into values of any kind, as the languages without types do it.
	var back []any
	json.Unmarshal(text, &back)
	sum := 0
	for _, v := range back {
		r := v.(map[string]any)
		sum += int(r["id"].(float64)) + len(r["name"].(string)) + len(r["tags"].([]any))
	}
	return fmt.Sprintf("%d %d", len(text), sum)
}

func main() {
	finish(run(size(15000)))
}
