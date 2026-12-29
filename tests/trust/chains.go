// Thousands of chains of certificates, right ones and wrong ones, with the verdict of Go (crypto/x509).
//
//     go run tests/trust/chains.go COUNT SEED > chains.txt
//     go run tests/trust/chains.go COUNT SEED client > chains.txt     as those of clients, no HOST
//
// A line is NUMBER|HOST|WHAT IS SPECIAL|AUTHORITIES|CERTIFICATES SENT|VERDICT OF GO, the certificates in
// base64 with commas between. The moment is 1800000000, 15 January 2027. See README.md.

package main

import (
	"bufio"
	"crypto"
	"crypto/ecdsa"
	"crypto/ed25519"
	"crypto/elliptic"
	"crypto/rand"
	"crypto/rsa"
	"crypto/x509"
	"crypto/x509/pkix"
	"encoding/base64"
	"fmt"
	"math/big"
	mr "math/rand"
	"net"
	"os"
	"strconv"
	"strings"
	"time"
)

type K struct {
	s    crypto.Signer
	kind string
}

var keys []K
var now = time.Unix(1800000000, 0)
var r *mr.Rand
var feats []string

func f(s string)             { feats = append(feats, s) }
func one(n int) bool         { return r.Intn(n) == 0 }
func pick(a []string) string { return a[r.Intn(len(a))] }
func key() K                 { return keys[r.Intn(len(keys))] }

var serial int64 = 1000

type C struct {
	t   *x509.Certificate
	k   K
	der []byte
}

func issue(t *x509.Certificate, k K, by *C) *C {
	serial++
	t.SerialNumber = big.NewInt(serial)
	c := &C{t: t, k: k}
	parent, pk := t, k
	if by != nil {
		parent, pk = by.t, by.k
	}
	der, err := x509.CreateCertificate(rand.Reader, t, parent, k.s.Public(), pk.s)
	if err != nil {
		panic(err)
	}
	c.der = der
	p, err := x509.ParseCertificate(der)
	if err == nil {
		p.PublicKeyAlgorithm = 0
	}
	return c
}

func dates(t *x509.Certificate, what string, n int) {
	t.NotBefore = now.Add(-time.Hour * 24 * time.Duration(1+r.Intn(400)))
	t.NotAfter = now.Add(time.Hour * 24 * time.Duration(1+r.Intn(400)))
	if one(n) {
		if one(2) {
			f(what + "-late")
			t.NotAfter = now.Add(-time.Second * time.Duration(1+r.Intn(1000000)))
			t.NotBefore = t.NotAfter.Add(-time.Hour)
		} else {
			f(what + "-early")
			t.NotBefore = now.Add(time.Second * time.Duration(1+r.Intn(1000000)))
		}
	} else if one(20) {
		f(what + "-edge")
		if one(2) {
			t.NotAfter = now
		} else {
			t.NotBefore = now
		}
	}
}

var trees = []string{"example.org", "a.example.org", ".example.org", "org", "other.net", "test", "b.a.example.org"}
var nets = []string{"10.0.0.0/8", "10.1.0.0/16", "192.168.0.0/16", "2001:db8::/32", "0.0.0.0/0"}

func ca(name, what string, n int) *x509.Certificate {
	t := &x509.Certificate{Subject: pkix.Name{CommonName: name}, IsCA: true, BasicConstraintsValid: true, KeyUsage: x509.KeyUsageCertSign}
	dates(t, what, n)
	if one(n) {
		f(what + "-notca")
		t.IsCA = false
	} else if one(n) {
		f(what + "-nobasic")
		t.IsCA = false
		t.BasicConstraintsValid = false
	} else if one(n / 2) {
		m := r.Intn(3)
		f(fmt.Sprintf("%s-path%d", what, m))
		t.MaxPathLen = m
		t.MaxPathLenZero = m == 0
	}
	if one(n) {
		f(what + "-nousage")
		t.KeyUsage = 0
	} else if one(n) {
		f(what + "-nosign")
		t.KeyUsage = x509.KeyUsageDigitalSignature
	}
	if one(n) {
		switch r.Intn(4) {
		case 0:
			f(what + "-ekuserver")
			t.ExtKeyUsage = []x509.ExtKeyUsage{x509.ExtKeyUsageServerAuth}
		case 1:
			f(what + "-ekuclient")
			t.ExtKeyUsage = []x509.ExtKeyUsage{x509.ExtKeyUsageClientAuth}
		case 2:
			f(what + "-ekuany")
			t.ExtKeyUsage = []x509.ExtKeyUsage{x509.ExtKeyUsageAny}
		default:
			f(what + "-ekumail")
			t.ExtKeyUsage = []x509.ExtKeyUsage{x509.ExtKeyUsageEmailProtection}
		}
	}
	if one(n / 2) {
		f(what + "-limits")
		t.PermittedDNSDomainsCritical = one(2)
		if one(2) {
			t.PermittedDNSDomains = append(t.PermittedDNSDomains, pick(trees))
		}
		if one(2) {
			t.PermittedDNSDomains = append(t.PermittedDNSDomains, pick(trees))
		}
		if one(2) {
			t.ExcludedDNSDomains = append(t.ExcludedDNSDomains, pick(trees))
		}
		if one(3) {
			_, x, _ := net.ParseCIDR(pick(nets))
			t.PermittedIPRanges = append(t.PermittedIPRanges, x)
		}
		if one(3) {
			_, x, _ := net.ParseCIDR(pick(nets))
			t.ExcludedIPRanges = append(t.ExcludedIPRanges, x)
		}
	}
	if one(3 * n) {
		f(what + "-oddcritical")
		t.ExtraExtensions = append(t.ExtraExtensions, pkix.Extension{Id: []int{1, 2, 3, 4}, Critical: true, Value: []byte{5, 0}})
	}
	return t
}

