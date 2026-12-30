// The same odd requests for std/http (same.omg) and for Go's net/http: which are refused, and
// what is understood of the others.
//
//	compare PORT COUNT SEED [-v]
//
// A request is an ordinary one with one to three things changed. Behind each comes an ordinary
// one, which shows where the server believes the first one to end. Where the two do not agree,
// one of the changes has to be in the list `known`, with the reason.
package main

import (
	"bytes"
	"fmt"
	"io"
	"log"
	"math/rand"
	"net"
	"net/http"
	"os"
	"path"
	"sort"
	"strconv"
	"strings"
	"sync"
	"time"
)

func spelled(s string) string {
	var b strings.Builder
	for i := 0; i < len(s); i++ {
		if c := s[i]; c > 32 && c < 127 && c != '%' {
			b.WriteByte(c)
		} else {
			fmt.Fprintf(&b, "%%%02x", c)
		}
	}
	return b.String()
}

func show(w http.ResponseWriter, r *http.Request) {
	body, err := io.ReadAll(r.Body)
	if err != nil {
		w.Header().Set("Connection", "close")
		http.Error(w, "body", 400)
		return
	}
	p := path.Clean("/" + r.URL.Path)
	if p != "/" && (strings.HasSuffix(r.URL.Path, "/") || strings.HasSuffix(r.URL.Path, "/.") || strings.HasSuffix(r.URL.Path, "/..")) {
		p += "/"
	}
	fmt.Fprintf(w, "%s %s host=%s x=%s body=%s", r.Method, spelled(p), spelled(r.Host), spelled(strings.Join(r.Header["X"], ", ")), spelled(string(body)))
}

type change struct {
	name string
	do   func(r *request)
}
type request struct {
	line, end, body string
	headers         []string
}

func (r *request) bytes() string {
	return r.line + r.end + strings.Join(r.headers, "") + r.end + r.body
}

// What std/http does otherwise, and why.
var known = map[string]string{
	// It takes what Go refuses:
	"blank lines before":                            "RFC 9112, 2.2: at least one is to be ignored",
	"chunks 5%20;a=b%0d%0ahello%0d%0a0%0d%0a%0d%0a": "RFC 9112, 7.1.1: blanks before the ; are to be taken",
	// It refuses what Go takes:
	"absolute ftp":                        "this is no proxy",
	"absolute without a host":             "an address has a host",
	"absolute with a name":                "a password has no place in an address, RFC 9110, 4.2.4",
	"method CONNECT":                      "this is no proxy",
	"path ..":                             "a path that climbs above the root is a mistake or an attack",
	"path %2e":                            "the same",
	"path %2e%2e%2f":                      "the same",
	"path %ff":                            "a path is UTF-8 here, and what a program gets is always whole text",
	"path NUL":                            "no file and no route has one, and other programs stop reading there",
	"path *":                              "only OPTIONS has it, RFC 9112, 3.2.4",
	"host :80":                            "programs put it into links and pages, so it is a name or a number and a port, and nothing else",
	"host a:b":                            "the same",
	"host a:80:80":                        "the same",
	"host a,b":                            "the same",
	"host a;b":                            "the same",
	"host *":                              "the same",
	"host a'b":                            "the same",
	"host (a)":                            "the same",
	"host a&b=c":                          "the same",
	"host a!$+~":                          "the same",
	"host a%20b":                          "the same",
	"host a%zz":                           "the same",
	"host [::1":                           "the same",
	"header folded":                       "RFC 9112, 5.2: refuse it, or change it",
	"header folded by a tab":              "the same",
	"header only a blank":                 "the same",
	"length twice":                        "RFC 9110, 8.6: refuse it, or take one if all are the same",
	"coding and length":                   "RFC 9112, 6.3: this ought to be an error, others may believe the length",
	"length and coding":                   "the same",
	"chunks 5%0d%0ahello%0d%0a0%0d%0a%0a": "every line of a chunked body ends in CR LF, or others see other ends",
	"chunks 5%0d%0ahello%0d%0a0%0d%0aX:%20y%0a%0d%0a":       "the same",
	"chunks 5%0d%0ahello%0d%0a0%0d%0aX%20:%20y%0d%0a%0d%0a": "a trailer is as strict as a header",
	// Both take it:
	"header value in Latin-1": "what is no UTF-8 is read as Latin-1, so that a program always gets text",
	"path #":                  "what is behind a # is not for the server; Go has it in the path",
}

