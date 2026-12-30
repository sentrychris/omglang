package main

// load -c 64 -d 10s -url http://... [-post body-template -key k]  prints rate and percentiles.
import (
	"crypto/hmac"
	"crypto/sha256"
	"crypto/tls"
	"crypto/x509"
	"os"
	"encoding/hex"
	"flag"
	"fmt"
	"io"
	"math/rand"
	"net/http"
	"sort"
	"strings"
	"sync"
	"time"
)

func main() {
	c := flag.Int("c", 64, "connections")
	d := flag.Duration("d", 10*time.Second, "how long")
	url := flag.String("url", "", "address; {n} is a random number to -n")
	n := flag.Int("n", 1000, "")
	post := flag.String("post", "", "body")
	key := flag.String("key", "a secret for tests", "")
	fresh := flag.Bool("fresh", false, "a new connection for each")
	rate := flag.Int("rate", 0, "requests a second in all, 0 as many as it can")
	ca := flag.String("ca", "", "authority")
	v12 := flag.Bool("v12", false, "TLS 1.2 only")
	aes := flag.Bool("aes", false, "AES-128-GCM only (1.2)")
	resume := flag.Bool("resume", false, "take up earlier sessions")
	flag.Parse()
	conf := &tls.Config{}
	if *ca != "" { pem, e := os.ReadFile(*ca); if e != nil { panic(e) }; p := x509.NewCertPool(); p.AppendCertsFromPEM(pem); conf.RootCAs = p }
	if *v12 { conf.MaxVersion = tls.VersionTLS12 }
	if *aes { conf.CipherSuites = []uint16{tls.TLS_ECDHE_ECDSA_WITH_AES_128_GCM_SHA256, tls.TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256} }
	if *resume { conf.ClientSessionCache = tls.NewLRUClientSessionCache(1000) }
	tr := &http.Transport{MaxIdleConnsPerHost: *c, DisableKeepAlives: *fresh, DisableCompression: true, TLSClientConfig: conf}
	cl := &http.Client{Transport: tr, Timeout: 60 * time.Second}
	var mu sync.Mutex
	var all []time.Duration
	codes := map[string]int{}
	end := time.Now().Add(*d)
	var wg sync.WaitGroup
	for i := 0; i < *c; i++ {
		wg.Add(1)
		go func(i int) {
			defer wg.Done()
			r := rand.New(rand.NewSource(int64(i) + time.Now().UnixNano()))
			var mine []time.Duration
			seen := map[string]int{}
			next := time.Now()
			for time.Now().Before(end) {
				if *rate > 0 {
					next = next.Add(time.Duration(float64(*c) / float64(*rate) * 1e9))
					time.Sleep(time.Until(next))
				}
				num := fmt.Sprint(1 + r.Intn(*n))
				t := time.Now()
				var res *http.Response
				var err error
				u := strings.ReplaceAll(*url, "{n}", num)
				if *post != "" {
					b := strings.ReplaceAll(*post, "{n}", num)
					b = strings.ReplaceAll(b, "{u}", fmt.Sprint(r.Int63()))
					m := hmac.New(sha256.New, []byte(*key))
					m.Write([]byte(b))
					q, _ := http.NewRequest("POST", u, strings.NewReader(b))
					q.Header.Set("X-Key", "tests:"+hex.EncodeToString(m.Sum(nil)))
					res, err = cl.Do(q)
				} else {
					res, err = cl.Get(u)
				}
				if err != nil {
					s := err.Error()
					if len(s) > 60 { s = s[len(s)-60:] }
					seen[s]++
					continue
				}
				io.Copy(io.Discard, res.Body)
				res.Body.Close()
				seen[fmt.Sprint(res.StatusCode)]++
				mine = append(mine, time.Since(t))
			}
			mu.Lock()
			all = append(all, mine...)
			for k, v := range seen { codes[k] += v }
			mu.Unlock()
		}(i)
	}
	wg.Wait()
	sort.Slice(all, func(a, b int) bool { return all[a] < all[b] })
	p := func(q float64) time.Duration { if len(all) == 0 { return 0 }; return all[int(q*float64(len(all)-1))].Round(10 * time.Microsecond) }
	fmt.Printf("%8.0f/s  p50 %v  p99 %v  p99.9 %v  max %v  %v\n", float64(len(all))/d.Seconds(), p(.5), p(.99), p(.999), p(1), codes)
}
