// hello.js PORT COPIES: answers "Hello, world" for as long as somebody asks.
const cluster = require('node:cluster');
const net = require('node:net');

const answer = Buffer.from('HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\nContent-Length: 13\r\n\r\nHello, world\n');
const end = Buffer.from('\r\n\r\n');
const [port, copies] = process.argv.slice(2).map(Number);

function talk(connection) {
  let have = null;
  connection.setNoDelay(true);
  connection.on('data', (got) => {
    if (have) got = Buffer.concat([have, got]);
    if (got.length >= 4 && got.subarray(got.length - 4).equals(end)) {
      connection.write(answer);
      have = null;
    } else {
      have = got;
    }
  });
  connection.on('error', () => {});
}

if (copies > 1 && cluster.isPrimary) {
  for (let i = 0; i < copies; i++) cluster.fork();
} else {
  net.createServer(talk).listen({ port, host: '127.0.0.1', backlog: 4096 });
}