var hosts = []string{"example.org", "a.example.org", "www.example.org", "b.a.example.org", "x.other.net", "other.net", "10.1.2.3", "192.168.1.1", "2001:db8::1", "device.test", "WWW.example.org", "a.example.org."}
var sans = []string{"example.org", "a.example.org", "www.example.org", "*.example.org", "*.a.example.org", "b.a.example.org", "x.other.net", "*.other.net", "*.net", "*.org", "device.test", "w*.example.org", "*", "EXAMPLE.org", "example.org."}

func leaf(n int) (*x509.Certificate, string) {
	t := &x509.Certificate{Subject: pkix.Name{CommonName: "leaf"}, KeyUsage: x509.KeyUsageDigitalSignature, BasicConstraintsValid: one(2)}
	dates(t, "leaf", n)
	host := pick(hosts)
	if one(5) {
		f("leaf-anyname")
		for i := 0; i <= r.Intn(3); i++ {
			t.DNSNames = append(t.DNSNames, pick(sans))
		}
		if one(3) {
			t.IPAddresses = append(t.IPAddresses, net.ParseIP("10.1.2.3"))
		}
	} else if ip := net.ParseIP(host); ip != nil {
		if v := ip.To4(); v != nil {
			ip = v
		}
		t.IPAddresses = append(t.IPAddresses, ip)
	} else {
		t.DNSNames = append(t.DNSNames, strings.TrimSuffix(strings.ToLower(host), "."))
	}
	if one(3 * n) {
		f("leaf-cnonly")
		t.DNSNames, t.IPAddresses = nil, nil
		t.Subject.CommonName = host
	}
	switch r.Intn(n) {
	case 0:
		f("leaf-ekuclient")
		t.ExtKeyUsage = []x509.ExtKeyUsage{x509.ExtKeyUsageClientAuth}
	case 1:
		f("leaf-ekuany")
		t.ExtKeyUsage = []x509.ExtKeyUsage{x509.ExtKeyUsageAny}
	case 2, 3, 4, 5, 6, 7:
		t.ExtKeyUsage = []x509.ExtKeyUsage{x509.ExtKeyUsageServerAuth}
	}
	if one(n) {
		f("leaf-usageagree")
		t.KeyUsage = x509.KeyUsageKeyAgreement
	} else if one(n) {
		t.KeyUsage = 0
	}
	if one(3 * n) {
		f("leaf-oddcritical")
		t.ExtraExtensions = append(t.ExtraExtensions, pkix.Extension{Id: []int{1, 2, 3, 4}, Critical: true, Value: []byte{5, 0}})
	}
	return t, host
}

