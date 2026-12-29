// Compares std/deflate, std/zlib, std/gzip and std/zstd with node's zlib module, both ways:
//
//     node compare.js PROGRAM FOLDER COUNT
//
// PROGRAM is pack.omg, built; its first lines say how it is asked. Prints a line that begins with "fine",
// or the first job that went wrong. Zstandard is compared where node has it (22.15 and later).
'use strict'
const zlib = require('zlib'), fs = require('fs'), path = require('path'), { execFileSync } = require('child_process')
const [program, folder, count] = [process.argv[2], process.argv[3], Number(process.argv[4])]
const text = fs.readFileSync(path.join(__dirname, '../../src/compiler.omg'))
const ways = [
    [(b, o) => zlib.deflateRawSync(b, o), b => zlib.inflateRawSync(b)],
    [(b, o) => zlib.deflateSync(b, o), b => zlib.inflateSync(b)],
    [(b, o) => zlib.gzipSync(b, o), b => zlib.gunzipSync(b)]
]
if (zlib.zstdCompressSync) {
    ways.push([(b, o) => zlib.zstdCompressSync(b, { params: { [zlib.constants.ZSTD_c_compressionLevel]: 1 + below(12), [zlib.constants.ZSTD_c_checksumFlag]: below(2) } }), b => zlib.zstdDecompressSync(b)])
}

let state = 1
function below(n) {
    state = Math.imul(state, 1103515245) + 12345 & 0x7fffffff
    return (state >>> 8) % n
}

function madeUp(n) {
    const kind = below(4)
    if (kind < 2) { const at = below(text.length); return Buffer.from(text.subarray(at, at + n)) }
    const few = kind === 2 ? 256 : 1 + below(5)
    return Buffer.from(Array.from({ length: n }, () => below(few)))
}

const jobs = [], checks = []
function job(what, module, level, data, check) {
    const head = Buffer.alloc(15)
    head.writeUInt8(what, 0)
    head.writeUInt8(module, 1)
    head.writeUInt8(level, 2)
    head.writeUInt32LE(0xffffffff, 3)
    head.writeUInt32LE(below(1 << 20), 7)
    head.writeUInt32LE(data.length, 11)
    jobs.push(head, data)
    checks.push(check)
}
for (let i = 0; i < count; i++) {
    const module = i % ways.length, [pack, unpack] = ways[module]
    const data = madeUp(below([300, 5000, 100000][below(3)]))
    // pack() and a Packer here, node unpacks
    for (const what of [0, 2]) job(what, module, 1 + below(9), data, b => unpack(b).equals(data))
    // node packs, unpack() and an Unpacker here
    const other = pack(data, { level: below(10), memLevel: 1 + below(9), windowBits: 9 + below(7), strategy: below(5) })
    for (const what of [1, 3]) job(what, module, 0, other, b => b.equals(data))
}
fs.writeFileSync(path.join(folder, 'jobs'), Buffer.concat(jobs))
execFileSync(program, [path.join(folder, 'jobs'), path.join(folder, 'answers')])
const said = fs.readFileSync(path.join(folder, 'answers'))
let at = 0
checks.forEach((check, i) => {
    const n = said.readUInt32LE(at + 1), out = said.subarray(at + 5, at + 5 + n)
    let right = said[at] === 1
    try { right = right && check(out) } catch (e) { right = e.message }
    if (right !== true) {
        console.log(`WRONG: job ${i}: ${right}, ${out.subarray(0, 80)}`)
        process.exit(1)
    }
    at += 9 + n + 4 * said.readUInt32LE(at + 5 + n)
})
console.log(`fine: node ${process.version}, ${ways.length === 4 ? 'with' : 'without'} Zstandard: ${checks.length} jobs`)
