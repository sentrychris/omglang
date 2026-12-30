// What Go's net/http finds out about tests/http2/app.omg by HTTP/2.
//
//	client PORT PKI        the last line is "go: N of N right"
//	client PORT PKI PID    ends the server with SIGTERM while many ask: nobody may be left without an answer
package main

import (
	"bytes"
	"context"
	"crypto/tls"
	"crypto/x509"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/http/httptrace"
	"os"
	"strconv"
	"strings"
	"sync"
	"syscall"
	"time"
)

var (
	mu    sync.Mutex
	all   int
	right int
	base  string
	c     *http.Client
	conns = map[string]bool{}
)

func check(name string, ok bool, more ...any) {
	mu.Lock()
	defer mu.Unlock()
	all++
	if ok {
		right++
	} else {
		fmt.Println("wrong:", name, more)
	}
}

func sum(b []byte) uint32 {
	n := uint32(7)
	for _, x := range b {
		n = n*31 + uint32(x)
	}
	return n
}

func pattern(n int) []byte {
	b := make([]byte, n)
	for i := range b {
		b[i] = byte(i*7 + i>>8)
	}
	return b
}

func ask(ctx context.Context, method, path string, body io.Reader, more ...string) (*http.Response, []byte, error) {
	ctx = httptrace.WithClientTrace(ctx, &httptrace.ClientTrace{GotConn: func(i httptrace.GotConnInfo) {
		mu.Lock()
		conns[i.Conn.LocalAddr().String()] = true
		mu.Unlock()
	}})
	req, err := http.NewRequestWithContext(ctx, method, base+path, body)
	if err != nil {
		return nil, nil, err
	}
	for i := 0; i+1 < len(more); i += 2 {
		req.Header.Add(more[i], more[i+1])
	}
	resp, err := c.Do(req)
	if err != nil {
		return nil, nil, err
	}
	defer resp.Body.Close()
	b, err := io.ReadAll(resp.Body)
	return resp, b, err
}

type echo struct {
	Method, Version, Host, Path string
	Headers                     map[string]string
	Size                        int
	Sum                         uint32
	Secure                      bool
}

// Hides how long it is.
type stream struct{ io.Reader }