func reason(names []string, raw string) string {
	for _, n := range names {
		if why, ok := known[n]; ok {
			return n + ": " + why
		}
	}
	if strings.HasPrefix(raw, "\r\n") {
		return known["blank lines before"]
	}
	if strings.Contains(raw, "\nExpect: x") {
		return "Go looks at the first Expect only; what nobody can promise is a 417, RFC 9110, 10.1.1"
	}
	coded := strings.Contains(raw, "\nTransfer-Encoding")
	switch lengths := strings.Count(raw, "\nContent-Length"); {
	case lengths > 1:
		return known["length twice"]
	case lengths == 1 && coded:
		return known["length and coding"]
	case coded && strings.Contains(raw, " HTTP/1.0"):
		return "RFC 9112, 6.1: chunks in HTTP/1.0 are a mistake; Go sees no body and closes"
	}
	return ""
}

var changes []change

func add(name string, do func(r *request)) { changes = append(changes, change{name, do}) }

func init() {
	header := func(name, h string) { add(name, func(r *request) { r.headers = append(r.headers, h) }) }
	first := func(name, line string) { add(name, func(r *request) { r.line = line }) }
	for _, m := range []string{"get", "BREW", "G(T", "GET\t", " GET", "", "G\x00T", "OPTIONS", "DELETE", "M-SEARCH", "CONNECT", "TRACE", "PRI", "G\xc3\x89T"} {
		m := m
		add("method "+m, func(r *request) { _, p, v := r.parts(); r.line = m + p + v })
	}
	for _, v := range []string{"HTTP/1.0", "HTTP/1.2", "HTTP/2.0", "HTTP/0.9", "HTTP/1.10", "HTTP/01.1", "http/1.1", "HTTP/1.1 ", "HTTP/1", "HTTP/1.", "", "HTTP /1.1", "HTTP/1.1x"} {
		v := v
		add("version "+v, func(r *request) { m, p, _ := r.parts(); r.line = m + p + v })
	}
	paths := map[string]string{"path ..": "/../x", "path a/..": "/a/../x", "path %2e": "/%2e%2e/x", "path %2e%2e%2f": "/%2e%2e%2fx", "path //": "//x//y", "path %zz": "/%zz", "path %": "/%", "path %4": "/%4",
		"path NUL": "/%00", "path with a NUL": "/a\x00b", "path %0a": "/a%0ab", "path with a blank": "/a b", "path with a tab": "/a\tb", "path #": "/a#b", "path \\": "/a\\b", "path ?": "/?a=%zz", "path in UTF-8": "/\xc3\xa9", "path %ff": "/%ff",
		"path DEL": "/a\x7fb", "path ;": "/a;b", "path without /": "a", "path *": "*", "path empty": "", "absolute": "http://a/x", "absolute https": "https://b/x", "absolute without a path": "http://a", "absolute with a name": "http://u:p@a/x", "absolute ftp": "ftp://a/x",
		"absolute without a host": "http:///x", "absolute with a port": "http://a:80/x", "path ://": "/http://b/", "path <>": "/<x>", "path \"": "/\"", "path %2f": "/a%2fb", "path + ": "/a+b", "path .": "/./x/.", "path [": "/a[0]"}
	var names []string
	for n := range paths {
		names = append(names, n)
	}
	sort.Strings(names)
	for _, n := range names {
		p := paths[n]
		add(n, func(r *request) { m, _, v := r.parts(); r.line = m + " " + p + " " + v })
	}
	first("line without a blank", "GET")
	first("empty line", "")
	first("line with two blanks", "GET  / HTTP/1.1")
	add("blank lines before", func(r *request) { r.line = "\r\n\r\n" + r.line })
	add("line feeds only", func(r *request) {
		r.end = "\n"
		for i := range r.headers {
			r.headers[i] = strings.Replace(r.headers[i], "\r\n", "\n", 1)
		}
	})
	for _, h := range []string{"", "a:80", "a:", ":80", "a:b", "a:80:80", "[::1]", "[::1]:80", "[::1", "a/b", "a b", "a@b", "a,b", "a?b", "a#b", "<a>", "a\"", "a\\b", "a%20b", "a%zz", "\xc3\xa9", "a;b", "a_b", "*", "a.", "a|b", "a^b", "a`b", "a{b}", "a'b", "(a)", "a&b=c", "a!$+~"} {
		h := h
		add("host "+h, func(r *request) { r.headers[0] = "Host: " + h + "\r\n" })
	}
	add("no host", func(r *request) { r.headers[0] = "" })
	header("host twice", "Host: a\r\n")
	header("host twice, another", "Host: b\r\n")
	for n, h := range map[string]string{"blank before the colon": "X : 1\r\n", "tab before the colon": "X\t: 1\r\n", "folded": "X: 1\r\n 2\r\n", "folded by a tab": "X: 1\r\n\t2\r\n", "no colon": "X\r\n", "no name": ": 1\r\n",
		"name with a bracket": "X(: 1\r\n", "name in UTF-8": "\xc3\xa9: 1\r\n", "name with a NUL": "X\x00: 1\r\n", "NUL in a value": "X: 1\x002\r\n", "CR in a value": "X: 1\r2\r\n", "CR at the end of a value": "X: 1\r\r\n", "DEL in a value": "X: 1\x7f\r\n",
		"BEL in a value": "X: 1\x07\r\n", "tab in a value": "X: 1\t2\r\n", "value in UTF-8": "X: \xc3\xa9\r\n", "value in Latin-1": "X: \xe9\r\n", "empty value": "X:\r\n", "blanks around a value": "X:  1 \t \r\n", "VT around a value": "X: \x0b1\x0b\r\n", "twice": "X: 1\r\nX: 2\r\n",
		"in small letters": "x: 1\r\n", "only a blank": " \r\n", "quote": "X: \"1\r\n", "LF inside": "X: 1\nY: 2\r\n", "_ in a name": "X_Y: 1\r\n", "name with a slash": "X/Y: 1\r\n", "Expect": "Expect: 100-continue\r\n", "Expect of something else": "Expect: x\r\n", "Expect empty": "Expect:\r\n",
		"close": "Connection: close\r\n", "keep-alive": "Connection: keep-alive\r\n", "Upgrade": "Connection: Upgrade\r\nUpgrade: h2c\r\n", "Trailer": "Trailer: X\r\n"} {
		names, h := n, h
		header("header "+names, h)
	}
	sort.Slice(changes, func(i, j int) bool { return changes[i].name < changes[j].name })
	for _, n := range []string{"5", "0", "3", "10", "-1", "+5", " 5 ", "5 5", "5,5", "5, 5", "5;", "0x5", "5.0", "", "05", "1e0", "99999999999999999999", "9223372036854775807", "9223372036854775808", "\t5", "5\x0b", "\xd9\xa5"} {
		n := n
		add("length "+n, func(r *request) {
			post(r)
			r.headers = append(r.headers, "Content-Length: "+n+"\r\n")
			r.body = "hello"
		})
	}
	add("length twice", func(r *request) {
		post(r)
		r.headers = append(r.headers, "Content-Length: 5\r\nContent-Length: 5\r\n")
		r.body = "hello"
	})
	add("lengths that differ", func(r *request) {
		post(r)
		r.headers = append(r.headers, "Content-Length: 5\r\nContent-Length: 3\r\n")
		r.body = "hello"
	})
	add("body without a length", func(r *request) { post(r); r.body = "hello" })
	for _, c := range []string{"chunked", "Chunked", " chunked ", "chunked, chunked", "gzip, chunked", "chunked, gzip", "identity", "identity, chunked", "gzip", "", "xchunked", "chunkedx", "\"chunked\"", "chunked;q=1", "\x0bchunked", "chunked,", ",chunked", "chun ked"} {
		c := c
		add("coding "+c, func(r *request) {
			post(r)
			r.headers = append(r.headers, "Transfer-Encoding: "+c+"\r\n")
			r.body = "5\r\nhello\r\n0\r\n\r\n"
		})
	}
	add("coding twice", func(r *request) {
		post(r)
		r.headers = append(r.headers, "Transfer-Encoding: chunked\r\nTransfer-Encoding: chunked\r\n")
		r.body = "5\r\nhello\r\n0\r\n\r\n"
	})
	add("coding and length", func(r *request) {
		post(r)
		r.headers = append(r.headers, "Transfer-Encoding: chunked\r\nContent-Length: 5\r\n")
		r.body = "5\r\nhello\r\n0\r\n\r\n"
	})
	add("length and coding", func(r *request) {
		post(r)
		r.headers = append(r.headers, "Content-Length: 15\r\nTransfer-Encoding: chunked\r\n")
		r.body = "5\r\nhello\r\n0\r\n\r\n"
	})
	add("coding with a blank before the colon", func(r *request) {
		post(r)
		r.headers = append(r.headers, "Transfer-Encoding : chunked\r\n")
		r.body = "5\r\nhello\r\n0\r\n\r\n"
	})
	for _, b := range []string{"5\nhello\r\n0\r\n\r\n", "5\r\nhello\n0\r\n\r\n", "5\r\nhello\r\n0\n\r\n", "5\r\nhello\r\n0\r\n\n", "5\r\nhelloX\r\n0\r\n\r\n", "5\r\nhell\r\n0\r\n\r\n", "+5\r\nhello\r\n0\r\n\r\n", "-5\r\nhello\r\n0\r\n\r\n", "0x5\r\nhello\r\n0\r\n\r\n", " 5\r\nhello\r\n0\r\n\r\n",
		"5 \r\nhello\r\n0\r\n\r\n", "5\t\r\nhello\r\n0\r\n\r\n", "5;a\r\nhello\r\n0\r\n\r\n", "5;a=b\r\nhello\r\n0\r\n\r\n", "5 ;a=b\r\nhello\r\n0\r\n\r\n", "5;\r\nhello\r\n0\r\n\r\n", "5;a=\"b\r\nc\"\r\nhello\r\n0\r\n\r\n", "5;a\nb\r\nhello\r\n0\r\n\r\n", "5;a\rb\r\nhello\r\n0\r\n\r\n",
		"5\rhello\r\n0\r\n\r\n", "\r\n5\r\nhello\r\n0\r\n\r\n", "g\r\n\r\n", "5_0\r\nhello\r\n0\r\n\r\n", "00005\r\nhello\r\n0000\r\n\r\n", "00000000000000000005\r\nhello\r\n0\r\n\r\n", "10000000000000005\r\nhello\r\n0\r\n\r\n", "5\r\nhello\r\n0\r\nX: y\r\n\r\n", "5\r\nhello\r\n0\r\nX : y\r\n\r\n", "5\r\nhello\r\n0\r\nX\r\n\r\n",
		"5\r\nhello\r\n0\r\nContent-Length: 9\r\n\r\n", "5\r\nhello\r\n0\r\n X: y\r\n\r\n", "5\r\nhello\r\n0\r\nX: y\n\r\n", "5\r\nhello\r\n", "5\r\nhello\r\n0\r\n", "5\r\nhel", "2\r\nhe\r\n3\r\nllo\r\n0\r\n\r\n", "A\r\nhellohello\r\na\r\nhellohello\r\n0\r\n\r\n", "0\r\n\r\n", "5,\r\nhello\r\n0\r\n\r\n"} {
		b := b
		add("chunks "+spelled(b), func(r *request) { post(r); r.headers = append(r.headers, "Transfer-Encoding: chunked\r\n"); r.body = b })
	}
}

