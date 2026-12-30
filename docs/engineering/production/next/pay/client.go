package main

import ("fmt";"io";"net/http";"os";"strconv";"sync";"time";"math/rand";"bufio")

func main() {
	base := os.Args[1]; secs, _ := strconv.Atoi(os.Args[2]); f, _ := os.Create(os.Args[3]); w := bufio.NewWriter(f)
	var mu sync.Mutex; count := map[string]int{}; var worst, worstH time.Duration
	tr := &http.Transport{MaxIdleConnsPerHost: 300}; cl := &http.Client{Transport: tr, Timeout: 9 * time.Second}
	end := time.Now().Add(time.Duration(secs) * time.Second); var wg sync.WaitGroup; run := time.Now().UnixNano() % 1000000
	say := func(kind, id string, st int, took time.Duration) { mu.Lock(); fmt.Fprintln(w, kind, id, st); count[kind+" "+strconv.Itoa(st)]++; if kind == "health" { if took > worstH { worstH = took } } else if took > worst { worst = took }; mu.Unlock() }
	for g := 0; g < 200; g++ { wg.Add(1); go func(g int) { defer wg.Done(); r := rand.New(rand.NewSource(int64(g) + run))
		for i := 0; time.Now().Before(end); i++ {
			id := fmt.Sprintf("%d-%d-%d", run, g, i); kind := "ok"; x := r.Float64()
			if g < 3 { kind = "health" } else if x < 0.3 { kind = "note" } else if x < 0.38 { kind = "no" } else if x < 0.42 { kind = "bug" } else if x < 0.4205 { kind = "hang" }
			t := time.Now(); var resp *http.Response; var err error
			switch kind { case "health": resp, err = cl.Get(base + "/health"); case "note": resp, err = cl.Post(base+"/note/"+id, "text/plain", nil); default: resp, err = cl.Post(base+"/pay/"+kind+"/"+id, "text/plain", nil) }
			st := 0; if err == nil { io.Copy(io.Discard, resp.Body); resp.Body.Close(); st = resp.StatusCode } else { time.Sleep(50 * time.Millisecond) }
			say(kind, id, st, time.Since(t)); if kind == "health" { time.Sleep(5 * time.Millisecond) }
		} }(g) }
	wg.Wait(); w.Flush(); fmt.Println(count, "longest", worst, "health", worstH)
}