func main() {
	pem, err := os.ReadFile(os.Args[2] + "/ca.pem")
	if err != nil {
		fmt.Println(err)
		os.Exit(1)
	}
	pool := x509.NewCertPool()
	pool.AppendCertsFromPEM(pem)
	c = &http.Client{Timeout: 60 * time.Second, Transport: &http.Transport{
		TLSClientConfig: &tls.Config{RootCAs: pool, ServerName: "site.test"}, ForceAttemptHTTP2: true, DisableCompression: true,
	}}
	base = "https://127.0.0.1:" + os.Args[1]
	bg := context.Background()

	if len(os.Args) > 3 {
		toTheEnd()
		return
	}
	r, b, err := ask(bg, "GET", "/", nil)
	check("the first one", err == nil && r.ProtoMajor == 2 && r.StatusCode == 200 && string(b) == "hello, world\n", err, r, string(b))
	if err != nil {
		fmt.Println("go: 0 of 1 right")
		return
	}

	var wg sync.WaitGroup
	at := func(n int, f func(i int)) {
		for i := 0; i < n; i++ {
			wg.Add(1)
			go func() { defer wg.Done(); f(i) }()
		}
		wg.Wait()
	}
	// More at once than the server allows on one connection.
	at(400, func(i int) {
		size := i * 37 % 9000
		body := pattern(size)
		r, b, err := ask(bg, "POST", fmt.Sprintf("/echo/../echo?i=%d", i), bytes.NewReader(body), "X-Number", fmt.Sprint(i))
		var e echo
		if err == nil {
			json.Unmarshal(b, &e)
		}
		check("many small ones", err == nil && r.StatusCode == 200 && e.Size == size && e.Sum == sum(body) && e.Version == "2" && e.Method == "POST" && e.Path == "/echo" && e.Headers["x-number"] == fmt.Sprint(i) && e.Secure, i, err, string(b))
	})
	// Bodies that are larger than what may come unasked, more of them than there is room for.
	at(24, func(i int) {
		body := pattern(1000000 - i)
		var from io.Reader = bytes.NewReader(body)
		if i%2 == 1 {
			from = stream{from}
		}
		r, b, err := ask(bg, "POST", "/back", from)
		check("large ones there and back", err == nil && r.StatusCode == 200 && bytes.Equal(b, body), i, err, len(b))
	})
	at(20, func(i int) {
		n := 100000*i + i
		r, b, err := ask(bg, "GET", fmt.Sprintf("/bytes/%d", n), nil)
		check("large answers", err == nil && r.StatusCode == 200 && bytes.Equal(b, pattern(n)) && r.ContentLength == int64(n), i, err, len(b))
	})
	at(20, func(i int) {
		r, b, err := ask(bg, "GET", fmt.Sprintf("/pieces/%d", i), nil)
		check("answers in pieces", err == nil && r.StatusCode == 200 && bytes.Equal(b, bytes.Repeat(pattern(50000), i)), i, err, len(b))
	})
	begun := time.Now()
	at(80, func(i int) {
		_, b, err := ask(bg, "GET", "/wait/300", nil)
		check("handlers that wait", err == nil && string(b) == "waited\n", err)
	})
	check("they wait beside each other", time.Since(begun) < 3*time.Second, time.Since(begun))

	r, b, err = ask(bg, "POST", "/echo", bytes.NewReader(pattern(1048577)))
	check("a body that is too large", err == nil && r.StatusCode == 413, err, r)
	r, b, err = ask(bg, "POST", "/echo", stream{bytes.NewReader(pattern(3000000))})
	check("one that does not say so before", err == nil && r.StatusCode == 413, err, r)
	r, b, err = ask(bg, "GET", "/echo", nil, "X-Long", strings.Repeat("x", 20000))
	check("headers that are too large", err != nil || r.StatusCode == 431, err, r)
	r, b, err = ask(bg, "POST", "/echo", bytes.NewReader(pattern(300000)), "Expect", "100-continue")
	check("a body that waits to be welcome", err == nil && r.StatusCode == 200, err, r)
	r, b, err = ask(bg, "HEAD", "/bytes/70000", nil)
	check("HEAD", err == nil && r.StatusCode == 200 && r.ContentLength == 70000 && len(b) == 0, err, r)
	r, b, err = ask(bg, "GET", "/headers", nil)
	check("headers", err == nil && len(r.Header["Set-Cookie"]) == 2 && r.Header.Get("X-Up") == "Yes" && r.Header.Get("Connection") == "", err, r)
	r, b, err = ask(bg, "GET", "/echo", nil, "Cookie", "a=1", "Cookie", "b=2")
	var e echo
	json.Unmarshal(b, &e)
	check("cookies", err == nil && e.Headers["cookie"] == "a=1; b=2", err, string(b))
	r, b, err = ask(bg, "GET", "/broken", nil)
	check("an answer that breaks off", err != nil, r, string(b))
	r, b, err = ask(bg, "GET", "/nowhere", nil)
	check("404", err == nil && r.StatusCode == 404, err, r)

	// Trailers are read and dropped.
	pr, pw := io.Pipe()
	req, _ := http.NewRequest("POST", base+"/echo", pr)
	req.Trailer = http.Header{"X-Last": nil}
	go func() {
		pw.Write([]byte("hello"))
		req.Trailer.Set("X-Last", "yes")
		pw.Close()
	}()
	resp, err := c.Do(req)
	if err == nil {
		b, _ = io.ReadAll(resp.Body)
		resp.Body.Close()
		json.Unmarshal(b, &e)
	}
	check("trailers", err == nil && e.Size == 5, err, string(b))

	// Taken back while they are at work: the handlers end, and the connection stays good.
	at(50, func(i int) {
		ctx, stop := context.WithTimeout(bg, time.Duration(20+i)*time.Millisecond)
		defer stop()
		_, _, err := ask(ctx, "GET", "/wait/20000", nil)
		check("one that is taken back", err != nil)
	})
	time.Sleep(100 * time.Millisecond)
	r, b, err = ask(bg, "GET", "/work", nil)
	check("nobody works for those", err == nil && strings.Contains(string(b), "\"at_work\":0"), err, string(b))
	check("few connections for all of this", len(conns) <= 12, len(conns))
	fmt.Printf("go: %d of %d right\n", right, all)
}

func toTheEnd() {
	pid, _ := strconv.Atoi(os.Args[3])
	go func() {
		time.Sleep(500 * time.Millisecond)
		p, _ := os.FindProcess(pid)
		p.Signal(syscall.SIGTERM)
	}()
	var wg sync.WaitGroup
	for i := 0; i < 60; i++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			for {
				path := "/"
				if i%3 == 0 {
					path = "/wait/40"
				} else if i%3 == 1 {
					path = "/bytes/100000"
				}
				r, b, err := ask(context.Background(), "POST", "/back", bytes.NewReader(pattern(3000)))
				if err == nil {
					check("one with a body", r.StatusCode == 200 && len(b) == 3000)
					r, b, err = ask(context.Background(), "GET", path, nil)
				}
				if err != nil {
					// Nobody listens any more: that is the end that it should have.
					check("the end", strings.Contains(err.Error(), "connection refused"), err)
					return
				}
				check("an answer", r.StatusCode == 200, r.StatusCode)
			}
		}()
	}
	wg.Wait()
	fmt.Printf("go: %d of %d right\n", right, all)
}