// A request line in its three parts, as far as there are so many.
func (r *request) parts() (string, string, string) {
	a, b := strings.Index(r.line, " "), strings.LastIndex(r.line, " ")
	if a < 0 || a == b {
		return r.line, "", ""
	}
	return r.line[:a], r.line[a : b+1], r.line[b+1:]
}

func post(r *request) {
	if i := strings.Index(r.line, " "); i >= 0 && strings.HasPrefix(r.line, "GET ") {
		r.line = "POST" + r.line[i:]
	}
}

const after = "GET /after HTTP/1.1\r\nHost: a\r\nConnection: close\r\n\r\n"

// What a server makes of it: for each answer what it has understood, or "refused".
func ask(port int, raw string) string {
	c, err := net.Dial("tcp", fmt.Sprintf("127.0.0.1:%d", port))
	if err != nil {
		return "no connection"
	}
	defer c.Close()
	c.SetDeadline(time.Now().Add(20 * time.Second))
	c.Write([]byte(raw + after))
	c.(*net.TCPConn).CloseWrite()
	said, err := io.ReadAll(c)
	if err != nil && len(said) == 0 {
		return "reset"
	}
	var out []string
	for len(said) > 0 {
		end := bytes.Index(said, []byte("\r\n\r\n"))
		if end < 0 {
			return strings.Join(append(out, "nonsense"), " | ")
		}
		head := string(said[:end])
		said = said[end+4:]
		status, _ := strconv.Atoi(head[9:12])
		if status == 100 {
			continue
		}
		n := 0
		for _, line := range strings.Split(head, "\r\n")[1:] {
			if strings.HasPrefix(strings.ToLower(line), "content-length: ") {
				n, _ = strconv.Atoi(line[16:])
			}
		}
		if n > len(said) || strings.HasPrefix(string(said), "HEAD") {
			n = len(said)
		}
		if status == 200 {
			out = append(out, string(said[:n]))
		} else {
			out = append(out, "refused")
			break
		}
		said = said[n:]
	}
	if len(out) == 0 {
		return "refused"
	}
	return strings.Join(out, " | ")
}

