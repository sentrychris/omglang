// Forms with files in them, made at random and damaged, and what Go's mime/multipart reads from
// them. forms SEED COUNT CASES WANT writes one case a line, the content type and the
// body in hex, and one answer a line. forms.omg compares std/http with them.
package main

import (
	"bufio"
	"bytes"
	"encoding/hex"
	"fmt"
	"io"
	"math/rand"
	"mime"
	"mime/multipart"
	"os"
	"strconv"
	"strings"
	"unicode/utf8"
)

var r *rand.Rand

func pick(xs ...string) string { return xs[r.Intn(len(xs))] }

func name() string {
	return pick("a", "b", "note", "a b", "é", "x[]", "", "%22", "a%0D%0Ab", "a;b", "a=b", "日本", "a\\\"b", "c:\\d")
}
func content(edge string) string {
	switch r.Intn(9) {
	case 0:
		return ""
	case 1:
		return "\r\n"
	case 2:
		return "\r\n--" + edge[:r.Intn(len(edge))]
	case 3:
		return "--" + edge + "--"
	case 4:
		return "\r\n\r\n--" + edge[:len(edge)-1] + "\r"
	case 5:
		b := make([]byte, r.Intn(300))
		r.Read(b)
		return string(b)
	case 6:
		return "é日\r\n\r"
	case 7:
		return strings.Repeat("\r\n-", r.Intn(50))
	}
	return "hello"
}

func one() (string, []byte) {
	edge := pick("x", "----WebKitFormBoundary7MA4YWxkTrZu0gW", "a'b()+_,-./:=?", strings.Repeat("e", 70), "--", "0")
	kind := "multipart/form-data; boundary="
	if strings.ContainsAny(edge, "()/:=?,") || r.Intn(3) == 0 {
		kind += "\"" + edge + "\""
	} else {
		kind += edge
	}
	kind += pick("", "", "; charset=utf-8")
	var b bytes.Buffer
	b.WriteString(pick("", "", "", "\r\n", "before\r\n"))
	for i := r.Intn(5); i >= 0; i-- {
		b.WriteString("--" + edge + pick("", "", "", "", " ", "\t ") + "\r\n")
		b.WriteString(pick("Content-Disposition", "content-disposition", "CONTENT-DISPOSITION") + ":" + pick(" ", "", "  ") + "form-data; name=\"" + name() + "\"")
		if r.Intn(2) == 0 {
			b.WriteString("; filename=\"" + pick(name(), "a.txt", "../../etc/passwd", "C:\\dir\\f.txt", "..", "/") + "\"")
			if r.Intn(2) == 0 {
				b.WriteString("\r\nContent-Type: " + pick("text/plain", "image/png", "text/plain; charset=utf-8"))
			}
		}
		b.WriteString(pick("", "", "\r\nX-Other: 1") + "\r\n\r\n")
		b.WriteString(content(edge))
		b.WriteString("\r\n")
	}
	b.WriteString("--" + edge + "--" + pick("\r\n", "", "\r\nafter"))
	out := b.Bytes()
	for r.Intn(2) == 0 && len(out) > 0 {
		at := r.Intn(len(out))
		switch r.Intn(5) {
		case 0:
			out[at] = "\r\n-:;\"= \x00\xff%\\a"[r.Intn(13)]
		case 1:
			out = append(out[:at], out[at+1:]...)
		case 2:
			out = out[:at]
		case 3:
			to := at + r.Intn(len(out)-at)
			out = append(append(append([]byte{}, out[:to]...), out[at:to]...), out[to:]...)
		case 4:
			out = append(append(append([]byte{}, out[:at]...), "\r\n--"+edge...), out[at:]...)
		}
	}
	return kind, out
}

// What is no UTF-8 is taken as Latin-1.
func letters(s string) string {
	if !utf8.ValidString(s) {
		all := []rune{}
		for _, b := range []byte(s) {
			all = append(all, rune(b))
		}
		s = string(all)
	}
	return s
}

// The three characters that browsers spell, and a name without its folders.
func meant(s string) string {
	return strings.NewReplacer("%22", "\"", "%0D", "\r", "%0A", "\n").Replace(letters(s))
}
func last(s string) string {
	s = meant(s)
	s = s[strings.LastIndexAny(s, "/\\")+1:]
	if s == "." || s == ".." {
		return ""
	}
	return s
}

func read(kind string, body []byte) string {
	_, params, err := mime.ParseMediaType(kind)
	if err != nil {
		return "no " + err.Error()
	}
	mr := multipart.NewReader(bytes.NewReader(body), params["boundary"])
	said, files := "yes", ""
	for {
		p, err := mr.NextRawPart()
		if err == io.EOF {
			return said + files
		}
		if err != nil {
			return "no " + strings.ReplaceAll(err.Error(), "\n", " ")
		}
		data, err := io.ReadAll(p)
		if err != nil {
			return "no " + err.Error()
		}
		d, about, err := mime.ParseMediaType(p.Header.Get("Content-Disposition"))
		if err != nil || d != "form-data" {
			return "no disposition"
		}
		if _, has := about["name"]; !has {
			return "no name"
		}
		if _, has := about["filename"]; has {
			if about["filename"] == "" && len(data) == 0 {
				continue
			}
			kind := p.Header.Get("Content-Type")
			if kind == "" {
				kind = "application/octet-stream"
			}
			files += fmt.Sprintf(" file:%x:%x:%x:%x", meant(about["name"]), last(about["filename"]), letters(kind), data)
		} else {
			if !utf8.Valid(data) {
				return "no utf-8"
			}
			said += fmt.Sprintf(" text:%x:%x", meant(about["name"]), data)
		}
	}
}

func main() {
	seed, _ := strconv.Atoi(os.Args[1])
	count, _ := strconv.Atoi(os.Args[2])
	r = rand.New(rand.NewSource(int64(seed)))
	cf, _ := os.Create(os.Args[3])
	wf, _ := os.Create(os.Args[4])
	c, w := bufio.NewWriter(cf), bufio.NewWriter(wf)
	for i := 0; i < count; i++ {
		kind, body := one()
		fmt.Fprintf(c, "%s %s\n", hex.EncodeToString([]byte(kind)), hex.EncodeToString(body))
		fmt.Fprintln(w, read(kind, body))
	}
	c.Flush()
	w.Flush()
}
