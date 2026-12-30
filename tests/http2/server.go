// A server of Go's net/http for tests/http2/ask.omg: server PORT plain|PKI
// It says "ready" once it listens.
package main

import (
	"bytes"
	"fmt"
	"io"
	"net"
	"net/http"
	"os"
	"path"
	"time"
)

func main() {
	mux := http.NewServeMux()
	mux.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/" {
			http.NotFound(w, r)
			return
		}
		w.Write([]byte("hello, world\n"))
	})
	mux.HandleFunc("/back", func(w http.ResponseWriter, r *http.Request) {
		b, err := io.ReadAll(r.Body)
		if err != nil {
			fmt.Println(err)
		}
		w.Write(b)
	})
	mux.HandleFunc("/early", func(w http.ResponseWriter, r *http.Request) { w.WriteHeader(413); w.Write([]byte("no")) })
	mux.HandleFunc("/bytes/", func(w http.ResponseWriter, r *http.Request) {
		n := 0
		fmt.Sscan(path.Base(r.URL.Path), &n)
		w.Write(bytes.Repeat([]byte("x"), n))
	})
	mux.HandleFunc("/wait/", func(w http.ResponseWriter, r *http.Request) {
		n := 0
		fmt.Sscan(path.Base(r.URL.Path), &n)
		time.Sleep(time.Duration(n) * time.Millisecond)
		w.Write([]byte("waited\n"))
	})
	mux.HandleFunc("/trailers", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Trailer", "X-Sum")
		w.Write([]byte("body"))
		w.Header().Set("X-Sum", "9")
	})
	mux.HandleFunc("/broken", func(w http.ResponseWriter, r *http.Request) {
		w.Write([]byte("some"))
		w.(http.Flusher).Flush()
		panic(http.ErrAbortHandler)
	})
	mux.HandleFunc("/hints", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Link", "</a.css>")
		w.WriteHeader(103)
		w.Write([]byte("after"))
	})
	mux.HandleFunc("/echo", func(w http.ResponseWriter, r *http.Request) {
		fmt.Fprintf(w, "%s %s %s %q %q", r.Proto, r.Method, r.Host, r.Header["Cookie"], r.Header["X-Many"])
	})
	s := &http.Server{Handler: mux}
	l, err := net.Listen("tcp", "127.0.0.1:"+os.Args[1])
	if err != nil {
		fmt.Println(err)
		os.Exit(1)
	}
	fmt.Println("ready")
	if os.Args[2] == "plain" {
		p := new(http.Protocols)
		p.SetUnencryptedHTTP2(true)
		p.SetHTTP1(true)
		s.Protocols = p
		fmt.Println(s.Serve(l))
	}
	fmt.Println(s.ServeTLS(l, os.Args[2]+"/p256.pem", os.Args[2]+"/p256.key"))
}