func main() {
	port, _ := strconv.Atoi(os.Args[1])
	count, _ := strconv.Atoi(os.Args[2])
	seed, _ := strconv.Atoi(os.Args[3])
	loud := len(os.Args) > 4
	l, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		panic(err)
	}
	go (&http.Server{Handler: http.HandlerFunc(show), ErrorLog: log.New(io.Discard, "", 0)}).Serve(l)
	theirs := l.Addr().(*net.TCPAddr).Port

	rnd := rand.New(rand.NewSource(int64(seed)))
	type job struct {
		names []string
		raw   string
	}
	var jobs []job
	for i := 0; i < count; i++ {
		r := &request{"GET / HTTP/1.1", "\r\n", "", []string{"Host: a\r\n"}}
		var names []string
		n := 1
		if i >= len(changes) {
			n = 1 + rnd.Intn(3)
		}
		for ; n > 0; n-- {
			c := changes[rnd.Intn(len(changes))]
			if i < len(changes) {
				c = changes[i]
			}
			c.do(r)
			names = append(names, c.name)
		}
		jobs = append(jobs, job{names, r.bytes()})
	}
	var mu sync.Mutex
	var wg sync.WaitGroup
	next, same, refused, explained, unknown := 0, 0, 0, 0, 0
	for w := 0; w < 8; w++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			for {
				mu.Lock()
				if next == len(jobs) {
					mu.Unlock()
					return
				}
				j := jobs[next]
				next++
				mu.Unlock()
				a, b := ask(port, j.raw), ask(theirs, j.raw)
				mu.Lock()
				if a == b {
					same++
					if a == "refused" {
						refused++
					}
				} else {
					why := reason(j.names, j.raw)
					if why != "" {
						explained++
					} else {
						unknown++
					}
					if why == "" || loud {
						fmt.Printf("%q\n    request %q\n    here  %s\n    Go    %s\n    %s\n", j.names, j.raw, a, b, why)
					}
				}
				mu.Unlock()
			}
		}()
	}
	wg.Wait()
	fmt.Printf("%d requests: %d alike (%d of them refused), %d otherwise with a reason, %d without\n", len(jobs), same, refused, explained, unknown)
	if unknown > 0 {
		os.Exit(1)
	}
}
