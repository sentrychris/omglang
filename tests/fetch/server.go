// A server for tests/fetch.sh, on Go's net/http. tests/fetch/server.js is the same on Node's.
package main

import (
	"bytes"
	"compress/flate"
	"compress/gzip"
	"compress/zlib"
	"encoding/json"
	"fmt"
	"io"
	"net"
	"net/http"
	"os"
	"strconv"
	"strings"
	"sync/atomic"
)

func main() {
	var connections atomic.Int64
	var text bytes.Buffer
	for i := 0; i < 100000; i++ {
		fmt.Fprintf(&text, "%d %d\n", i, i*i)
	}
	long := text.Bytes()
	packed := map[string][]byte{}
	pack := func(name string, parts [][]byte, open func(io.Writer) io.WriteCloser) {
		var b bytes.Buffer
		for _, part := range parts {
			w := open(&b)
			w.Write(part)
			w.Close()
		}
		packed[name] = b.Bytes()
	}
	pack("gzip", [][]byte{long}, func(w io.Writer) io.WriteCloser { return gzip.NewWriter(w) })
	pack("several", [][]byte{long[:700000], long[700000:]}, func(w io.Writer) io.WriteCloser { return gzip.NewWriter(w) })
	pack("deflate", [][]byte{long}, func(w io.Writer) io.WriteCloser { return zlib.NewWriter(w) })
	pack("bare", [][]byte{long}, func(w io.Writer) io.WriteCloser { z, _ := flate.NewWriter(w, 6); return z })

	handle := func(w http.ResponseWriter, r *http.Request) {
		body, _ := io.ReadAll(r.Body)
		h := w.Header()
		say := func(s string) { io.WriteString(w, s) }
		path := r.URL.Path
		switch {
		case path == "/hello":
			h.Set("Content-Type", "text/plain")
			say("hello")
		case path == "/connections":
			say(strconv.FormatInt(connections.Load(), 10))
		case path == "/long":
			h.Set("Content-Length", strconv.Itoa(len(long)))
			w.Write(long)
		case path == "/chunked":
			for at, n := 0, 1; at < len(long); at, n = at+n, n*3%40009+1 {
				w.Write(long[at:min(at+n, len(long))])
				if n%7 == 0 {
					w.(http.Flusher).Flush()
				}
			}
		case strings.HasPrefix(path, "/packed/"):
			how := path[8:]
			b, there := packed[how]
			if !there {
				w.WriteHeader(501)
				return
			}
			h.Set("Content-Encoding", map[string]string{"bare": "deflate", "several": "gzip", "gzip": "gzip", "deflate": "deflate"}[how])
			w.Write(b)
		case path == "/echo":
			sum := 7
			for _, b := range body {
				sum = (sum*31 + int(b)) % 1000003
			}
			size := ""
			if r.ContentLength > 0 || r.Header.Get("Content-Length") != "" {
				size = strconv.FormatInt(r.ContentLength, 10)
			}
			h.Set("Content-Type", "application/json")
			out, _ := json.Marshal(map[string]any{"method": r.Method, "address": r.URL.String(), "type": r.Header.Get("Content-Type"), "size": size, "coded": strings.Join(r.TransferEncoding, ","),
				"auth": r.Header.Get("Authorization"), "cookie": r.Header.Get("Cookie"), "mine": r.Header.Get("X-Mine"), "body": len(body), "sum": sum})
			w.Write(out)
		case strings.HasPrefix(path, "/status/"):
			status, _ := strconv.Atoi(path[8:])
			w.WriteHeader(status)
			if status != 204 && status != 304 {
				say("so be it")
			}
		case strings.HasPrefix(path, "/to/"):
			status, _ := strconv.Atoi(path[4:])
			h.Set("Location", "../echo?led=here")
			w.WriteHeader(status)
			say("over there")
		case path == "/hints":
			h.Set("Link", "</a.css>; rel=preload")
			w.WriteHeader(103)
			h.Del("Link")
			say("with hints")
		case path == "/trailers":
			h.Set("Trailer", "X-Sum")
			say("with ")
			w.(http.Flusher).Flush()
			say("trailers")
			h.Set("X-Sum", "1")
		case path == "/close":
			h.Set("Connection", "close")
			say("bye")
		case path == "/set":
			h.Add("Set-Cookie", "a=1; Path=/")
			h.Add("Set-Cookie", "b=2; Path=/echo; HttpOnly")
			h.Add("Set-Cookie", "c=3; Path=/other")
			say("set")
		default:
			w.WriteHeader(404)
			say("nothing here")
		}
	}
	server := &http.Server{Addr: "127.0.0.1:" + os.Args[1], Handler: http.HandlerFunc(handle), ConnState: func(_ net.Conn, s http.ConnState) {
		if s == http.StateNew {
			connections.Add(1)
		}
	}}
	fmt.Println("ready")
	fmt.Println(server.ListenAndServe())
}
