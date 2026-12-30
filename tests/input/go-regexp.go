package main
import ("bufio";"encoding/hex";"fmt";"os";"regexp";"strings")
func main() {
	s := bufio.NewScanner(os.Stdin); s.Buffer(make([]byte, 1<<26), 1<<26)
	w := bufio.NewWriter(os.Stdout); defer w.Flush()
	for s.Scan() {
		f := strings.Split(s.Text(), " ")
		p, _ := hex.DecodeString(f[0]); t, _ := hex.DecodeString(f[1])
		re, err := regexp.Compile(string(p))
		if err != nil { fmt.Fprintln(w, "E", strings.ReplaceAll(err.Error(), "\n", " ")); continue }
		text := string(t)
		// byte places to characters
		at := make([]int, len(text)+1); n := 0
		for i := range text { at[i] = n; n++ }
		at[len(text)] = n
		var out []string
		for _, m := range re.FindAllStringSubmatchIndex(text, -1) {
			var g []string
			for _, x := range m { if x < 0 { g = append(g, "-") } else { g = append(g, fmt.Sprint(at[x])) } }
			out = append(out, strings.Join(g, ","))
		}
		fmt.Fprintln(w, strings.Join(out, ";"))
	}
}
