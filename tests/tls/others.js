// Node as a client of a server on std/tls ("web"): others.js PKI PORT
const tls = require("tls"), fs = require("fs")
async function ask(version) {
    await new Promise(done => {
        const s = tls.connect({port: +process.argv[3], host: "127.0.0.1", servername: "site.test", ca: fs.readFileSync(process.argv[2] + "/ca.pem"),
            minVersion: version, maxVersion: version, ALPNProtocols: ["http/1.1"]}, () => s.write("GET / HTTP/1.1\r\n\r\n"))
        let all = ""
        s.on("data", b => { all += b })
        s.on("end", () => { console.log(s.getProtocol(), s.alpnProtocol, s.authorized, all.split("visitor none").length - 1); done() })
        s.on("error", e => { console.log(version, e.message); done() })
    })
}
ask("TLSv1.3").then(() => ask("TLSv1.2"))
