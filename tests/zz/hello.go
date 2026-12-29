// hello.go PORT COPIES: answers "Hello, world" for as long as somebody asks.
package main

import (
	"bytes"
	"net"
	"os"
)

var answer = []byte("HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\nContent-Length: 13\r\n\r\nHello, world\n")
var end = []byte("\r\n\r\n")

func talk(connection net.Conn) {
	defer connection.Close()
	have := make([]byte, 4096)
	n := 0
	for {
		got, err := connection.Read(have[n:])
		if err != nil {
			return
		}
		n += got
		if bytes.HasSuffix(have[:n], end) {
			connection.Write(answer)
			n = 0
		}
	}
}

// Go uses all processors that it may, by itself.
func main() {
	listener, err := net.Listen("tcp", "127.0.0.1:"+os.Args[1])
	if err != nil {
		panic(err)
	}
	for {
		connection, err := listener.Accept()
		if err != nil {
			panic(err)
		}
		go talk(connection)
	}
}