func main() {
	count, _ := strconv.Atoi(os.Args[1])
	seed, _ := strconv.Atoi(os.Args[2])
	r = mr.New(mr.NewSource(int64(seed)))
	for i := 0; i < 8; i++ {
		k, _ := ecdsa.GenerateKey(elliptic.P256(), rand.Reader)
		keys = append(keys, K{k, "p256"})
	}
	for i := 0; i < 3; i++ {
		k, _ := ecdsa.GenerateKey(elliptic.P384(), rand.Reader)
		keys = append(keys, K{k, "p384"})
	}
	k5, _ := ecdsa.GenerateKey(elliptic.P521(), rand.Reader)
	keys = append(keys, K{k5, "p521"})
	for i := 0; i < 4; i++ {
		k, _ := rsa.GenerateKey(rand.Reader, 2048)
		keys = append(keys, K{k, "rsa"})
	}
	_, ed, _ := ed25519.GenerateKey(rand.Reader)
	keys = append(keys, K{ed, "ed25519"})
	w := bufio.NewWriterSize(os.Stdout, 1<<20)
	defer w.Flush()
	b64 := base64.StdEncoding.EncodeToString
	for id := 0; id < count; id++ {
		feats = nil
		n := 16 + r.Intn(60)
		root := issue(ca("root", "root", n), key(), nil)
		roots := []*C{root}
		sent := []*C{}
		by := root
		depth := r.Intn(4)
		for i := 0; i < depth; i++ {
			c := issue(ca(fmt.Sprintf("mid%d", i), fmt.Sprintf("mid%d", i), n), key(), by)
			sent = append([]*C{c}, sent...)
			by = c
		}
		lt, host := leaf(n)
		own := issue(lt, key(), by)
		if one(12) {
			f("other-root")
			r2 := issue(ca("root", "x", 1000), key(), nil)
			roots = []*C{r2}
		}
		if one(12) && depth > 0 {
			// the same issuer once more, vouched for by another authority, or by an unknown one
			f("cross")
			r2 := issue(ca("root2", "x", 1000), key(), nil)
			m := *sent[len(sent)-1].t
			m.ExtraExtensions = nil
			c := issue(&m, sent[len(sent)-1].k, r2)
			if one(2) {
				roots = append(roots, r2)
			}
			if one(3) {
				roots = []*C{r2}
			}
			if one(2) {
				sent = append(sent, c)
			} else {
				sent = append([]*C{c}, sent...)
			}
		}
		if one(14) && depth > 0 {
			f("missing")
			i := r.Intn(len(sent))
			sent = append(append([]*C{}, sent[:i]...), sent[i+1:]...)
		}
		if one(14) && len(sent) > 0 {
			// another issuer of that name with another key
			f("namesake")
			m := *sent[r.Intn(len(sent))].t
			c := issue(&m, key(), root)
			if one(2) {
				sent = append(sent, c)
			} else {
				sent = append([]*C{c}, sent...)
			}
		}
		if one(14) && len(sent) > 0 {
			f("loop")
			// the first issuer signed by the last one
			m := *sent[len(sent)-1].t
			c := issue(&m, sent[len(sent)-1].k, sent[0])
			sent = append(sent, c)
		}
		if one(10) {
			f("order")
			r.Shuffle(len(sent), func(i, j int) { sent[i], sent[j] = sent[j], sent[i] })
		}
		if one(10) {
			f("withroot")
			sent = append(sent, root)
		}
		if one(16) {
			f("extra")
			sent = append(sent, issue(ca("stranger", "x", 1000), key(), nil))
		}
		if one(16) && len(sent) > 0 {
			f("twice")
			sent = append(sent, sent[r.Intn(len(sent))])
		}
		if one(20) {
			f("list-own")
			roots = append(roots, own)
		}
		if one(20) && depth > 0 {
			f("list-mid")
			roots = []*C{by}
		}
		ders := [][]byte{own.der}
		for _, c := range sent {
			ders = append(ders, c.der)
		}
		if one(16) {
			i := r.Intn(len(ders))
			f(fmt.Sprintf("damaged%d", i))
			d := append([]byte{}, ders[i]...)
			d[len(d)-1-r.Intn(20)] ^= 1 << r.Intn(8)
			ders[i] = d
		}
		pool, inter := x509.NewCertPool(), x509.NewCertPool()
		rs := []string{}
		bad := ""
		for _, c := range roots {
			p, err := x509.ParseCertificate(c.der)
			if err != nil {
				bad = err.Error()
			} else {
				pool.AddCert(p)
			}
			rs = append(rs, b64(c.der))
		}
		ss := []string{}
		var lp *x509.Certificate
		for i, d := range ders {
			p, err := x509.ParseCertificate(d)
			if err != nil {
				if i == 0 {
					bad = err.Error()
				}
			} else if i == 0 {
				lp = p
			} else {
				inter.AddCert(p)
			}
			ss = append(ss, b64(d))
		}
		verdict := "good"
		options := x509.VerifyOptions{DNSName: host, Roots: pool, Intermediates: inter, CurrentTime: now}
		if len(os.Args) > 3 {
			host, options.DNSName, options.KeyUsages = "", "", []x509.ExtKeyUsage{x509.ExtKeyUsageClientAuth}
		}
		if lp == nil {
			verdict = "unreadable: " + bad
		} else if _, err := lp.Verify(options); err != nil {
			verdict = strings.ReplaceAll(strings.ReplaceAll(err.Error(), "\n", " "), "|", "/")
		}
		fmt.Fprintf(w, "%d|%s|%s|%s|%s|%s\n", id, host, strings.Join(feats, ","), strings.Join(rs, ","), strings.Join(ss, ","), verdict)
	}
}
