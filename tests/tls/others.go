// What Go's crypto/tls says to a server on std/tls, and what its server says to a client on it.
//
//	others mlkem                     does it know X25519MLKEM768?
//	others client PKI PORT           all versions and groups, with and without a certificate
//	others again PKI PORT            three times, with tickets
//	others server PKI PORT KEY GROUP VERSION [visitor]
package main

import (
	"crypto/tls"
	"crypto/x509"
	"fmt"
	"io"
	"net"
	"os"
	"strings"
)

func must(err error) {
	if err != nil {
		fmt.Println(err)
		os.Exit(1)
	}
}

func pool() *x509.CertPool {
	b, err := os.ReadFile(os.Args[2] + "/ca.pem")
	must(err)
	p := x509.NewCertPool()
	p.AppendCertsFromPEM(b)
	return p
}

func pair(name string) tls.Certificate {
	c, err := tls.LoadX509KeyPair(os.Args[2]+"/"+name+".pem", os.Args[2]+"/"+name+".key")
	must(err)
	return c
}

var groups = map[string]tls.CurveID{"x25519": tls.X25519, "p256": tls.CurveP256, "p384": tls.CurveP384, "p521": tls.CurveP521, "mlkem": tls.CurveID(4588)}

// X25519MLKEM768 is in Go from 1.24 on.
func knowsMlkem() bool { return !strings.HasPrefix(tls.CurveID(4588).String(), "CurveID(") }

func client() {
	big := make([]byte, 300000)
	for i := range big {
		big[i] = byte(i * 7)
	}
	for _, version := range []uint16{tls.VersionTLS13, tls.VersionTLS12} {
		for _, group := range []string{"mlkem", "x25519", "p256", "p384", "p521"} {
			for _, with := range []bool{false, true} {
				if group == "mlkem" && (version == tls.VersionTLS12 || !knowsMlkem()) {
					continue
				}
				c := &tls.Config{ServerName: "site.test", RootCAs: pool(), MinVersion: version, MaxVersion: version, NextProtos: []string{"http/1.1"}}
				c.CurvePreferences = []tls.CurveID{groups[group]}
				if version == tls.VersionTLS12 {
					// a certificate on P-256 needs that curve as well
					c.CurvePreferences = append(c.CurvePreferences, tls.CurveP256)
				}
				if with {
					c.Certificates = []tls.Certificate{pair("visitor")}
				}
				how := fmt.Sprint(tls.VersionName(version), " ", group, " ", with, ": ")
				k, err := tls.Dial("tcp", "127.0.0.1:"+os.Args[3], c)
				if err != nil {
					fmt.Println(how + err.Error())
					continue
				}
				go func() { k.Write(big); k.CloseWrite() }()
				all, err := io.ReadAll(k)
				if err != nil {
					fmt.Println(how + err.Error())
				} else {
					fmt.Println(how+k.ConnectionState().NegotiatedProtocol, string(all) == string(big))
				}
				k.Close()
			}
		}
	}
}

// The same server a few times, with the tickets that it gives.
func again() {
	c := &tls.Config{ServerName: "site.test", RootCAs: pool(), ClientSessionCache: tls.NewLRUClientSessionCache(4)}
	for i := 0; i < 3; i++ {
		k, err := tls.Dial("tcp", "127.0.0.1:"+os.Args[3], c)
		must(err)
		fmt.Fprintf(k, "hallo")
		k.CloseWrite()
		b, err := io.ReadAll(k)
		fmt.Println(string(b), err, k.ConnectionState().DidResume)
		k.Close()
	}
}

func server() {
	c := &tls.Config{Certificates: []tls.Certificate{pair(os.Args[4])}, NextProtos: []string{"h2"}, ClientCAs: pool()}
	c.CurvePreferences = []tls.CurveID{groups[os.Args[5]]}
	if os.Args[6] == "1.2" {
		c.MaxVersion = tls.VersionTLS12
	}
	if len(os.Args) > 7 {
		c.ClientAuth = tls.RequireAndVerifyClientCert
	}
	l, err := net.Listen("tcp", "127.0.0.1:"+os.Args[3])
	must(err)
	fmt.Println("ready")
	for {
		k, err := l.Accept()
		must(err)
		t := tls.Server(k, c)
		must(t.Handshake())
		s := t.ConnectionState()
		fmt.Println(tls.VersionName(s.Version), s.ServerName, len(s.PeerCertificates), s.DidResume)
		io.Copy(t, t)
		t.Close()
	}
}

func main() {
	if os.Args[1] == "mlkem" {
		fmt.Println(knowsMlkem())
	} else if os.Args[1] == "client" {
		client()
	} else if os.Args[1] == "again" {
		again()
	} else {
		server()
	}
}
