// A server for tests/fetch.sh, on Node's own HTTP. tests/fetch/server.go is the same on Go's.
const http = require("http"), zlib = require("zlib");
let connections = 0;
const lines = [];
for (let i = 0; i < 100000; i++) lines.push(i + " " + i * i + "\n");
const long = Buffer.from(lines.join(""));
const packed = {gzip: zlib.gzipSync(long), deflate: zlib.deflateSync(long), bare: zlib.deflateRawSync(long),
    zstd: zlib.zstdCompressSync ? zlib.zstdCompressSync(long) : null,
    several: Buffer.concat([zlib.gzipSync(long.subarray(0, 700000)), zlib.gzipSync(long.subarray(700000))])};

const server = http.createServer((req, res) => {
    const [path] = req.url.split("?");
    const parts = [];
    req.on("data", b => parts.push(b));
    req.on("end", () => {
        const body = Buffer.concat(parts);
        if (path === "/hello") { res.setHeader("Content-Type", "text/plain"); return res.end("hello"); }
        if (path === "/connections") return res.end(String(connections));
        if (path === "/long") { res.setHeader("Content-Length", long.length); return res.end(long); }
        if (path === "/chunked") {
            // In pieces of many sizes.
            for (let at = 0, n = 1; at < long.length; at += n, n = n * 3 % 40009 + 1) res.write(long.subarray(at, at + n));
            return res.end();
        }
        if (path.startsWith("/packed/")) {
            const how = path.slice(8), b = packed[how];
            if (!b) { res.statusCode = 501; return res.end(); }
            res.setHeader("Content-Encoding", how === "bare" ? "deflate" : how === "several" ? "gzip" : how);
            // zstd in chunks, the others with their length.
            if (how === "zstd") { res.write(b.subarray(0, 1000)); return res.end(b.subarray(1000)); }
            res.setHeader("Content-Length", b.length);
            return res.end(b);
        }
        if (path === "/echo") {
            const h = req.headers;
            res.setHeader("Content-Type", "application/json");
            return res.end(JSON.stringify({method: req.method, address: req.url, type: h["content-type"] || "", size: h["content-length"] || "", coded: h["transfer-encoding"] || "",
                auth: h.authorization || "", cookie: h.cookie || "", mine: h["x-mine"] || "", body: body.length, sum: body.reduce((a, b) => (a * 31 + b) % 1000003, 7)}));
        }
        if (path.startsWith("/status/")) {
            res.statusCode = Number(path.slice(8));
            return res.end(res.statusCode === 204 || res.statusCode === 304 ? undefined : "so be it");
        }
        if (path.startsWith("/to/")) {
            res.statusCode = Number(path.slice(4));
            res.setHeader("Location", "../echo?led=here");
            return res.end("over there");
        }
        if (path === "/hints") { res.writeEarlyHints({link: "</a.css>; rel=preload"}); return res.end("with hints"); }
        if (path === "/trailers") { res.setHeader("Trailer", "X-Sum"); res.write("with "); res.addTrailers({"X-Sum": "1"}); return res.end("trailers"); }
        if (path === "/close") { res.setHeader("Connection", "close"); return res.end("bye"); }
        if (path === "/set") { res.setHeader("Set-Cookie", ["a=1; Path=/", "b=2; Path=/echo; HttpOnly", "c=3; Path=/other"]); return res.end("set"); }
        res.statusCode = 404;
        res.end("nothing here");
    });
});
server.on("connection", () => { connections++; });
server.listen(Number(process.argv[2]), "127.0.0.1", () => console.log("ready"));
