// omg_rt.js  →  inlined at the top of every .js emitted by
//               src/backends/native-js.omg (`omg --emit-js`).
//
// Runtime for OMG programs compiled to JavaScript. Mirrors
// src/runtime/omg_rt.h: provides the value coercion, the
// arithmetic/string ops, and the builtins that AOT-emitted JS calls
// into. Every transpiled program has this file pasted in, so the
// result is a single self-contained JS file you can hand to `node`
// or run in a browser.
//
// Value representation:
//   ints    → JS Number, as long as they are from -(2^53 - 1) to
//             2^53 - 1, where every whole number is exact, and JS BigInt
//             beyond that. An Int is never in the other form, and never
//             the Number -0.
//   floats  → OmgFloat   (OMG floats are IEEE-754 f64; `v` is the Number)
//   strings → JS string
//   bools   → JS boolean
//   lists   → JS Array
//   dicts   → JS Map     (preserves insertion order, string keys)
//   none    → null
//   procs   → OmgProc
//
// Ints are what programs work with most, so they are the ones without an
// object around them: an engine keeps such a Number in a register, and
// needs memory for every BigInt.

'use strict';

// === Type discrimination ===================================================

class OmgFloat {
    constructor(v) { this.v = v; }
}

function omg_is_int(v)    { return typeof v === 'number' || typeof v === 'bigint'; }
function omg_is_float(v)  { return v instanceof OmgFloat; }
function omg_is_str(v)    { return typeof v === 'string'; }
function omg_is_bool(v)   { return typeof v === 'boolean'; }
function omg_is_list(v)   { return Array.isArray(v); }
function omg_is_dict(v)   { return v instanceof Map; }
function omg_is_none(v)   { return v === null; }
function omg_is_closure(v){ return v instanceof OmgProc; }

const _OMG_SAFE = 9007199254740991;

// A BigInt as an Int.
function omg_int_of(b) {
    const n = Number(b);
    return n <= _OMG_SAFE && n >= -_OMG_SAFE ? n : b;
}

// === Byte lists ============================================================
//
// A list that can hold nothing but whole numbers from 0 to 255, one
// byte each: `a` is the storage, of which the first `n` bytes are the
// items. Whatever reads a list reads a byte list the same way; only
// storing is stricter.

class OmgBytes {
    constructor(a, n) { this.a = a; this.n = n; this.fixed = false; }
}

function omg_bytes_from(u8) { return new OmgBytes(Uint8Array.from(u8), u8.length); }

// The value as something a byte list can hold, or an error.
function omg_byte_check(v) {
    if (v >= 0 && v <= 255 && typeof v === 'number') return v;
    omg_panic(omg_is_int(v) ? 'ValueError' : 'TypeError',
        'a byte list holds whole numbers from 0 to 255, not ' + omg_to_string(v));
}

// The length of what bytes_shared() gives cannot change.
function omg_bytes_fixed(b) {
    if (b.fixed) omg_panic('ValueError', 'the length of shared bytes cannot change');
}

function omg_bytes_push(b, c) {
    omg_bytes_fixed(b);
    if (b.n === b.a.length) {
        const na = new Uint8Array(b.n < 16 ? 16 : b.n * 2);
        na.set(b.a);
        b.a = na;
    }
    b.a[b.n++] = c;
}

// A byte list's items as a plain list.
function omg_bytes_to_list(b) {
    return Array.from(b.a.subarray(0, b.n));
}

// What a program asks for at once, or an error when there is no memory for it: the
// number may have come from anywhere. The engines say so with a RangeError. `most` is
// for lists: Node ends without an error on the way to one that is too long for it.
function _omg_ask_room(what, count, most, make) {
    try {
        if (count <= most) return make(Number(count));
    } catch (e) {
        if (!(e instanceof RangeError)) throw e;
    }
    return omg_panic('SystemError.Limit', what + '(): there is no memory for ' + count + ' items');
}

function omg_bytes_repeat(item, count) {
    if (!omg_is_int(count)) omg_panic('TypeError', 'bytes_repeat() expects (int, int)');
    if (count < 0) omg_panic('ValueError', 'bytes_repeat() count must be non-negative, got ' + count);
    const c = omg_byte_check(item);
    return new OmgBytes(_omg_ask_room('bytes_repeat', count, Infinity, (n) => {
        const a = new Uint8Array(n);
        return c === 0 ? a : a.fill(c);
    }), Number(count));
}

// `count` zeros that copies of the program have together. No program can copy
// itself in JavaScript, so there is only one that sees them.
function omg_bytes_shared(count) {
    if (!omg_is_int(count)) omg_panic('TypeError', 'bytes_shared() expects an int');
    if (count < 0) omg_panic('ValueError', 'bytes_shared() count must be non-negative, got ' + count);
    const b = new OmgBytes(_omg_ask_room('bytes_shared', count, Infinity, (n) => new Uint8Array(n)), Number(count));
    b.fixed = true;
    return b;
}

function omg_bytes_copy(src, from, dst, to, count) {
    if (!(src instanceof OmgBytes) || !(dst instanceof OmgBytes) ||
        !omg_is_int(from) || !omg_is_int(to) || !omg_is_int(count)) {
        omg_panic('TypeError', 'bytes_copy() expects (byte list, int, byte list, int, int)');
    }
    if (count < 0) omg_panic('ValueError', 'bytes_copy() count must be non-negative, got ' + count);
    if (from < 0 || from > src.n || count > src.n - Number(from)) {
        omg_panic('IndexError', 'bytes_copy(): ' + count + ' bytes from index ' + from + ' do not fit in a byte list of ' + src.n);
    }
    if (to < 0 || to > dst.n || count > dst.n - Number(to)) {
        omg_panic('IndexError', 'bytes_copy(): ' + count + ' bytes to index ' + to + ' do not fit in a byte list of ' + dst.n);
    }
    const f = Number(from), t = Number(to), n = Number(count);
    if (src === dst) dst.a.copyWithin(t, f, f + n);
    else dst.a.set(src.a.subarray(f, f + n), t);
    return null;
}

// ---- Digests -----------------------------------------------------------
//
// _omg_digest(what, state, data, from, count), for std/crypto: whole blocks of `data` go
// into `state`. src/runtime/x64/ciphers.omg says what `what` is; 256 means nothing here.

// The first 64 bits behind the point of the cube roots of the first 80 primes, as an upper and a
// lower half each. SHA-256 takes the upper ones.
const _OMG_ROOTS = _omg_words32(
    '428a2f98d728ae227137449123ef65cdb5c0fbcfec4d3b2fe9b5dba58189dbbc3956c25bf348b53859f111f1b605d019923f82a4af194f9bab1c5ed5da6d8118' +
    'd807aa98a303024212835b0145706fbe243185be4ee4b28c550c7dc3d5ffb4e272be5d74f27b896f80deb1fe3b1696b19bdc06a725c71235c19bf174cf692694' +
    'e49b69c19ef14ad2efbe4786384f25e30fc19dc68b8cd5b5240ca1cc77ac9c652de92c6f592b02754a7484aa6ea6e4835cb0a9dcbd41fbd476f988da831153b5' +
    '983e5152ee66dfaba831c66d2db43210b00327c898fb213fbf597fc7beef0ee4c6e00bf33da88fc2d5a79147930aa72506ca6351e003826f142929670a0e6e70' +
    '27b70a8546d22ffc2e1b21385c26c9264d2c6dfc5ac42aed53380d139d95b3df650a73548baf63de766a0abb3c77b2a881c2c92e47edaee692722c851482353b' +
    'a2bfe8a14cf10364a81a664bbc423001c24b8b70d0f89791c76c51a30654be30d192e819d6ef5218d69906245565a910f40e35855771202a106aa07032bbd1b8' +
    '19a4c116b8d2d0c81e376c085141ab532748774cdf8eeb9934b0bcb5e19b48a8391c0cb3c5c95a634ed8aa4ae3418acb5b9cca4f7763e373682e6ff3d6b2b8a3' +
    '748f82ee5defb2fc78a5636f43172f6084c87814a1f0ab728cc702081a6439ec90befffa23631e28a4506cebde82bde9bef9a3f7b2c67915c67178f2e372532b' +
    'ca273eceea26619cd186b8c721c0c207eada7dd6cde0eb1ef57d4f7fee6ed17806f067aa72176fba0a637dc5a2c898a6113f9804bef90dae1b710b35131c471b' +
    '28db77f523047d8432caab7b40c724933c9ebe0a15c9bebc431d67c49c100d4c4cc5d4becb3e42b6597f299cfc657e2a5fcb6fab3ad6faec6c44198c4a475817');
// floor(2 ** 32 * |sin(i + 1)|)
const _OMG_SINES = _omg_words32(
    'd76aa478e8c7b756242070dbc1bdceeef57c0faf4787c62aa8304613fd469501698098d88b44f7afffff5bb1895cd7be6b901122fd987193a679438e49b40821' +
    'f61e2562c040b340265e5a51e9b6c7aad62f105d02441453d8a1e681e7d3fbc821e1cde6c33707d6f4d50d87455a14eda9e3e905fcefa3f8676f02d98d2a4c8a' +
    'fffa39428771f6816d9d6122fde5380ca4beea444bdecfa9f6bb4b60bebfbc70289b7ec6eaa127fad4ef308504881d05d9d4d039e6db99e51fa27cf8c4ac5665' +
    'f4292244432aff97ab9423a7fc93a039655b59c38f0ccc92ffeff47d85845dd16fa87e4ffe2ce6e0a30143144e0811a1f7537e82bd3af2352ad7d2bbeb86d391');

function _omg_words32(hex) {
    const out = new Int32Array(hex.length / 8);
    for (let i = 0; i < out.length; i++) out[i] = parseInt(hex.substr(8 * i, 8), 16);
    return out;
}

function _omg_md5(h, b, p, count) {
    const k = _OMG_SINES, w = new Int32Array(16);
    let [h0, h1, h2, h3] = h;
    for (; count > 0; count--, p += 64) {
        for (let i = 0, q = p; i < 16; i++, q += 4) w[i] = b[q] | b[q + 1] << 8 | b[q + 2] << 16 | b[q + 3] << 24;
        let a = h0, c = h1, d = h2, e = h3;            // a b c d of RFC 1321
        for (let i = 0; i < 64; i++) {
            let f, g, s;
            if (i < 16) { f = e ^ (c & (d ^ e)); g = i; s = 0x16110C07; }
            else if (i < 32) { f = d ^ (e & (c ^ d)); g = 5 * i + 1; s = 0x140E0905; }
            else if (i < 48) { f = c ^ d ^ e; g = 3 * i + 5; s = 0x17100B04; }
            else { f = d ^ (c | ~e); g = 7 * i; s = 0x150F0A06; }
            s = s >>> ((i & 3) << 3) & 31;
            const t = a + f + k[i] + w[g & 15] | 0;
            a = e; e = d; d = c;
            c = c + (t << s | t >>> 32 - s) | 0;
        }
        h0 = h0 + a | 0; h1 = h1 + c | 0; h2 = h2 + d | 0; h3 = h3 + e | 0;
    }
    h[0] = h0; h[1] = h1; h[2] = h2; h[3] = h3;
}

function _omg_sha1(h, b, p, count) {
    const w = new Int32Array(80);
    let [h0, h1, h2, h3, h4] = h;
    for (; count > 0; count--, p += 64) {
        for (let i = 0, q = p; i < 16; i++, q += 4) w[i] = b[q] << 24 | b[q + 1] << 16 | b[q + 2] << 8 | b[q + 3];
        for (let i = 16; i < 80; i++) {
            const t = w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16];
            w[i] = t << 1 | t >>> 31;
        }
        let a = h0, c = h1, d = h2, e = h3, f = h4;     // a b c d e of FIPS 180-4
        for (let i = 0; i < 80; i++) {
            const g = i < 20 ? (e ^ (c & (d ^ e))) + 0x5A827999 : i < 40 ? (c ^ d ^ e) + 0x6ED9EBA1 :
                i < 60 ? (c & d | e & (c | d)) - 0x70E44324 : (c ^ d ^ e) - 0x359D3E2A;
            const t = (a << 5 | a >>> 27) + g + f + w[i] | 0;
            f = e; e = d; d = c << 30 | c >>> 2; c = a; a = t;
        }
        h0 = h0 + a | 0; h1 = h1 + c | 0; h2 = h2 + d | 0; h3 = h3 + e | 0; h4 = h4 + f | 0;
    }
    h[0] = h0; h[1] = h1; h[2] = h2; h[3] = h3; h[4] = h4;
}

function _omg_sha256(h, b, p, count) {
    const k = _OMG_ROOTS, w = new Int32Array(64);
    let [h0, h1, h2, h3, h4, h5, h6, h7] = h;
    for (; count > 0; count--, p += 64) {
        for (let i = 0, q = p; i < 16; i++, q += 4) w[i] = b[q] << 24 | b[q + 1] << 16 | b[q + 2] << 8 | b[q + 3];
        for (let i = 16; i < 64; i++) {
            const x = w[i - 15], y = w[i - 2];
            w[i] = w[i - 16] + w[i - 7] + ((x >>> 7 | x << 25) ^ (x >>> 18 | x << 14) ^ x >>> 3) +
                ((y >>> 17 | y << 15) ^ (y >>> 19 | y << 13) ^ y >>> 10) | 0;
        }
        let a = h0, c = h1, d = h2, e = h3, f = h4, g = h5, m = h6, n = h7;     // a to h
        for (let i = 0; i < 64; i++) {
            const t = n + ((f >>> 6 | f << 26) ^ (f >>> 11 | f << 21) ^ (f >>> 25 | f << 7)) + (m ^ f & (g ^ m)) + k[2 * i] + w[i] | 0;
            const u = ((a >>> 2 | a << 30) ^ (a >>> 13 | a << 19) ^ (a >>> 22 | a << 10)) + (a & c | d & (a | c)) | 0;
            n = m; m = g; g = f; f = e + t | 0; e = d; d = c; c = a; a = t + u | 0;
        }
        h0 = h0 + a | 0; h1 = h1 + c | 0; h2 = h2 + d | 0; h3 = h3 + e | 0;
        h4 = h4 + f | 0; h5 = h5 + g | 0; h6 = h6 + m | 0; h7 = h7 + n | 0;
    }
    h[0] = h0; h[1] = h1; h[2] = h2; h[3] = h3; h[4] = h4; h[5] = h5; h[6] = h6; h[7] = h7;
}

// Words of 64 bits as an upper half and a lower one. The lower halves are added as numbers that
// can be larger than 32 bits, and what is over goes into the upper sum.
function _omg_sha512(h, b, p, count) {
    const k = _OMG_ROOTS, w = new Int32Array(160);
    const T = 4294967296;
    for (; count > 0; count--, p += 128) {
        for (let i = 0, q = p; i < 32; i++, q += 4) w[i] = b[q] << 24 | b[q + 1] << 16 | b[q + 2] << 8 | b[q + 3];
        for (let i = 32; i < 160; i += 2) {
            const xh = w[i - 30], xl = w[i - 29], yh = w[i - 4], yl = w[i - 3];
            const l = (w[i - 31] >>> 0) + (w[i - 13] >>> 0) +
                (((xl >>> 1 | xh << 31) ^ (xl >>> 8 | xh << 24) ^ (xl >>> 7 | xh << 25)) >>> 0) +
                (((yl >>> 19 | yh << 13) ^ (yh >>> 29 | yl << 3) ^ (yl >>> 6 | yh << 26)) >>> 0);
            w[i + 1] = l;
            w[i] = w[i - 32] + w[i - 14] + ((xh >>> 1 | xl << 31) ^ (xh >>> 8 | xl << 24) ^ xh >>> 7) +
                ((yh >>> 19 | yl << 13) ^ (yl >>> 29 | yh << 3) ^ yh >>> 6) + (l / T | 0);
        }
        let ah = h[0], al = h[1], bh = h[2], bl = h[3], ch = h[4], cl = h[5], dh = h[6], dl = h[7];
        let eh = h[8], el = h[9], fh = h[10], fl = h[11], gh = h[12], gl = h[13], hh = h[14], hl = h[15];
        for (let i = 0; i < 160; i += 2) {
            const tl = (hl >>> 0) + (((el >>> 14 | eh << 18) ^ (el >>> 18 | eh << 14) ^ (eh >>> 9 | el << 23)) >>> 0) +
                ((gl ^ el & (fl ^ gl)) >>> 0) + (k[i + 1] >>> 0) + (w[i + 1] >>> 0);
            const th = hh + ((eh >>> 14 | el << 18) ^ (eh >>> 18 | el << 14) ^ (el >>> 9 | eh << 23)) +
                (gh ^ eh & (fh ^ gh)) + k[i] + w[i] + (tl / T | 0) | 0;
            const ul = (((al >>> 28 | ah << 4) ^ (ah >>> 2 | al << 30) ^ (ah >>> 7 | al << 25)) >>> 0) +
                ((al & bl | cl & (al | bl)) >>> 0);
            const uh = ((ah >>> 28 | al << 4) ^ (al >>> 2 | ah << 30) ^ (al >>> 7 | ah << 25)) + (ah & bh | ch & (ah | bh)) + (ul / T | 0) | 0;
            hh = gh; hl = gl; gh = fh; gl = fl; fh = eh; fl = el;
            const el2 = (dl >>> 0) + ((tl | 0) >>> 0);
            el = el2 | 0; eh = dh + th + (el2 / T | 0) | 0;
            dh = ch; dl = cl; ch = bh; cl = bl; bh = ah; bl = al;
            const a = ((tl | 0) >>> 0) + ((ul | 0) >>> 0);
            al = a | 0; ah = th + uh + (a / T | 0) | 0;
        }
        const s = [ah, al, bh, bl, ch, cl, dh, dl, eh, el, fh, fl, gh, gl, hh, hl];
        for (let i = 0; i < 16; i += 2) {
            const l = (h[i + 1] >>> 0) + (s[i + 1] >>> 0);
            h[i] = h[i] + s[i] + (l / T | 0);
            h[i + 1] = l;
        }
    }
}

// The bytes of a state as words, and back. Only MD5 has the lowest byte of a word first.
function _omg_state(b, from, size, little) {
    const h = new Int32Array(size / 4);
    for (let i = 0, p = from; i < h.length; i++, p += 4) {
        h[i] = little ? b[p] | b[p + 1] << 8 | b[p + 2] << 16 | b[p + 3] << 24 : b[p] << 24 | b[p + 1] << 16 | b[p + 2] << 8 | b[p + 3];
    }
    return h;
}
function _omg_state_out(h, b, to, size, little) {
    for (let i = 0; i < size; i++) b[to + i] = h[i >> 2] >>> 8 * (little ? i & 3 : 3 - (i & 3));
}

function omg__omg_digest(what, state, data, from, count) {
    if (!omg_is_int(what) || !(state instanceof OmgBytes) || !(data instanceof OmgBytes) || !omg_is_int(from) || !omg_is_int(count)) {
        omg_panic('TypeError', '_omg_digest() expects (int, byte list, byte list, int, int)');
    }
    const kind = Number(what) & 15, turns = Number(what) & 16;
    const size = [0, 16, 20, 32, 64][kind], block = kind === 4 ? 128 : 64, n = data.n;
    if (!size || count < 0 || state.n !== (turns ? 2 * size : size) ||
        (turns ? from != 0 || n & 7 || n === 0 || n > 2 * size : from < 0 || from > n || count > Math.floor((n - Number(from)) / block))) {
        omg_panic('ValueError', '_omg_digest(): this does not fit together');
    }
    const run = [null, _omg_md5, _omg_sha1, _omg_sha256, _omg_sha512][kind], little = kind === 1;
    if (!turns) {
        const h = _omg_state(state.a, 0, size, little);
        run(h, data.a, Number(from), Number(count));
        _omg_state_out(h, state.a, 0, size, little);
        return null;
    }
    // The block for the inner digest and the one for the outer: each takes the bytes that
    // came before and has the same end every time.
    const half = n / 2, b = new Uint8Array(block), bits = 8 * (block + half);
    const inner = _omg_state(state.a, 0, size, little), outer = _omg_state(state.a, size, size, little), h = new Int32Array(size / 4);
    b.set(data.a.subarray(0, half));
    b[half] = 0x80;
    if (little) { b[block - 8] = bits; b[block - 7] = bits >> 8; } else { b[block - 1] = bits; b[block - 2] = bits >> 8; }
    const sum = data.a.subarray(half, n);
    for (let i = Number(count); i > 0; i--) {
        h.set(inner);
        run(h, b, 0, 1);
        _omg_state_out(h, b, 0, half, little);
        h.set(outer);
        run(h, b, 0, 1);
        _omg_state_out(h, b, 0, half, little);
        for (let j = 0; j < half; j++) sum[j] ^= b[j];
    }
    data.a.set(b.subarray(0, half));
    return null;
}

// ---- Ciphers -----------------------------------------------------------
//
// _omg_cipher(what, context, data, from, count), for std/crypto: `count` bytes of `data` are
// enciphered, deciphered, sealed or opened in place. src/runtime/x64/ciphers.omg says what
// `what` is and what the first 32 bytes of the context are; 256 means nothing here. What
// else belongs to a key is an object that the byte list has with it.
//
// AES is worked out with steps of logic, for two blocks at once, whose bits with the same number
// lie in one word: a table would have to be looked into at places that depend on the key. The order
// of the bits is that of BearSSL's aes_ct (Thomas Pornin), the steps for the table are those of
// Boyar and Peralta (2009). Where Node.js has AES of its own, long pieces go there.
const _OMG_AES_CTX = 1992;

// The table of AES without the xor with 0x63 at its end: that is in the keys.
function _omg_aes_table(q) {
    const x0 = q[7], x1 = q[6], x2 = q[5], x3 = q[4], x4 = q[3], x5 = q[2], x6 = q[1], x7 = q[0];
    const y14 = x3 ^ x5, y13 = x0 ^ x6, y9 = x0 ^ x3, y8 = x0 ^ x5, t0 = x1 ^ x2, y1 = t0 ^ x7, y4 = y1 ^ x3;
    const y12 = y13 ^ y14, y2 = y1 ^ x0, y5 = y1 ^ x6, y3 = y5 ^ y8, t1 = x4 ^ y12, y15 = t1 ^ x5;
    const y20 = t1 ^ x1, y6 = y15 ^ x7, y10 = y15 ^ t0, y11 = y20 ^ y9, y7 = x7 ^ y11, y17 = y10 ^ y11;
    const y19 = y10 ^ y8, y16 = t0 ^ y11, y21 = y13 ^ y16, y18 = x0 ^ y16, t2 = y12 & y15;
    const t4 = (y3 & y6) ^ t2, t6 = (y4 & x7) ^ t2, t7 = y13 & y16, t9 = (y5 & y1) ^ t7;
    const t11 = (y2 & y7) ^ t7, t12 = y9 & y11, t14 = (y14 & y17) ^ t12, t16 = (y8 & y10) ^ t12;
    const t21 = (t4 ^ t14) ^ y20, t22 = (t6 ^ t16) ^ y19, t23 = (t9 ^ t14) ^ y21, t24 = (t11 ^ t16) ^ y18;
    const t25 = t21 ^ t22, t26 = t21 & t23, t27 = t24 ^ t26, t29 = (t25 & t27) ^ t22, t30 = t23 ^ t24;
    const t31 = t22 ^ t26, t33 = (t31 & t30) ^ t24, t34 = t23 ^ t33, t35 = t27 ^ t33, t36 = t24 & t35;
    const t37 = t36 ^ t34, t38 = t27 ^ t36, t40 = t25 ^ (t29 & t38), t41 = t40 ^ t37, t42 = t29 ^ t33;
    const t43 = t29 ^ t40, t44 = t33 ^ t37, t45 = t42 ^ t41, z0 = t44 & y15, z1 = t37 & y6, z2 = t33 & x7;
    const z3 = t43 & y16, z4 = t40 & y1, z5 = t29 & y7, z6 = t42 & y11, z7 = t45 & y17, z8 = t41 & y10;
    const z9 = t44 & y12, z10 = t37 & y3, z11 = t33 & y4, z12 = t43 & y13, z13 = t40 & y5, z14 = t29 & y2;
    const z15 = t42 & y9, z16 = t45 & y14, z17 = t41 & y8, t46 = z15 ^ z16, t47 = z10 ^ z11, t48 = z5 ^ z13;
    const t49 = z9 ^ z10, t50 = z2 ^ z12, t51 = z2 ^ z5, t52 = z7 ^ z8, t53 = z0 ^ z3, t54 = z6 ^ z7;
    const t55 = z16 ^ z17, t56 = z12 ^ t48, t57 = t50 ^ t53, t58 = z4 ^ t46, t59 = z3 ^ t54, t60 = t46 ^ t57;
    const t61 = z14 ^ t57, t62 = t52 ^ t58, t63 = t49 ^ t58, t64 = z4 ^ t59, t65 = t61 ^ t62, t66 = z1 ^ t63;
    const s0 = t59 ^ t63, s6 = t56 ^ t62, s7 = t48 ^ t60, t67 = t64 ^ t65, s3 = t53 ^ t66, s4 = t51 ^ t66;
    const s5 = t47 ^ t65, s1 = t64 ^ s3, s2 = t55 ^ t67;
    q[0] = s7; q[1] = s6; q[2] = s5; q[3] = s4; q[4] = s3; q[5] = s2; q[6] = s1; q[7] = s0;
}

function _omg_aes_straight(q) {
    const [a, b, c, d, e, f, g, h] = q;
    q[0] = h ^ f ^ c; q[1] = a ^ g ^ d; q[2] = b ^ h ^ e; q[3] = c ^ a ^ f;
    q[4] = d ^ b ^ g; q[5] = e ^ c ^ h; q[6] = f ^ d ^ a; q[7] = g ^ e ^ b;
}

function _omg_aes_shift(q, back) {
    for (let i = 0; i < 8; i++) {
        const x = q[i];
        q[i] = back
            ? x & 0xFF | (x & 0x3F00) << 2 | (x & 0xC000) >>> 6 | (x & 0xF0000) << 4 | (x & 0xF00000) >>> 4 | (x & 0x3000000) << 6 | (x & 0xFC000000) >>> 2
            : x & 0xFF | (x & 0xFC00) >>> 2 | (x & 0x300) << 6 | (x & 0xF0000) << 4 | (x & 0xF00000) >>> 4 | (x & 0xC0000000) >>> 6 | (x & 0x3F000000) << 2;
    }
}

function _omg_aes_mix(q) {
    const [a, b, c, d, e, f, g, h] = q;
    const an = a >>> 8 | a << 24, bn = b >>> 8 | b << 24, cn = c >>> 8 | c << 24, dn = d >>> 8 | d << 24;
    const en = e >>> 8 | e << 24, fn = f >>> 8 | f << 24, gn = g >>> 8 | g << 24, hn = h >>> 8 | h << 24;
    const at = a ^ an, bt = b ^ bn, ct = c ^ cn, dt = d ^ dn, et = e ^ en, ft = f ^ fn, gt = g ^ gn, ht = h ^ hn;
    q[0] = ht ^ an ^ (at >>> 16 | at << 16);
    q[1] = at ^ ht ^ bn ^ (bt >>> 16 | bt << 16);
    q[2] = bt ^ cn ^ (ct >>> 16 | ct << 16);
    q[3] = ct ^ ht ^ dn ^ (dt >>> 16 | dt << 16);
    q[4] = dt ^ ht ^ en ^ (et >>> 16 | et << 16);
    q[5] = et ^ fn ^ (ft >>> 16 | ft << 16);
    q[6] = ft ^ gn ^ (gt >>> 16 | gt << 16);
    q[7] = gt ^ hn ^ (ht >>> 16 | ht << 16);
}

// The same backwards is the same forwards after this.
function _omg_aes_unmix(q) {
    const d = q.map((v) => v ^ (v >>> 16 | v << 16));
    q[0] ^= d[6]; q[1] ^= d[6] ^ d[7]; q[2] ^= d[0] ^ d[7]; q[3] ^= d[1] ^ d[6];
    q[4] ^= d[2] ^ d[6] ^ d[7]; q[5] ^= d[3] ^ d[7]; q[6] ^= d[4]; q[7] ^= d[5];
}

// Eight words of two blocks <-> eight with a bit of each of their bytes.
function _omg_aes_places(q) {
    for (let step = 1, mask = 0x55555555; step < 8; step <<= 1, mask = step === 2 ? 0x33333333 : 0x0F0F0F0F) {
        for (let i = 0; i < 8; i++) {
            if (i & step) continue;
            const t = (q[i] >>> step ^ q[i + step]) & mask;
            q[i + step] ^= t;
            q[i] ^= t << step;
        }
    }
}

// The blocks of the words w: 0 2 4 6 are the first, 1 3 5 7 the second.
function _omg_aes_two(keys, rounds, q, back) {
    let k = back ? 8 * rounds : 0;
    const way = back ? -8 : 8;
    _omg_aes_places(q);
    for (let i = 0; i < 8; i++) q[i] ^= keys[k + i];
    for (let r = 1; r <= rounds; r++) {
        k += way;
        _omg_aes_shift(q, back);
        if (back) { _omg_aes_straight(q); _omg_aes_table(q); _omg_aes_straight(q); } else _omg_aes_table(q);
        if (!back && r < rounds) _omg_aes_mix(q);
        for (let i = 0; i < 8; i++) q[i] ^= keys[k + i];
        if (back && r < rounds) { _omg_aes_unmix(q); _omg_aes_mix(q); }
    }
    _omg_aes_places(q);
}

// `w` has whole blocks as words, the lowest byte first; an odd one is done with an empty one.
function _omg_aes_words(c, w, n, back) {
    const q = c.work;
    for (let i = 0; i < n; i += 2) {
        for (let k = 0; k < 4; k++) {
            q[2 * k] = w[4 * i + k];
            q[2 * k + 1] = i + 1 < n ? w[4 * i + 4 + k] : 0;
        }
        _omg_aes_two(c.keys, c.rounds, q, back);
        for (let k = 0; k < 4; k++) {
            w[4 * i + k] = q[2 * k];
            if (i + 1 < n) w[4 * i + 4 + k] = q[2 * k + 1];
        }
    }
    q.fill(0);
}

function _omg_words_in(b, p, n) {
    const w = new Int32Array(n);
    for (let i = 0; i < n; i++, p += 4) w[i] = b[p] | b[p + 1] << 8 | b[p + 2] << 16 | b[p + 3] << 24;
    return w;
}
function _omg_words_out(w, b, p, n) {
    for (let i = 0; i < n; i++, p += 4) {
        const v = w[i];
        b[p] = v; b[p + 1] = v >> 8; b[p + 2] = v >> 16; b[p + 3] = v >> 24;
    }
}

function _omg_aes_blocks(c, b, p, n, back) {
    const w = _omg_words_in(b, p, 4 * n);
    _omg_aes_words(c, w, n, back);
    _omg_words_out(w, b, p, 4 * n);
}

function _omg_aes_word(w) {
    const q = new Int32Array(8);
    q[0] = w;
    _omg_aes_places(q);
    _omg_aes_table(q);
    _omg_aes_places(q);
    return q[0] ^ 0x63636363;
}

function _omg_aes_key(state, b, p, count) {
    const words = count / 4, rounds = words + 6, keys = new Int32Array(8 * (rounds + 1));
    const w = new Int32Array(4 * (rounds + 1));
    w.set(_omg_words_in(b, p, words));
    for (let i = words, more = 1; i < w.length; i++) {
        let v = w[i - 1];
        if (i % words === 0) {
            v = _omg_aes_word(v >>> 8 | v << 24) ^ more;
            more = more << 1 ^ (more >> 7) * 0x11B;
        } else if (words === 8 && i % words === 4) v = _omg_aes_word(v);
        w[i] = w[i - words] ^ v;
    }
    for (let r = 0; r <= rounds; r++) {
        const q = new Int32Array(8);
        for (let k = 0; k < 4; k++) q[2 * k] = q[2 * k + 1] = w[4 * r + k];
        _omg_aes_places(q);
        for (let i = 0; i < 8; i++) keys[8 * r + i] = r > 0 && 0x63 >> i & 1 ? ~q[i] : q[i];
    }
    state.a.fill(0, 0, state.n);
    const c = { rounds, keys, work: new Int32Array(8), hash: null, extra: null, key: b.slice(p, p + count) };
    // The key of GCM's hash is 16 zeros, enciphered.
    const h = new Uint8Array(16);
    _omg_aes_blocks(c, h, 0, 1, false);
    c.hash = _omg_ghash_parts(_omg_be32(h, 12), _omg_be32(h, 8), _omg_be32(h, 4), _omg_be32(h, 0), new Int32Array(18));
    state.cipher = c;
}

function _omg_be32(b, p) { return b[p] << 24 | b[p + 1] << 16 | b[p + 2] << 8 | b[p + 3]; }
function _omg_put_be32(b, p, v) { b[p] = v >> 24; b[p + 1] = v >> 16; b[p + 2] = v >> 8; b[p + 3] = v; }
function _omg_xor_bytes(to, p, from, q, n) { for (let i = 0; i < n; i++) to[p + i] ^= from[q + i]; }

// The enciphered count over the bytes. All 128 bits count.
function _omg_aes_count(c, s, b, p, count) {
    const at = [0, 4, 8, 12].map((i) => _omg_be32(s, i));
    for (; count > 0; count -= 512, p += 512) {
        const some = Math.min(count, 512), n = some + 15 >> 4, w = new Int32Array(4 * n);
        for (let i = 0; i < n; i++) {
            for (let k = 0; k < 4; k++) {
                const v = at[k];
                w[4 * i + k] = v >>> 24 | v >>> 8 & 0xFF00 | v << 8 & 0xFF0000 | v << 24;
            }
            for (let k = 3; k >= 0; k--) {
                at[k] = at[k] + 1 | 0;
                if (at[k] !== 0) break;
            }
        }
        _omg_aes_words(c, w, n, false);
        const whole = some >> 2;
        for (let i = 0, q = p; i < whole; i++, q += 4) {
            const v = w[i];
            b[q] ^= v; b[q + 1] ^= v >> 8; b[q + 2] ^= v >> 16; b[q + 3] ^= v >> 24;
        }
        for (let i = 4 * whole; i < some; i++) b[p + i] ^= w[i >> 2] >> 8 * (i & 3);
    }
    for (let k = 0; k < 4; k++) _omg_put_be32(s, 4 * k, at[k]);
}

function _omg_aes_chain(c, s, b, p, n, write) {
    for (; n > 0; n--, p += 16) {
        _omg_xor_bytes(s, 16, b, p, 16);
        _omg_aes_blocks(c, s, 16, 1, false);
        if (write) b.set(s.subarray(16, 32), p);
    }
}

function _omg_aes_unchain(c, s, b, p, n) {
    for (; n > 0; n -= 32, p += 512) {
        const some = 16 * Math.min(n, 32), kept = b.slice(p, p + some);
        _omg_aes_blocks(c, b, p, some / 16, true);
        _omg_xor_bytes(b, p, s, 16, 16);
        _omg_xor_bytes(b, p + 16, kept, 0, some - 16);
        s.set(kept.subarray(some - 16), 16);
    }
}

function _omg_aes_xts(c, s, b, p, n, back) {
    const t = _omg_words_in(s, 0, 4);
    for (; n > 0; n -= 32, p += 512) {
        const some = 4 * Math.min(n, 32), w = _omg_words_in(b, p, some), tweaks = new Int32Array(some);
        for (let i = 0; i < some; i += 4) {
            tweaks.set(t, i);
            const over = t[3] >> 31;
            t[3] = t[3] << 1 | t[2] >>> 31;
            t[2] = t[2] << 1 | t[1] >>> 31;
            t[1] = t[1] << 1 | t[0] >>> 31;
            t[0] = t[0] << 1 ^ over & 0x87;
        }
        for (let i = 0; i < some; i++) w[i] ^= tweaks[i];
        _omg_aes_words(c, w, some / 4, back);
        for (let i = 0; i < some; i++) w[i] ^= tweaks[i];
        _omg_words_out(w, b, p, some);
    }
    _omg_words_out(t, s, 0, 4);
}

// The lower half of a product without carries. In each part of the numbers only every fourth bit is
// used, so no carry gets to the next one that counts. The upper half is the lower one of both
// turned round. (As in BearSSL's ghash_ctmul32.)
function _omg_product_low(a, b) {
    const a0 = a & 0x11111111, a1 = a & 0x22222222, a2 = a & 0x44444444, a3 = a & 0x88888888;
    const b0 = b & 0x11111111, b1 = b & 0x22222222, b2 = b & 0x44444444, b3 = b & 0x88888888;
    return (Math.imul(a0, b0) ^ Math.imul(a1, b3) ^ Math.imul(a2, b2) ^ Math.imul(a3, b1)) & 0x11111111 |
        (Math.imul(a0, b1) ^ Math.imul(a1, b0) ^ Math.imul(a2, b3) ^ Math.imul(a3, b2)) & 0x22222222 |
        (Math.imul(a0, b2) ^ Math.imul(a1, b1) ^ Math.imul(a2, b0) ^ Math.imul(a3, b3)) & 0x44444444 |
        (Math.imul(a0, b3) ^ Math.imul(a1, b2) ^ Math.imul(a2, b1) ^ Math.imul(a3, b0)) & 0x88888888;
}
function _omg_bits_back(v) {
    v = (v & 0x55555555) << 1 | v >>> 1 & 0x55555555;
    v = (v & 0x33333333) << 2 | v >>> 2 & 0x33333333;
    v = (v & 0x0F0F0F0F) << 4 | v >>> 4 & 0x0F0F0F0F;
    return v >>> 24 | v >>> 8 & 0xFF00 | v << 8 & 0xFF0000 | v << 24;
}

// The nine sums of four words (the lowest first) that Karatsuba's way multiplies, and the same turned round.
function _omg_ghash_parts(a, b, c, d, out) {
    for (let i = 0; i < 18; i += 9) {
        out[i] = a; out[i + 1] = b; out[i + 2] = a ^ b;
        out[i + 3] = c; out[i + 4] = d; out[i + 5] = c ^ d;
        out[i + 6] = a ^ c; out[i + 7] = b ^ d; out[i + 8] = a ^ b ^ c ^ d;
        a = _omg_bits_back(a); b = _omg_bits_back(b); c = _omg_bits_back(c); d = _omg_bits_back(d);
    }
    return out;
}

// GCM's hash: the bytes go into the sum, with zeros behind them up to a whole block.
function _omg_ghash(c, s, b, p, count) {
    let y3 = _omg_be32(s, 16), y2 = _omg_be32(s, 20), y1 = _omg_be32(s, 24), y0 = _omg_be32(s, 28);
    const h = c.hash, y = new Int32Array(18), low = new Int32Array(9), high = new Int32Array(9), z = new Int32Array(8);
    for (; count > 0; count -= 16, p += 16) {
        if (count < 16) {
            const last = new Uint8Array(16);
            last.set(b.subarray(p, p + count));
            b = last;
            p = 0;
        }
        _omg_ghash_parts(y0 ^ _omg_be32(b, p + 12), y1 ^ _omg_be32(b, p + 8), y2 ^ _omg_be32(b, p + 4), y3 ^ _omg_be32(b, p), y);
        for (let i = 0; i < 9; i++) {
            low[i] = _omg_product_low(y[i], h[i]);
            high[i] = _omg_bits_back(_omg_product_low(y[i + 9], h[i + 9])) >>> 1;
        }
        // Four words from each three of them: those of the lower half, the upper one, and both in the middle.
        for (let i = 0; i < 9; i += 3) {
            low[i + 2] ^= low[i] ^ low[i + 1] ^ high[i];
            high[i + 2] ^= high[i] ^ high[i + 1] ^ low[i + 1];
        }
        z[0] = low[0]; z[1] = low[2]; z[2] = high[2]; z[3] = high[1];
        z[4] = low[3]; z[5] = low[5]; z[6] = high[5]; z[7] = high[4];
        const m0 = low[6] ^ z[0] ^ z[4], m1 = low[8] ^ z[1] ^ z[5], m2 = high[8] ^ z[2] ^ z[6], m3 = high[7] ^ z[3] ^ z[7];
        z[2] ^= m0; z[3] ^= m1; z[4] ^= m2; z[5] ^= m3;
        for (let i = 7; i > 0; i--) z[i] = z[i] << 1 | z[i - 1] >>> 31;
        z[0] <<= 1;
        for (let i = 0; i < 4; i++) {
            const v = z[i];
            z[i + 4] ^= v ^ v >>> 1 ^ v >>> 2 ^ v >>> 7;
            z[i + 3] ^= v << 31 ^ v << 30 ^ v << 25;
        }
        y0 = z[4]; y1 = z[5]; y2 = z[6]; y3 = z[7];
    }
    _omg_put_be32(s, 16, y3); _omg_put_be32(s, 20, y2); _omg_put_be32(s, 24, y1); _omg_put_be32(s, 28, y0);
}

function _omg_gcm_tag(c, s, count) {
    const work = new Uint8Array(16);
    _omg_put_be32(work, 0, Math.floor(c.extra / 0x20000000));
    _omg_put_be32(work, 4, c.extra << 3);
    _omg_put_be32(work, 8, Math.floor(count / 0x20000000));
    _omg_put_be32(work, 12, count << 3);
    _omg_ghash(c, s, work, 0, 16);
    _omg_put_be32(s, 12, 1);
    work.set(s.subarray(0, 16));
    _omg_aes_blocks(c, work, 0, 1, false);
    _omg_xor_bytes(s, 16, work, 0, 16);
}

function _omg_other_tag(s, b, p) {
    let differs = 0;
    for (let i = 0; i < 16; i++) differs |= b[p + i] ^ s[16 + i];
    return differs !== 0;
}

// ChaCha20 and Poly1305 (RFC 8439). The key is at 32 in the context, what belongs to the tag
// in `poly` beside it.
const _OMG_CHACHA_CTX = 128;

// The sixteen words that a block begins with.
function _omg_chacha_words(s) {
    const w = new Int32Array(16);
    w[0] = 0x61707865; w[1] = 0x3320646E; w[2] = 0x79622D32; w[3] = 0x6B206574;
    w.set(_omg_words_in(s, 32, 8), 4);
    w.set(_omg_words_in(s, 0, 4), 12);
    return w;
}

// What a block becomes. `add`: with what it began with, as always but for HChaCha20.
function _omg_chacha_block(w, out, add) {
    let a0 = w[0], a1 = w[1], a2 = w[2], a3 = w[3], b0 = w[4], b1 = w[5], b2 = w[6], b3 = w[7];
    let c0 = w[8], c1 = w[9], c2 = w[10], c3 = w[11], d0 = w[12], d1 = w[13], d2 = w[14], d3 = w[15];
    for (let i = 0; i < 10; i++) {
        a0 = a0 + b0 | 0; d0 ^= a0; d0 = d0 << 16 | d0 >>> 16; c0 = c0 + d0 | 0; b0 ^= c0; b0 = b0 << 12 | b0 >>> 20;
        a0 = a0 + b0 | 0; d0 ^= a0; d0 = d0 << 8 | d0 >>> 24; c0 = c0 + d0 | 0; b0 ^= c0; b0 = b0 << 7 | b0 >>> 25;
        a1 = a1 + b1 | 0; d1 ^= a1; d1 = d1 << 16 | d1 >>> 16; c1 = c1 + d1 | 0; b1 ^= c1; b1 = b1 << 12 | b1 >>> 20;
        a1 = a1 + b1 | 0; d1 ^= a1; d1 = d1 << 8 | d1 >>> 24; c1 = c1 + d1 | 0; b1 ^= c1; b1 = b1 << 7 | b1 >>> 25;
        a2 = a2 + b2 | 0; d2 ^= a2; d2 = d2 << 16 | d2 >>> 16; c2 = c2 + d2 | 0; b2 ^= c2; b2 = b2 << 12 | b2 >>> 20;
        a2 = a2 + b2 | 0; d2 ^= a2; d2 = d2 << 8 | d2 >>> 24; c2 = c2 + d2 | 0; b2 ^= c2; b2 = b2 << 7 | b2 >>> 25;
        a3 = a3 + b3 | 0; d3 ^= a3; d3 = d3 << 16 | d3 >>> 16; c3 = c3 + d3 | 0; b3 ^= c3; b3 = b3 << 12 | b3 >>> 20;
        a3 = a3 + b3 | 0; d3 ^= a3; d3 = d3 << 8 | d3 >>> 24; c3 = c3 + d3 | 0; b3 ^= c3; b3 = b3 << 7 | b3 >>> 25;
        a0 = a0 + b1 | 0; d3 ^= a0; d3 = d3 << 16 | d3 >>> 16; c2 = c2 + d3 | 0; b1 ^= c2; b1 = b1 << 12 | b1 >>> 20;
        a0 = a0 + b1 | 0; d3 ^= a0; d3 = d3 << 8 | d3 >>> 24; c2 = c2 + d3 | 0; b1 ^= c2; b1 = b1 << 7 | b1 >>> 25;
        a1 = a1 + b2 | 0; d0 ^= a1; d0 = d0 << 16 | d0 >>> 16; c3 = c3 + d0 | 0; b2 ^= c3; b2 = b2 << 12 | b2 >>> 20;
        a1 = a1 + b2 | 0; d0 ^= a1; d0 = d0 << 8 | d0 >>> 24; c3 = c3 + d0 | 0; b2 ^= c3; b2 = b2 << 7 | b2 >>> 25;
        a2 = a2 + b3 | 0; d1 ^= a2; d1 = d1 << 16 | d1 >>> 16; c0 = c0 + d1 | 0; b3 ^= c0; b3 = b3 << 12 | b3 >>> 20;
        a2 = a2 + b3 | 0; d1 ^= a2; d1 = d1 << 8 | d1 >>> 24; c0 = c0 + d1 | 0; b3 ^= c0; b3 = b3 << 7 | b3 >>> 25;
        a3 = a3 + b0 | 0; d2 ^= a3; d2 = d2 << 16 | d2 >>> 16; c1 = c1 + d2 | 0; b0 ^= c1; b0 = b0 << 12 | b0 >>> 20;
        a3 = a3 + b0 | 0; d2 ^= a3; d2 = d2 << 8 | d2 >>> 24; c1 = c1 + d2 | 0; b0 ^= c1; b0 = b0 << 7 | b0 >>> 25;
    }
    out[0] = a0; out[1] = a1; out[2] = a2; out[3] = a3; out[4] = b0; out[5] = b1; out[6] = b2; out[7] = b3;
    out[8] = c0; out[9] = c1; out[10] = c2; out[11] = c3; out[12] = d0; out[13] = d1; out[14] = d2; out[15] = d3;
    if (add) for (let i = 0; i < 16; i++) out[i] = out[i] + w[i] | 0;
}

function _omg_chacha_over(s, b, p, count) {
    const w = _omg_chacha_words(s), out = new Int32Array(16);
    for (; count >= 64; count -= 64, p += 64) {
        _omg_chacha_block(w, out, true);
        for (let i = 0, k = p; i < 16; i++, k += 4) {
            const v = out[i];
            b[k] ^= v; b[k + 1] ^= v >> 8; b[k + 2] ^= v >> 16; b[k + 3] ^= v >> 24;
        }
        w[12]++;
    }
    if (count > 0) {
        _omg_chacha_block(w, out, true);
        for (let i = 0; i < count; i++) b[p + i] ^= out[i >> 2] >> 8 * (i & 3);
        w[12]++;
    }
    _omg_words_out(w.subarray(12, 13), s, 0, 1);
}

// Numbers of 130 bits are in six parts of 22 bits, so that no sum of products has more than the
// 53 bits that a number has here.
function _omg_poly_begin(b, p) {
    const k = _omg_words_in(b, p, 4);
    k[0] &= 0x0FFFFFFF; k[1] &= 0x0FFFFFFC; k[2] &= 0x0FFFFFFC; k[3] &= 0x0FFFFFFC;
    const r = new Float64Array(6);
    _omg_poly_parts(k[0], k[1], k[2], k[3], r);
    return { h: new Float64Array(6), r, pad: _omg_words_in(b, p + 16, 4), proved: 0 };
}
function _omg_poly_parts(a, b, c, d, to) {
    to[0] = a & 0x3FFFFF;
    to[1] = (a >>> 22 | b << 10) & 0x3FFFFF;
    to[2] = (b >>> 12 | c << 20) & 0x3FFFFF;
    to[3] = c >>> 2 & 0x3FFFFF;
    to[4] = (c >>> 24 | d << 8) & 0x3FFFFF;
    to[5] = d >>> 14;
}

// `n` blocks more. `above` is the 1 that stands above each, or 0 for one that has it in it.
function _omg_poly_blocks(poly, b, p, n, above) {
    const h = poly.h, r = poly.r, m = new Float64Array(6), up = 0x400000, down = 1 / up;
    const r0 = r[0], r1 = r[1], r2 = r[2], r3 = r[3], r4 = r[4], r5 = r[5];
    // Six parts are 132 bits: what is above them counts 4 * 5 times.
    const m1 = 20 * r1, m2 = 20 * r2, m3 = 20 * r3, m4 = 20 * r4, m5 = 20 * r5;
    let h0 = h[0], h1 = h[1], h2 = h[2], h3 = h[3], h4 = h[4], h5 = h[5];
    for (; n > 0; n--, p += 16) {
        _omg_poly_parts(b[p] | b[p + 1] << 8 | b[p + 2] << 16 | b[p + 3] << 24,
            b[p + 4] | b[p + 5] << 8 | b[p + 6] << 16 | b[p + 7] << 24,
            b[p + 8] | b[p + 9] << 8 | b[p + 10] << 16 | b[p + 11] << 24,
            b[p + 12] | b[p + 13] << 8 | b[p + 14] << 16 | b[p + 15] << 24, m);
        h0 += m[0]; h1 += m[1]; h2 += m[2]; h3 += m[3]; h4 += m[4]; h5 += m[5] + above * 0x40000;
        let d0 = h0 * r0 + h1 * m5 + h2 * m4 + h3 * m3 + h4 * m2 + h5 * m1;
        let d1 = h0 * r1 + h1 * r0 + h2 * m5 + h3 * m4 + h4 * m3 + h5 * m2;
        let d2 = h0 * r2 + h1 * r1 + h2 * r0 + h3 * m5 + h4 * m4 + h5 * m3;
        let d3 = h0 * r3 + h1 * r2 + h2 * r1 + h3 * r0 + h4 * m5 + h5 * m4;
        let d4 = h0 * r4 + h1 * r3 + h2 * r2 + h3 * r1 + h4 * r0 + h5 * m5;
        let d5 = h0 * r5 + h1 * r4 + h2 * r3 + h3 * r2 + h4 * r1 + h5 * r0;
        let over = Math.floor(d0 * down);
        h0 = d0 - over * up;
        d1 += over; over = Math.floor(d1 * down); h1 = d1 - over * up;
        d2 += over; over = Math.floor(d2 * down); h2 = d2 - over * up;
        d3 += over; over = Math.floor(d3 * down); h3 = d3 - over * up;
        d4 += over; over = Math.floor(d4 * down); h4 = d4 - over * up;
        d5 += over; over = Math.floor(d5 * down); h5 = d5 - over * up;
        h0 += over * 20; over = Math.floor(h0 * down); h0 -= over * up;
        h1 += over;
    }
    h[0] = h0; h[1] = h1; h[2] = h2; h[3] = h3; h[4] = h4; h[5] = h5;
}

// The bytes with zeros behind them up to a whole block; or, for `one`, with a 1 first.
function _omg_poly_bytes(poly, b, p, count, one) {
    const n = Math.floor(count / 16), rest = count % 16;
    _omg_poly_blocks(poly, b, p, n, 1);
    if (rest > 0) {
        const last = new Uint8Array(16);
        last.set(b.subarray(p + 16 * n, p + count));
        if (one) last[rest] = 1;
        _omg_poly_blocks(poly, last, 0, 1, one ? 0 : 1);
    }
}

function _omg_poly_end(poly, s) {
    // The parts fit into 32 bits now. The highest one has 20 bits of the 130.
    const h = Int32Array.from(poly.h), g = new Int32Array(6);
    let over = 0;
    for (let turn = 0; turn < 2; turn++) {
        for (let i = 0; i < 6; i++) {
            h[i] += over;
            over = h[i] >>> (i < 5 ? 22 : 20);
            h[i] &= i < 5 ? 0x3FFFFF : 0xFFFFF;
        }
        over *= 5;
    }
    h[0] += over;
    // Five more: is it 2 ** 130 then, that is it, without what is above.
    over = 5;
    for (let i = 0; i < 6; i++) {
        g[i] = h[i] + over;
        over = g[i] >>> (i < 5 ? 22 : 20);
        g[i] &= i < 5 ? 0x3FFFFF : 0xFFFFF;
    }
    for (let i = 0; i < 6; i++) h[i] ^= (h[i] ^ g[i]) & -over;
    const words = [h[0] | h[1] << 22, h[1] >>> 10 | h[2] << 12, h[2] >>> 20 | h[3] << 2 | h[4] << 24, h[4] >>> 8 | h[5] << 14];
    let sum = 0;
    for (let i = 0; i < 4; i++) {
        sum += (words[i] >>> 0) + (poly.pad[i] >>> 0);
        const v = sum | 0, k = 16 + 4 * i;
        s[k] = v; s[k + 1] = v >> 8; s[k + 2] = v >> 16; s[k + 3] = v >> 24;
        sum = Math.floor(sum / 0x100000000);
    }
}

function _omg_chacha_tag(poly, s, count) {
    const sizes = new Int32Array(4), last = new Uint8Array(16);
    sizes[0] = poly.proved | 0; sizes[1] = poly.proved / 0x100000000;
    sizes[2] = count | 0; sizes[3] = count / 0x100000000;
    _omg_words_out(sizes, last, 0, 4);
    _omg_poly_blocks(poly, last, 0, 1, 1);
    _omg_poly_end(poly, s);
}

function _omg_chacha(op, state, data, p, size) {
    const s = state.a, b = data.a, n = data.n;
    let fits = state.n === _OMG_CHACHA_CTX && p >= 0 && size >= 0 && p <= n && size <= n - p && op <= 26;
    if (fits) {
        if (op === 20) fits = size === 32;
        // The number of a block has 32 bits.
        if (op === 21) fits = Math.ceil(size / 64) <= 0x100000000 - (_omg_words_in(s, 0, 1)[0] >>> 0);
        if (op === 23 || op === 24) fits = state.poly && n - p - size >= 16 && size <= 0x3FFFFFFFC0;
    }
    if (!fits) omg_panic('ValueError', '_omg_cipher(): this does not fit together');
    const number = v => { s[0] = v; s[1] = s[2] = s[3] = 0; };
    switch (op) {
        case 20: {
            const key = b.slice(p, p + 32);
            s.fill(0, 0, _OMG_CHACHA_CTX);
            s.set(key, 32);
            break;
        }
        case 21: _omg_chacha_over(s, b, p, size); break;
        case 22: {
            // The key for the tag is the block with the number 0.
            const key = new Uint8Array(64);
            number(0);
            _omg_chacha_over(s, key, 0, 64);
            state.poly = _omg_poly_begin(key, 0);
            state.poly.proved = size;
            _omg_poly_bytes(state.poly, b, p, size, false);
            break;
        }
        case 23:
            number(1);
            _omg_chacha_over(s, b, p, size);
            _omg_poly_bytes(state.poly, b, p, size, false);
            _omg_chacha_tag(state.poly, s, size);
            state.poly = null;
            b.set(s.subarray(16, 32), p + size);
            break;
        case 24:
            _omg_poly_bytes(state.poly, b, p, size, false);
            _omg_chacha_tag(state.poly, s, size);
            state.poly = null;
            if (_omg_other_tag(s, b, p + size)) return 0;
            number(1);
            _omg_chacha_over(s, b, p, size);
            break;
        case 25: {
            const poly = _omg_poly_begin(s, 32);
            _omg_poly_bytes(poly, b, p, size, true);
            _omg_poly_end(poly, s);
            break;
        }
        default: {
            const out = new Int32Array(16);
            _omg_chacha_block(_omg_chacha_words(s), out, false);
            _omg_words_out(out, s, 32, 4);
            _omg_words_out(out.subarray(12), s, 48, 4);
        }
    }
    return 1;
}

function omg__omg_cipher(what, state, data, from, count) {
    if (!omg_is_int(what) || !(state instanceof OmgBytes) || !(data instanceof OmgBytes) || !omg_is_int(from) || !omg_is_int(count)) {
        omg_panic('TypeError', '_omg_cipher() expects (int, byte list, byte list, int, int)');
    }
    const op = Number(what) & 255, c = state.cipher, n = data.n;
    if (op >= 20) return _omg_chacha(op, state, data, Number(from), Number(count));
    let fits = state.n === _OMG_AES_CTX && from >= 0 && count >= 0 && from <= n && count <= n - Number(from);
    if (fits) {
        if (op === 1) fits = count == 16 || count == 24 || count == 32;
        else if (!c) fits = false;
        else if (op === 11 || op === 12) fits = n - Number(from) - Number(count) >= 16;
        else if (op !== 4 && op !== 10) fits = (Number(count) & 15) === 0 && op >= 2 && op <= 9;
    }
    if (!fits) omg_panic('ValueError', '_omg_cipher(): this does not fit together');
    const s = state.a, b = data.a, p = Number(from), size = Number(count);
    switch (op) {
        case 1: _omg_aes_key(state, b, p, size); break;
        case 2: case 3: _omg_aes_blocks(c, b, p, size / 16, op === 3); break;
        case 4: _omg_aes_count(c, s, b, p, size); break;
        case 5: case 7: _omg_aes_chain(c, s, b, p, size / 16, op === 5); break;
        case 6: _omg_aes_unchain(c, s, b, p, size / 16); break;
        case 8: case 9: _omg_aes_xts(c, s, b, p, size / 16, op === 9); break;
        case 10:
            s.fill(0, 16, 32);
            c.extra = size;
            _omg_ghash(c, s, b, p, size);
            break;
        case 11:
            _omg_put_be32(s, 12, 2);
            _omg_aes_count(c, s, b, p, size);
            _omg_ghash(c, s, b, p, size);
            _omg_gcm_tag(c, s, size);
            b.set(s.subarray(16, 32), p + size);
            break;
        default:
            _omg_ghash(c, s, b, p, size);
            _omg_gcm_tag(c, s, size);
            if (_omg_other_tag(s, b, p + size)) return 0;
            _omg_put_be32(s, 12, 2);
            _omg_aes_count(c, s, b, p, size);
    }
    return 1;
}

// _omg_numbers: arithmetic modulo a large odd number for public keys. src/runtime/x64/numbers.omg says
// what the steps mean. Here a number is a row of digits of 21 to 24 bits, kept as Floats: so wide that
// the 2 * digits products that meet in one column of a multiplication add up to less than 2 ** 53, and nothing
// has to be carried before the end. All products are Montgomery's: a * b / R, where R is 2 to the power
// of all bits of the digits. Neither the places nor the number of steps depend on the numbers.
// The registers are not in the bytes of the context, but beside them.
function _omg_num_begin(state, b, p, size) {
    const k = size / 8;
    if (!Number.isInteger(k) || k > 128 || k === 0 || (k % 4 !== 0 && k !== 6 && k !== 9) || (b[p] & 1) === 0) return false;
    let any = b[p] ^ 1;
    for (let i = 1; i < size; i++) any |= b[p + i];
    const count = (state.n - 96 - 24 * k) / size;
    if (any === 0 || !Number.isInteger(count) || count < 2 || count > 256) return false;
    let bits = 24, digits = Math.ceil((64 * k + 1) / 24);
    while ((2 * digits + 1) * 4 ** bits > 2 ** 53) {
        bits--;
        digits = Math.ceil((64 * k + 1) / bits);
    }
    const flat = new Float64Array(count * digits), r = [];
    for (let i = 0; i < count; i++) r.push(flat.subarray(i * digits, (i + 1) * digits));
    const c = {
        size, count, bits, digits, r, v: 0, mask: 2 ** bits - 1, whole: 2 ** bits, part: 2 ** -bits,
        n: new Float64Array(digits), t: new Float64Array(digits), d: new Float64Array(digits), square: new Float64Array(digits),
    };
    _omg_num_load(c, c.n, b, p, size);
    // n * v = -1: each turn has twice as many bits right.
    const n0 = c.n[0] | 0;
    let v = n0;
    for (let i = 0; i < 4; i++) v = Math.imul(v, 2 - Math.imul(n0, v));
    c.v = -v & c.mask;
    // R modulo n stands for 1. If n has all its bits, that begins with 2 ** (64 * k) - n; otherwise with 1. Doubled
    // `bits` times more it stands for 2 ** bits, and that to the power `digits` for R: so it is R * R.
    const one = r[1], square = c.square;
    let first = 0;
    if (b[p + size - 1] >> 7) first = 64 * k;
    c.t.fill(0);
    c.t[Math.floor(first / bits)] = 2 ** (first % bits);
    _omg_num_below(c, one);
    for (let i = first; i < bits * digits; i++) _omg_num_plus(c, one, one, one);
    square.set(one);
    for (let i = 0; i < bits; i++) _omg_num_plus(c, square, square, square);
    const base = square.slice();
    let bit = 1;
    while (bit * 2 <= digits) bit *= 2;
    for (bit >>= 1; bit > 0; bit >>= 1) {
        _omg_num_times(c, square, square, square);
        if (digits & bit) _omg_num_times(c, square, square, base);
    }
    // 2 ** (64 * k), which is another number than R here
    base.fill(0);
    base[Math.floor(64 * k / bits)] = 2 ** (64 * k % bits);
    _omg_num_times(c, r[0], base, square);
    state.numbers = c;
    return true;
}

// Bytes, the lowest first, as digits, and back
function _omg_num_load(c, to, b, p, size) {
    const bits = c.bits;
    let have = 0, held = 0, j = 0;
    to.fill(0);
    for (let i = 0; i < size; i++) {
        held |= b[p + i] << have;
        have += 8;
        if (have >= bits) {
            to[j++] = held & c.mask;
            held = held >>> bits;
            have -= bits;
        }
    }
    if (have > 0) to[j] = held;
}

function _omg_num_store(c, b, p, size, from) {
    let have = 0, held = 0, j = 0;
    for (let i = 0; i < size; i++) {
        if (have < 8) {
            held |= (j < c.digits ? from[j] : 0) << have;
            j++;
            have += c.bits;
        }
        b[p + i] = held;
        held >>>= 8;
        have -= 8;
    }
}

// to := c.t, whose digits may be too large, if it is less than n, otherwise c.t - n. It is less than 2 * n.
function _omg_num_below(c, to) {
    const t = c.t, d = c.d, n = c.n, digits = c.digits, whole = c.whole, part = c.part, mask = c.mask;
    let over = 0, under = 0;
    for (let i = 0; i < digits; i++) {
        const x = t[i] + over;
        over = Math.floor(x * part);
        const low = x - over * whole;
        const y = (low - n[i] - under) | 0;
        under = y >>> 31;
        t[i] = low;
        d[i] = y & mask;
    }
    const keep = -under | 0;
    for (let i = 0; i < digits; i++) {
        const y = d[i] | 0;
        to[i] = y ^ (y ^ (t[i] | 0)) & keep;
    }
}

function _omg_num_times(c, to, a, b) {
    const t = c.t, n = c.n, digits = c.digits, v = c.v, mask = c.mask, part = c.part, n0 = n[0], last = digits - 1;
    t.fill(0);
    for (let i = 0; i < digits; i++) {
        const by = b[i];
        const low = t[0] + a[0] * by;
        // as much of n as makes the lowest digit 0, which is dropped
        const m = Math.imul(low, v) & mask;
        const over = (low + m * n0) * part;
        t[0] = t[1] + a[1] * by + m * n[1] + over;
        for (let j = 2; j < digits; j++) t[j - 1] = t[j] + a[j] * by + m * n[j];
        t[last] = 0;
    }
    _omg_num_below(c, to);
}

function _omg_num_plus(c, to, a, b) {
    const t = c.t, digits = c.digits;
    for (let i = 0; i < digits; i++) t[i] = a[i] + b[i];
    _omg_num_below(c, to);
}

function _omg_num_minus(c, to, a, b) {
    const t = c.t, n = c.n, digits = c.digits, mask = c.mask, bits = c.bits;
    let under = 0, over = 0;
    for (let i = 0; i < digits; i++) {
        const x = (a[i] - b[i] - under) | 0;
        under = x >>> 31;
        t[i] = x & mask;
    }
    const again = -under | 0;
    for (let i = 0; i < digits; i++) {
        const x = ((t[i] | 0) + (n[i] & again) + over) | 0;
        over = x >>> bits;
        to[i] = x & mask;
    }
}

function _omg_num_run(c, p, at, size) {
    const r = c.r, count = c.count, digits = c.digits;
    for (const end = at + size; at < end; at += 4) {
        const step = p[at], b = p[at + 3];
        if (p[at + 1] >= count || p[at + 2] >= count) return false;
        const d = r[p[at + 1]], a = r[p[at + 2]];
        if (step === 0 || step === 2 || step === 3) {
            if (b >= count) return false;
            if (step === 0) _omg_num_times(c, d, a, r[b]);
            else if (step === 2) _omg_num_plus(c, d, a, r[b]);
            else _omg_num_minus(c, d, a, r[b]);
        } else if (step === 1) {
            if (b === 0) return false;
            _omg_num_times(c, d, a, a);
            for (let i = 1; i < b; i++) _omg_num_times(c, d, d, d);
        } else if (step === 4 || step === 6) {
            if (b > 1) return false;
            const on = -b | 0, back = step === 4 ? on : 0;
            for (let i = 0; i < digits; i++) {
                const x = d[i] | 0, y = a[i] | 0;
                d[i] = x ^ (x ^ y) & on;
                a[i] = y ^ (x ^ y) & back;
            }
        } else if (step === 5) {
            const first = p[at + 2], t = c.t;
            if (first + 16 > count || b > 15) return false;
            t.fill(0);
            for (let i = 0; i < 16; i++) {
                const on = ((i ^ b) - 1) >> 31, from = r[first + i];
                for (let j = 0; j < digits; j++) t[j] = t[j] | from[j] & on;
            }
            d.set(t);
        } else return false;
    }
    return true;
}

function omg__omg_numbers(what, state, data, from, count) {
    if (!omg_is_int(what) || !(state instanceof OmgBytes) || !(data instanceof OmgBytes) || !omg_is_int(from) || !omg_is_int(count)) {
        omg_panic('TypeError', '_omg_numbers() expects (int, byte list, byte list, int, int)');
    }
    const op = Number(what) & 255, r = Number(what) >> 8, p = Number(from), size = Number(count), b = data.a;
    let done = false;
    if (p >= 0 && size >= 0 && p <= data.n && size <= data.n - p) {
        const c = state.numbers;
        if (op === 1) done = _omg_num_begin(state, b, p, size);
        else if (c) {
            if (op === 4) done = size % 4 === 0 && _omg_num_run(c, b, p, size);
            else if ((op === 2 || op === 3) && size <= c.size && r >= 0 && r < c.count) {
                const plain = new Float64Array(c.digits);
                if (op === 2) {
                    _omg_num_load(c, plain, b, p, size);
                    _omg_num_times(c, c.r[r], plain, c.square);
                } else {
                    plain[0] = 1;
                    _omg_num_times(c, plain, c.r[r], plain);
                    _omg_num_store(c, b, p, size, plain);
                }
                done = true;
            }
        }
    }
    if (!done) omg_panic('ValueError', '_omg_numbers(): this does not fit together');
    return null;
}

// bytes_find(b, what), bytes_find(b, what, from): where a byte, some bytes or a text
// stand first, or -1. As in the other runtimes: the first byte is looked for, and
// when that has been in vain too often, one byte after the other.
function omg_bytes_find(b, what, from) {
    if (!(b instanceof OmgBytes) || !(from === undefined || omg_is_int(from)) ||
        !(omg_is_int(what) || typeof what === 'string' || what instanceof OmgBytes)) {
        omg_panic('TypeError', 'bytes_find() expects (byte list, int, str or byte list[, int])');
    }
    let at = from === undefined ? 0 : Number(from);
    if (at < 0) at = Math.max(at + b.n, 0);
    if (omg_is_int(what)) {
        if (what < 0 || what > 255) omg_panic('ValueError', 'bytes_find(): a byte is 0 to 255, got ' + what);
        return at < b.n ? b.a.subarray(0, b.n).indexOf(Number(what), at) : -1;
    }
    const sub = typeof what === 'string' ? new TextEncoder().encode(what) : what.a.subarray(0, what.n);
    const m = sub.length, all = b.a.subarray(0, b.n);
    if (at > b.n) return -1;
    if (m === 0) return at;
    let work = 0;
    const start = at;
    while (at <= b.n - m) {
        at = all.indexOf(sub[0], at);
        if (at < 0 || at > b.n - m) return -1;
        let k = 1;
        while (k < m && all[at + k] === sub[k]) k++;
        if (k === m) return at;
        at++;
        work += k;
        if (work > 4096 + 4 * (at - start)) return _omg_find_slowly(all, at, sub);
    }
    return -1;
}

// `back[i]` says how many bytes at the front of `sub` are also the last ones of its
// first i + 1. So no byte of `all` is looked at from the front again (Knuth, Morris, Pratt).
function _omg_find_slowly(all, at, sub) {
    const m = sub.length, back = new Int32Array(m);
    let k = 0;
    for (let i = 1; i < m; i++) {
        while (k > 0 && sub[k] !== sub[i]) k = back[k - 1];
        if (sub[k] === sub[i]) k++;
        back[i] = k;
    }
    k = 0;
    for (; at < all.length; at++) {
        while (k > 0 && sub[k] !== all[at]) k = back[k - 1];
        if (sub[k] === all[at]) k++;
        if (k === m) return at - m + 1;
    }
    return -1;
}

function omg_to_bytes(x) {
    if (x instanceof OmgBytes) return new OmgBytes(x.a.slice(0, x.n), x.n);
    if (typeof x === 'string') return omg_bytes_from(new TextEncoder().encode(x));
    if (!Array.isArray(x)) omg_panic('TypeError', 'to_bytes() expects a list, a string or a byte list');
    const a = new Uint8Array(x.length);
    for (let i = 0; i < x.length; i++) a[i] = omg_byte_check(x[i]);
    return new OmgBytes(a, x.length);
}

// === Values as bytes =======================================================
//
// value_to_bytes and bytes_to_value. The format is described in
// src/runtime/x64/builtins.omg; it is the same on every back end.

const _OMG_PK_DEPTH = 1000;

function _omg_pk_known(v) {
    if (v === undefined) return [];
    if (!Array.isArray(v) || !v.every(omg_is_dict)) {
        omg_panic('TypeError', 'the second argument is a list of classes');
    }
    return v;
}

function omg_value_to_bytes(value, classes) {
    const known = _omg_pk_known(classes);
    let a = new Uint8Array(64), n = 0;
    const text = new TextEncoder();
    function room(k) {
        if (n + k <= a.length) return;
        const na = new Uint8Array(Math.max(a.length * 2, n + k));
        na.set(a);
        a = na;
    }
    function byte(c) { room(1); a[n++] = c; }
    function num(u) {                       // a Number, or a BigInt when it may be large
        if (typeof u === 'bigint') {
            for (; u > 0xffffffffn; u >>= 7n) byte(Number(u & 127n) | 128);
            u = Number(u);
        }
        for (; u > 127; u = Math.floor(u / 128)) byte((u % 128) | 128);
        byte(u);
    }
    function bytes(b, k) { num(k); room(k); a.set(b.subarray(0, k), n); n += k; }
    function str(s) { const b = text.encode(s); bytes(b, b.length); }
    function put(v, depth) {
        if (v === null || v === undefined) return byte(0);
        if (typeof v === 'boolean') return byte(v ? 2 : 1);
        if (typeof v === 'number' && Math.abs(v) < 2251799813685248) {
            byte(3);
            return num(v < 0 ? (-1 - v) * 2 + 1 : v * 2);
        }
        if (omg_is_int(v)) {
            v = BigInt(v);
            byte(3);
            return num(v < 0n ? (-1n - v) * 2n + 1n : v * 2n);
        }
        if (v instanceof OmgFloat) {
            byte(4);
            room(8);
            new DataView(a.buffer).setFloat64(n, v.v, true);
            if (v.v !== v.v) a.set([0, 0, 0, 0, 0, 0, 0xf8, 0x7f], n);
            n += 8;
            return;
        }
        if (typeof v === 'string') { byte(5); return str(v); }
        if (v instanceof OmgBytes) { byte(7); return bytes(v.a, v.n); }
        const place = known.indexOf(v);
        if (place >= 0) { byte(10); return num(place); }
        if (!Array.isArray(v) && !omg_is_dict(v)) {
            omg_panic('TypeError', 'value_to_bytes: a proc cannot be bytes, nor a class or an object of one that is not among the second argument');
        }
        if (depth === _OMG_PK_DEPTH) {
            omg_panic('ValueError', 'value_to_bytes: more than 1000 lists and dicts in each other, or one that contains itself');
        }
        if (Array.isArray(v)) {
            byte(6);
            num(v.length);
            for (const x of v) put(x, depth + 1);
            return;
        }
        byte(v.__omg_frozen === true ? 9 : 8);
        num(v.size);
        for (const [k, x] of v) { str(k); put(x, depth + 1); }
    }
    put(value, 0);
    return new OmgBytes(a, n);
}

function omg_bytes_to_value(v, classes) {
    const known = _omg_pk_known(classes);
    if (!Array.isArray(v) && !(v instanceof OmgBytes)) omg_panic('TypeError', 'bytes_to_value() expects a byte list');
    const b = v instanceof OmgBytes ? v : omg_to_bytes(v);
    const a = b.a, end = b.n, text = new TextDecoder('utf-8', { ignoreBOM: true });
    let at = 0;
    function broken() { omg_panic('ValueError', 'bytes_to_value: these are not the bytes of a value'); }
    function num() {                        // a Number, or a BigInt when it is large
        let u = 0;
        for (let i = 0; i < 7 && at < end; i++) {
            const c = a[at++];
            u += (c & 127) * 2 ** (7 * i);
            if (c < 128) return u;
        }
        u = BigInt(u);
        for (let shift = 49n; shift < 64n && at < end; shift += 7n) {
            const c = a[at++];
            if (shift === 63n && c > 1) break;
            u |= BigInt(c & 127) << shift;
            if (c < 128) return u;
        }
        return broken();
    }
    function len() {
        const n = num();
        if (n > end - at) broken();
        return Number(n);
    }
    function str() { const n = len(); at += n; return text.decode(a.subarray(at - n, at)); }
    function get(depth) {
        const what = at < end ? a[at++] : 255;
        if (what === 3) {
            const u = num();
            if (typeof u === 'number') return u % 2 ? -1 - (u - 1) / 2 : u / 2;
            return omg_int_of(u & 1n ? -1n - (u >> 1n) : u >> 1n);
        }
        if (what === 5) return str();
        if (what === 0) return null;
        if (what === 1 || what === 2) return what === 2;
        if (what === 4 && end - at >= 8) {
            at += 8;
            return new OmgFloat(new DataView(a.buffer, a.byteOffset).getFloat64(at - 8, true));
        }
        if (what === 7) { const n = len(); at += n; return new OmgBytes(a.slice(at - n, at), n); }
        if (what === 10) {
            const i = Number(num());
            if (i < known.length) return known[i];
        }
        if ((what !== 6 && what !== 8 && what !== 9) || depth === _OMG_PK_DEPTH) broken();
        let n = len();
        if (what === 6) {
            const l = [];
            while (n-- > 0) l.push(get(depth + 1));
            return l;
        }
        const d = new Map();
        while (n-- > 0) { const k = str(); d.set(k, get(depth + 1)); }
        if (d.has('__class__') && !_omg_types_made(d)) broken();
        for (const k of ['__types__', '__static_types__']) if (d.has(k)) _omg_marks(d, k, d.get(k));
        if (what === 9) d.__omg_frozen = true;
        return d;
    }
    const out = get(0);
    if (at !== end) broken();
    return out;
}

// === Coercion (mirror of omg_as_int / omg_as_double in omg_rt.h) ==========

const OMG_I64_MIN = -9223372036854775808n;
const OMG_I64_MAX =  9223372036854775807n;

// The BigInt that came out of `what` as an Int, if it has 64 bits.
function omg_check_i64(v, what) {
    if (v < OMG_I64_MIN || v > OMG_I64_MAX) omg_overflow(what);
    return omg_int_of(v);
}
function omg_overflow(what) { omg_panic('ValueError', 'integer overflow in ' + what); }

// A letter beyond U+FFFF takes two places in a text of JavaScript. This is
// null for a text without any, whose places are its letters; otherwise a
// list of its letters. A loop over a text asks once for each letter, so the
// answer for the last two long texts is kept. Two equal texts can be two strings, which
// are compared letter by letter: the one that was asked for last stays, as it comes again.
const _OMG_SURROGATE_RE = /[\uD800-\uDFFF]/;
const _omg_letters_of = [{ text: '', letters: null }, { text: '', letters: null }];

function _omg_letters(s) {
    if (s.length < 32) return _OMG_SURROGATE_RE.test(s) ? Array.from(s) : null;
    let k = _omg_letters_of[0];
    if (k.text === s) {
        k.text = s;
        return k.letters;
    }
    k = _omg_letters_of[1];
    if (k.text !== s) k.letters = _OMG_SURROGATE_RE.test(s) ? Array.from(s) : null;
    k.text = s;
    _omg_letters_of[1] = _omg_letters_of[0];
    _omg_letters_of[0] = k;
    return k.letters;
}

function _omg_str_cmp(a, b) {
    if (a === b) return 0;
    if (_omg_letters(a) === null && _omg_letters(b) === null) {
        return a < b ? -1 : 1;
    }
    let i = 0, j = 0;
    const la = a.length, lb = b.length;
    while (i < la && j < lb) {
        const ca = a.codePointAt(i);
        const cb = b.codePointAt(j);
        if (ca !== cb) return ca < cb ? -1 : 1;
        i += ca > 0xFFFF ? 2 : 1;
        j += cb > 0xFFFF ? 2 : 1;
    }
    return i < la ? 1 : (j < lb ? -1 : 0);
}

// An Int as it is; anything else is a TypeError with this message. For
// what does not convert its arguments.
function omg_want_int(v, message) {
    if (!omg_is_int(v)) omg_panic('TypeError', message);
    return v;
}

// A Number without a fraction as an Int. `what` begins the message if there
// is no such Int.
function _omg_whole(r, what) {
    if (r <= _OMG_SAFE && r >= -_OMG_SAFE) return r + 0;       // -0 is 0
    if (!(r >= -9223372036854775808 && r < 9223372036854775808)) {
        omg_panic('ValueError', what + ' ' + r + ' is outside the i64 range');
    }
    return BigInt(r);
}

// The Int a text spells, or null: digits with a sign or without, nothing else.
function omg_parse_int(s) {
    if (!/^[+-]?\d+$/.test(s)) return null;
    if (s.length < 16) return Number(s) + 0;
    const n = BigInt(s);
    return n < OMG_I64_MIN || n > OMG_I64_MAX ? null : omg_int_of(n);
}

function omg_as_int(v) {
    if (typeof v === 'number' || typeof v === 'bigint') return v;
    if (typeof v === 'boolean') return v ? 1 : 0;
    if (v instanceof OmgFloat) {
        return omg_raw_int(v.v);
    }
    _omg_no_number(v);
}

// A text is no number either, whatever is in it (docs/adr/0106).
function _omg_no_number(v) {
    throw new OmgError('TypeError', _omg_a_kind(v) + ' is not a number' + (typeof v === 'string' ? ': int() and float() make one of it' : ''));
}

// A value in an error: "an Int", "none".
function _omg_a_kind(v) {
    const kind = _omg_kinds[omg_type_of(v)];
    return kind === 'None' ? 'none' : (kind === 'Int' ? 'an ' : 'a ') + kind;
}

// The number a string spells, or null. Number() and parseFloat() both
// take more than OMG does, so the form is checked first.
function omg_parse_float(s) {
    if (/^[+-]?(\d+(\.\d*)?|\.\d+)([eE][+-]?\d+)?$/.test(s)) return parseFloat(s);
    const word = /^([+-]?)(inf|infinity|nan)$/i.exec(s);
    if (!word) return null;
    if (word[2].toLowerCase() === 'nan') return NaN;
    return word[1] === '-' ? -Infinity : Infinity;
}

// The Number that a value is as a Float.
function omg_as_float(v) {
    if (v instanceof OmgFloat) return v.v;
    if (typeof v === 'number') return v;
    if (typeof v === 'bigint') return Number(v);
    if (typeof v === 'boolean') return v ? 1 : 0;
    _omg_no_number(v);
}

function omg_truthy(v) {
    if (v === null) return false;
    if (typeof v === 'boolean') return v;
    if (typeof v === 'number') return v !== 0;
    if (v instanceof OmgFloat) return v.v !== 0;
    if (typeof v === 'string') return v.length > 0;
    if (Array.isArray(v)) return v.length > 0;
    if (v instanceof Map) return v.size > 0;
    if (v instanceof OmgBytes) return v.n > 0;
    return true;
}

// === Where the program is, for tracebacks ==================================
//
// Generated code keeps in omg_place where it is, up to date wherever an error can be
// raised. That is a number of an entry in omg_places, which has two items for each: the
// file, and the line in the low 21 bits with the column above them, 0 if it is not known
// (docs/adr/0090). A proc starts with
// omg_enter, which puts its name and where it was called from on the stack
// of frames, and ends with omg_leave, which goes back to there. An error
// leaves its frames where they are: the traceback needs them, and what
// catches it takes them off (omg_caught). The frames are used again and
// again; omg_depth says how many are in use.

let omg_src_files = [];
let omg_places = [0, 0];
let omg_place = 0;
let omg_depth = 0;
const omg_frame_stack = [];

function omg_enter(name) {
    if (omg_depth === omg_frame_stack.length) omg_frame_stack.push({ name: '', place: 0 });
    const f = omg_frame_stack[omg_depth];
    f.name = name;
    f.place = omg_place;
    omg_depth++;
}

function omg_leave(value) {
    const f = omg_frame_stack[--omg_depth];
    omg_place = f.place;
    return value;
}

function omg_lookup_file(fi) {
    if (fi < 0 || fi >= omg_src_files.length) return '<unknown>';
    return omg_src_files[fi];
}

// Python-style traceback. Matches the layout produced by the Rust
// runtime / AOT path / OMG VM byte-for-byte — a uniform error UX
// across every implementation.
//
// Line 0 is in a proc that the compiler wrote, as for `x is C`.
function omg_trace_line(at, name) {
    const place = omg_places[2 * Number(at) + 1], line = place & 2097151, column = place >>> 21;
    if (line === 0) return '';
    return '  File "' + omg_lookup_file(omg_places[2 * Number(at)]) + '", line ' + line + (column === 0 ? '' : ', column ' + column) + ', in ' + name + '\n';
}

// Of many calls it shows this many of the outermost and as many of the
// innermost, and says how many there are between them. As in the other runtimes.
const OMG_TRACE_ENDS = 20;

// `trail`: where an error that is raised again came from (see omg_trail_of).
const OMG_TRACEBACK_HEAD = 'Traceback (most recent call last):\n';

function omg_format_traceback(fullmsg, trail) {
    let out = OMG_TRACEBACK_HEAD;
    if (omg_depth > 0) {
        const first = omg_frame_stack[0];
        out += omg_trace_line(first.place, '<top-level>');
    }
    const rows = omg_depth + (trail ? 0 : 1);
    for (let i = 1; i < omg_depth; i++) {
        const f = omg_frame_stack[i];
        if (i < OMG_TRACE_ENDS || i >= rows - OMG_TRACE_ENDS) {
            out += omg_trace_line(f.place, omg_frame_stack[i - 1].name);
        } else if (i === OMG_TRACE_ENDS) {
            const more = rows - 2 * OMG_TRACE_ENDS;
            out += '  ... ' + more + (more === 1 ? ' more call' : ' more calls') + ' ...\n';
        }
    }
    for (const at of trail || [[omg_place, omg_frame_name(omg_depth)]]) out += omg_trace_line(at[0], at[1]);
    out += fullmsg;
    return out;
}

// === Errors ================================================================

// What the engine notes about the calls that led to an error is not used,
// and finding it out takes most of the time that an error costs.
class OmgError extends Error {
    constructor(kind, message) {
        const limit = Error.stackTraceLimit;
        Error.stackTraceLimit = 0;
        super(kind + ': ' + message);
        Error.stackTraceLimit = limit;
        this.kind = kind;
        this.omgMessage = message;
    }
}

function omg_panic(kind, msg) { throw new OmgError(kind, msg); }

// The error that the program sees for something thrown. Every call of a
// proc is one in JavaScript, so calls without an end stop in the engine's
// RangeError, or Firefox's InternalError. A RangeError about anything else is a
// list or a text that is longer than the engine can have: there is no memory for it,
// and as everywhere no `except` takes that.
function _omg_error_of(e) {
    if (!(e instanceof RangeError) && e?.name !== 'InternalError') return e;
    if (/call stack|recursion/i.test(e.message)) return new OmgError('RuntimeError', 'maximum recursion depth exceeded');
    return new Error('out of memory');
}

// Where the error that was caught last came from: [place, proc] from the
// proc with the `try` to the one that raised it, and the text of the error. One
// that is raised again is shown with them, and not as if it began there. The
// handler keeps them until then (error_trail) and gives them back.
let omg_trail = [];
let omg_trail_text = '';
const OMG_TRAIL_MAX = 32;

function omg_frame_name(depth) { return depth > 0 ? omg_frame_stack[depth - 1].name : '<top-level>'; }

function omg_trail_of(e, depth) {
    const old = e.trail || [[omg_place, omg_frame_name(omg_depth)]];
    const out = [];
    for (let i = Math.max(depth, omg_depth - (OMG_TRAIL_MAX - old.length)); i < omg_depth; i++) {
        const f = omg_frame_stack[i];
        out.push([f.place, omg_frame_name(i)]);
    }
    return out.concat(old);
}

// At the start of a catch: the text of the error. The proc goes on with
// `depth` frames. What is no error of OMG goes on up.
function omg_caught(e, depth) {
    e = _omg_error_of(e);
    if (!(e instanceof OmgError)) throw e;
    omg_trail = omg_trail_of(e, depth);
    omg_depth = depth;
    return omg_trail_text = e.kind + ': ' + e.omgMessage;
}

function omg_error_trail() { return omg_trail; }

function omg_error_trail_back(text, places) {
    omg_trail_text = text;
    omg_trail = places;
    return false;
}

// traceback(): what an uncaught error would have shown of the one that was caught
// last, from the proc with the `try` on, and without its text. '' when there was none.
function omg_traceback() {
    if (omg_trail.length === 0) return '';
    return OMG_TRACEBACK_HEAD + omg_trail.map(at => omg_trace_line(at[0], at[1])).join('');
}

// The error that a catch without kinds has got. One that tells a task or a generator to
// end is not for it, and goes on.
function omg_error_taken(text) {
    if (/^CancelledError[:.]/.test(text)) omg_raise_again(text);
    return text;
}

// An error that nothing caught: a traceback, then `Kind: message`.
function omg_uncaught(e) {
    e = _omg_error_of(e);
    if (!(e instanceof OmgError) && e.message !== 'out of memory') throw e;
    const ask = e instanceof OmgError ? null : omg_ask_where;
    omg_ask_where = null;
    const trace = ask !== null ? omg_call0(ask)
        : omg_format_traceback(e instanceof OmgError ? e.kind + ': ' + e.omgMessage : e.message, e.trail);
    if (typeof process !== 'undefined') {
        process.stderr.write(trace + '\n');
        process.exit(1);
    }
    e.message = trace;
    throw e;
}

// No kind: it is in front of the text, as a program chose it.
function omg_raise(message, kind) {
    const text = omg_to_string(message);
    if (kind !== '') omg_panic(kind, text);
    throw omg_whole_error(text);
}

function omg_whole_error(text) {
    const at = text.indexOf(': ');
    return new OmgError(text.slice(0, at), text.slice(at + 2));
}

// An error that was caught, after `finally` or by `raise()`.
function omg_raise_again(text) {
    const e = omg_whole_error(text);
    if (text === omg_trail_text) e.trail = omg_trail;
    throw e;
}

function omg_assert(v) {
    if (!omg_truthy(v)) omg_panic('AssertionError', 'assertion failed');
}

// The state of a variable nothing has been stored into yet. It is not an
// OMG value: whatever reads or changes such a variable asks first, and
// raises UndefinedIdentError, the way the VMs do when a name is missing
// from the environment. A variable that is shared by several procs holds a
// cell, a list with the value in it, or this.
const OMG_UNSET = Symbol('omg_unset');

function omg_undefined(name) { omg_panic('UndefinedIdentError', name + ' has no value yet'); }

// It is told the place, so that nothing has to be noted for the usual case.
function omg_known(v, name, place) {
    return v === OMG_UNSET ? _omg_unknown(name, place) : v;
}
function _omg_unknown(name, place) {
    omg_place = place;
    omg_undefined(name);
}

// === to_string + emit ======================================================

// The text of a Float: the fewest digits that read back as the same
// number, in plain decimal from 0.0001 up to (not including) 10^17, and
// outside of that with an exponent. JavaScript finds the same digits, but
// draws the lines elsewhere and spells some of it differently.
function omg_float_text(v) {
    if (v !== v) return 'nan';
    if (v === 0) return Object.is(v, -0) ? '-0.0' : '0.0';
    const mag = Math.abs(v);
    if (mag === Infinity) return v < 0 ? '-inf' : 'inf';
    if (mag >= 1e-4 && mag < 1e17) {
        const s = v.toString();
        return s.includes('.') ? s : s + '.0';
    }
    return v.toExponential().replace(/e([+-])(\d)$/, 'e$10$2');
}

// What a List or Dict holds, as it is written in a program (ADR 103).
const OMG_ESCAPED = { '"': '\\"', '\\': '\\\\', '\n': '\\n', '\t': '\\t', '\r': '\\r' };
function omg_quoted(s) {
    return '"' + s.replace(/["\\\x00-\x1f\x7f]/g, (c) => OMG_ESCAPED[c] || '\\x' + c.charCodeAt(0).toString(16).padStart(2, '0')) + '"';
}
function omg_inside(v, seen) {
    return typeof v === 'string' ? omg_quoted(v) : omg_to_string(v, seen);
}

// Mirrors omg_rt.h's omg_value_to_cstr / omg_print_value. Used by
// `emit` and by string concatenation when one side is non-string.
function omg_to_string(v, seen) {
    if (v === null) return 'none';
    if (typeof v === 'boolean') return v ? 'true' : 'false';
    if (typeof v === 'string') return v;
    if (typeof v === 'number' || typeof v === 'bigint') return v.toString();
    if (v instanceof OmgFloat) return omg_float_text(v.v);
    if (Array.isArray(v)) {
        // `seen` holds the containers on the current path, so a list
        // that contains itself prints as [...] instead of recursing
        // forever, while one that merely appears twice prints in full.
        if (seen === undefined) seen = new Set();
        if (seen.has(v)) return '[...]';
        seen.add(v);
        const out = '[' + v.map((x) => omg_inside(x, seen)).join(', ') + ']';
        seen.delete(v);
        return out;
    }
    if (v instanceof Map) {
        // An object is `P {x: 1}`, and a class `<class P>`.
        const of = v.get('__class__');
        const name = of instanceof Map ? of.get('__name__') : undefined;
        const named = typeof name === 'string';
        const before = named ? name + ' ' : '';
        if (!named && v.has('__omg_class__') && typeof v.get('__name__') === 'string') return '<class ' + v.get('__name__') + '>';
        if (seen === undefined) seen = new Set();
        if (seen.has(v)) return before + '{...}';
        seen.add(v);
        const parts = [];
        for (const [k, val] of v) if (!named || k !== '__class__') parts.push((/^[A-Za-z_][A-Za-z0-9_]*$/.test(k) ? k : omg_quoted(k)) + ': ' + omg_inside(val, seen));
        seen.delete(v);
        return before + '{' + parts.join(', ') + '}';
    }
    if (v instanceof OmgBytes) return '[' + v.a.subarray(0, v.n).join(', ') + ']';
    if (v instanceof OmgProc) return '<proc>';
    return String(v);
}

// emit: print to stdout with a trailing newline. In node we use
// console.log which adds the newline; for browser playgrounds we
// override _omg_write to redirect into the page.
let _omg_write = (s) => { console.log(s); };
function omg_emit(v) { _omg_write(omg_to_string(v)); }

// print: same channel, no trailing newline. Used by REPL prompts.
let _omg_print_raw = (s) => { process.stdout.write(s); };
function omg_print(v) {
    if (typeof v !== 'string') {
        omg_panic('TypeError', 'print() expects a string (emit writes any value)');
    }
    _omg_print_raw(v);
    return null;
}

// In Node the output goes straight to the system. The streams of Node say that a disk is
// full when no `try` is there any more, and process.exit throws away what a pipe has not
// taken yet. Only a terminal has the stream: it is never full, and on Windows it takes
// letters in a way of its own.
let _omg_out = null;                    // writes a Buffer, whole
if (typeof process !== 'undefined' && typeof require !== 'undefined') {
    try {
        const fs = require('fs');
        if (!require('tty').isatty(1)) _omg_out = (data) => _omg_write_out(fs, data);
    } catch (_e) { /* another engine */ }
    if (_omg_out) {
        _omg_write = (s) => { _omg_out(Buffer.from(s + '\n', 'utf8')); };
        _omg_print_raw = (s) => { _omg_out(Buffer.from(s, 'utf8')); };
    }
    for (const stream of _omg_out ? [process.stderr] : [process.stdout, process.stderr]) {
        const handle = stream && stream._handle;
        if (handle && typeof handle.setBlocking === 'function') handle.setBlocking(true);
    }
}

function _omg_write_out(fs, data) {
    let at = 0;
    while (at < data.length) {
        try {
            at += fs.writeSync(1, data, at);
        } catch (e) {
            if (e.code === 'EAGAIN') {
                // Somebody has told the pipe not to wait: a millisecond, then again.
                Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 1);
                continue;
            }
            if (_omg_parts[e.code] === 'Full') _omg_refused('FileError', 'cannot write the output', e);
            // Nobody reads it any longer. That ends other programs with a signal, which Node does not get.
            if (e.code === 'EPIPE' || e.code === 'EOF') process.exit(process.platform === 'win32' ? 1 : 141);
            return;                     // no output at all is no error, as in every back end
        }
    }
}

// === Stack helper for compound emit ========================================
// (Used by the generated code to manage operand stacks; no-op here
// since we just give programs direct access to a JS array.)

// === Arithmetic ============================================================

//
// The first lines of these are for two Ints, which is nearly always what
// they get; an engine puts so little into the code that calls it. Where the
// Number that comes out is within _OMG_SAFE, it is exact.

function omg_add(a, b) {
    if (typeof a === 'number' && typeof b === 'number') {
        const r = a + b;
        if (r <= _OMG_SAFE && r >= -_OMG_SAFE) return r;
    } else if (a instanceof OmgFloat && b instanceof OmgFloat) {
        return new OmgFloat(a.v + b.v);
    }
    return _omg_add_others(a, b);
}

function _omg_add_others(a, b) {
    if (typeof a === 'string' || typeof b === 'string') {
        return omg_to_string(a) + omg_to_string(b);
    }
    if (Array.isArray(a) && Array.isArray(b)) {
        return a.concat(b);
    }
    if (a instanceof OmgBytes) {
        if (b instanceof OmgBytes) {
            const out = new Uint8Array(a.n + b.n);
            out.set(a.a.subarray(0, a.n));
            out.set(b.a.subarray(0, b.n), a.n);
            return new OmgBytes(out, a.n + b.n);
        }
        // a byte list and a list joined, either way round: a list
        if (Array.isArray(b)) return omg_bytes_to_list(a).concat(b);
    } else if (b instanceof OmgBytes && Array.isArray(a)) {
        return a.concat(omg_bytes_to_list(b));
    }
    if (a instanceof OmgFloat || b instanceof OmgFloat) {
        return new OmgFloat(omg_as_float(a) + omg_as_float(b));
    }
    return omg_check_i64(BigInt(omg_as_int(a)) + BigInt(omg_as_int(b)), 'addition');
}

function omg_sub(a, b) {
    if (typeof a === 'number' && typeof b === 'number') {
        const r = a - b;
        if (r <= _OMG_SAFE && r >= -_OMG_SAFE) return r;
    } else if (a instanceof OmgFloat && b instanceof OmgFloat) {
        return new OmgFloat(a.v - b.v);
    }
    return _omg_sub_others(a, b);
}

function _omg_sub_others(a, b) {
    if (a instanceof OmgFloat || b instanceof OmgFloat) {
        return new OmgFloat(omg_as_float(a) - omg_as_float(b));
    }
    return omg_check_i64(BigInt(omg_as_int(a)) - BigInt(omg_as_int(b)), 'subtraction');
}

function omg_mul(a, b) {
    if (typeof a === 'number' && typeof b === 'number') {
        const r = a * b;
        if (r <= _OMG_SAFE && r >= -_OMG_SAFE) return r + 0;       // -0 is 0
    } else if (a instanceof OmgFloat && b instanceof OmgFloat) {
        return new OmgFloat(a.v * b.v);
    }
    return _omg_mul_others(a, b);
}

function _omg_mul_others(a, b) {
    if (a instanceof OmgFloat || b instanceof OmgFloat) {
        return new OmgFloat(omg_as_float(a) * omg_as_float(b));
    }
    return omg_check_i64(BigInt(omg_as_int(a)) * BigInt(omg_as_int(b)), 'multiplication');
}

function _omg_by_zero() { omg_panic('ZeroDivisionError', 'integer division or modulo by zero'); }

// `/`: true division, always a Float. `//` (omg_floor_div) is the one for
// whole numbers.
function omg_div(a, b) {
    // Both operands have to be numbers before a zero counts.
    const ad = omg_as_float(a), bd = omg_as_float(b);
    return new OmgFloat(omg_raw_div(ad, bd));
}

// The largest whole Float not above the true quotient. The rounded one
// has the same, unless it is whole itself: then the true one may be just
// below, which only the remainder tells. From 2^53 on every Float is
// whole, and the nearest one is the answer. With exactly half of b left,
// the quotient was rounded to the even neighbour, up if b goes an odd
// number of times.
function _omg_f64_floor_div(a, b) {
    const d = a / b, f = Math.floor(d);
    if (d !== f || Math.abs(d) >= 9007199254740992) return f;
    const x = Math.abs(a), y = Math.abs(b), r = x % y;
    if (r === 0) return d;
    let more = r + r > y || (r + r === y && x % (y + y) >= y);
    if ((a < 0) !== (b < 0)) more = !more;
    return more ? d - 1 : d;
}

function omg_floor_div(a, b) {
    // Below 2^51 the rounded quotient is not above a whole number that the
    // true one is below.
    if (typeof a === 'number' && typeof b === 'number' && b !== 0 && a < 2251799813685248 && a > -2251799813685248) {
        return Math.floor(a / b) + 0;                              // -0 is 0
    }
    return _omg_floor_div_others(a, b);
}

function _omg_floor_div_others(a, b) {
    if (a instanceof OmgFloat || b instanceof OmgFloat) {
        const ad = omg_as_float(a), bd = omg_as_float(b);
        if (bd === 0) _omg_by_zero();
        return new OmgFloat(_omg_f64_floor_div(ad, bd));
    }
    const x = BigInt(omg_as_int(a)), y = BigInt(omg_as_int(b));
    if (y === 0n) _omg_by_zero();
    let q = x / y;
    if ((x % y !== 0n) && ((x < 0n) !== (y < 0n))) q -= 1n;
    return omg_check_i64(q, 'division');
}

function omg_mod(a, b) {
    if (typeof a === 'number' && typeof b === 'number' && b !== 0) {
        const r = a % b;
        return r === 0 ? 0 : (r < 0) !== (b < 0) ? r + b : r;
    }
    return _omg_mod_others(a, b);
}

function _omg_mod_others(a, b) {
    if (a instanceof OmgFloat || b instanceof OmgFloat) {
        const ad = omg_as_float(a), bd = omg_as_float(b);
        if (bd === 0) _omg_by_zero();
        // The remainder with the sign of the divisor. A zero is 0.0.
        const r = ad % bd;
        return new OmgFloat(r === 0 ? 0 : (r < 0) !== (bd < 0) ? r + bd : r);
    }
    const x = BigInt(omg_as_int(a)), y = BigInt(omg_as_int(b));
    if (y === 0n) _omg_by_zero();
    let r = x % y;
    if (r !== 0n && ((r < 0n) !== (y < 0n))) r += y;
    return omg_int_of(r);
}

function omg_neg(a) {
    if (typeof a === 'number') return 0 - a;
    if (a instanceof OmgFloat) return new OmgFloat(-a.v);
    return omg_check_i64(-BigInt(omg_as_int(a)), 'negation');
}

// === Comparisons ===========================================================

function omg_values_equal(a, b) {
    // Numbers are equal by their exact value, an Int and a Float as well.
    if (a instanceof OmgFloat) a = a.v;
    if (b instanceof OmgFloat) b = b.v;
    if (omg_is_int(a) && omg_is_int(b)) return a == b;
    if (a instanceof OmgBytes || b instanceof OmgBytes) {
        // A byte list equals a byte list, or a list, that holds the
        // same numbers.
        if (a instanceof OmgBytes && b instanceof OmgBytes) {
            if (a.n !== b.n) return false;
            for (let i = 0; i < a.n; i++) {
                if (a.a[i] !== b.a[i]) return false;
            }
            return true;
        }
        const y = (a instanceof OmgBytes) ? a : b;
        const l = (a instanceof OmgBytes) ? b : a;
        if (!Array.isArray(l) || l.length !== y.n) return false;
        for (let i = 0; i < y.n; i++) {
            if (!omg_values_equal(y.a[i], l[i])) return false;
        }
        return true;
    }
    if (typeof a !== typeof b && !(Array.isArray(a) && Array.isArray(b)) && !(a instanceof Map && b instanceof Map)) {
        return false;
    }
    if (a === b) return true;
    if (Array.isArray(a) && Array.isArray(b)) {
        if (a.length !== b.length) return false;
        for (let i = 0; i < a.length; i++) {
            if (!omg_values_equal(a[i], b[i])) return false;
        }
        return true;
    }
    if (a instanceof Map && b instanceof Map) {
        if (a.size !== b.size) return false;
        for (const [k, v] of a) {
            if (!b.has(k)) return false;
            if (!omg_values_equal(v, b.get(k))) return false;
        }
        return true;
    }
    // The same method of equal objects.
    return a instanceof OmgProc && b instanceof OmgProc && a.method !== null &&
        a.method === b.method && omg_values_equal(a.self, b.self);
}

function omg_eq(a, b) {
    if (typeof a === 'number' && typeof b === 'number') return a === b;
    if (typeof a === 'string' && typeof b === 'string') return a === b;
    return omg_values_equal(a, b);
}
function omg_ne(a, b) { return !omg_eq(a, b); }

function omg_compare(x, y) {
    if (typeof x === 'string' && typeof y === 'string') return _omg_str_cmp(x, y);
    const a = x instanceof OmgFloat ? x.v : x;
    const b = y instanceof OmgFloat ? y.v : y;
    if (omg_is_int(a) && omg_is_int(b)) return a < b ? -1 : a > b ? 1 : a == b ? 0 : NaN;
    // `a < b < c` compares what `a < b` gives with `c`.
    const chain = typeof x === 'boolean' && omg_is_int(b) ? ': a < b < c is written a < b and b < c' : '';
    omg_panic('TypeError', _omg_a_kind(x) + ' and ' + _omg_a_kind(y) + ' have no order' + chain);
}

function omg_lt(a, b) {
    if (typeof a === 'number' && typeof b === 'number') return a < b;
    if (a instanceof OmgFloat && b instanceof OmgFloat) return a.v < b.v;
    return omg_compare(a, b) < 0;
}
function omg_le(a, b) {
    if (typeof a === 'number' && typeof b === 'number') return a <= b;
    if (a instanceof OmgFloat && b instanceof OmgFloat) return a.v <= b.v;
    return omg_compare(a, b) <= 0;
}
function omg_gt(a, b) {
    if (typeof a === 'number' && typeof b === 'number') return a > b;
    if (a instanceof OmgFloat && b instanceof OmgFloat) return a.v > b.v;
    return omg_compare(a, b) > 0;
}
function omg_ge(a, b) {
    if (typeof a === 'number' && typeof b === 'number') return a >= b;
    if (a instanceof OmgFloat && b instanceof OmgFloat) return a.v >= b.v;
    return omg_compare(a, b) >= 0;
}

// === Floats as Numbers ======================================================
//
// Generated code keeps a Float that it knows to be one as a Number. These take
// and give such.

function omg_raw_div(a, b) {
    if (b === 0) _omg_by_zero();
    return a / b;
}
function omg_raw_sqrt(x) {
    if (x < 0) omg_panic('ValueError', 'sqrt() of a negative number');
    return Math.sqrt(x);
}
function omg_raw_log(x) {
    if (x <= 0) omg_panic('ValueError', 'log() requires a positive number');
    return Math.log(x);
}
function omg_raw_pow(x, y) {
    if (x === 0 && y < 0) omg_panic('ZeroDivisionError', '0 to a power below 0');
    if (x < 0 && Number.isFinite(x) && Number.isFinite(y) && y !== Math.floor(y)) {
        omg_panic('ValueError', 'a number below 0 to a power that is not whole');
    }
    /* C's pow() gives 1 here, JavaScript's gives NaN. */
    return x === 1 || (x === -1 && Math.abs(y) === Infinity) ? 1 : Math.pow(x, y);
}
function omg_raw_int(x) {
    if (!Number.isFinite(x)) omg_panic('ValueError', 'cannot convert non-finite float to int: ' + x);
    return _omg_whole(Math.trunc(x), 'float');
}
function omg_raw_floor(x) { return _omg_whole(Math.floor(x), 'floor() result'); }
function omg_raw_ceil(x) { return _omg_whole(Math.ceil(x), 'ceil() result'); }
function omg_raw_round(x) {
    // Ties go to the even neighbour. A tie is a fractional part of exactly one
    // half; Math.round sends each of them towards +infinity.
    if (!Number.isFinite(x)) omg_panic('ValueError', 'round() of a non-finite float: ' + x);
    const t = Math.trunc(x);
    return _omg_whole(Math.abs(x - t) !== 0.5 ? Math.round(x) : t % 2 === 0 ? t : t + Math.sign(x), 'round() result');
}

// What a `switch` among whole numbers works with: a Float is equal to an Int of
// the same value.
function omg_case(v) {
    if (typeof v === 'number' || !(v instanceof OmgFloat)) return v;
    return Number.isInteger(v.v) ? omg_int_of(BigInt(v.v)) : v;
}

// === Bitwise ===============================================================
//
// The operators of JavaScript take the low 32 bits of a Number. An Int up to
// _OMG_SAFE is two of those: what is above is Math.floor(v / 2^32), with the
// sign, and v itself is cut to what is below.

const _OMG_2_32 = 4294967296;

// The operands of `op` as BigInts.
function _omg_big_operand(v, op) {
    if (v instanceof OmgFloat) omg_panic('TypeError', "operator '" + op + "' is not defined for floats");
    return BigInt(omg_as_int(v));
}

function _omg_joined(high, low) {
    const r = high * _OMG_2_32 + (low >>> 0);
    return r >= -_OMG_SAFE ? r : BigInt(r);                        // it can be -(2^53)
}

function omg_band(a, b) {
    if (typeof a === 'number' && typeof b === 'number') {
        if ((a | 0) === a && (b | 0) === b) return a & b;
        if ((a >>> 0) === a && (b >>> 0) === b) return (a & b) >>> 0;
        return _omg_joined(Math.floor(a / _OMG_2_32) & Math.floor(b / _OMG_2_32), a & b);
    }
    return omg_int_of(_omg_big_operand(a, '&') & _omg_big_operand(b, '&'));
}
function omg_bor(a, b) {
    if (typeof a === 'number' && typeof b === 'number') {
        if ((a | 0) === a && (b | 0) === b) return a | b;
        if ((a >>> 0) === a && (b >>> 0) === b) return (a | b) >>> 0;
        return _omg_joined(Math.floor(a / _OMG_2_32) | Math.floor(b / _OMG_2_32), a | b);
    }
    return omg_int_of(_omg_big_operand(a, '|') | _omg_big_operand(b, '|'));
}
function omg_bxor(a, b) {
    if (typeof a === 'number' && typeof b === 'number') {
        if ((a | 0) === a && (b | 0) === b) return a ^ b;
        if ((a >>> 0) === a && (b >>> 0) === b) return (a ^ b) >>> 0;
        return _omg_joined(Math.floor(a / _OMG_2_32) ^ Math.floor(b / _OMG_2_32), a ^ b);
    }
    return omg_int_of(_omg_big_operand(a, '^') ^ _omg_big_operand(b, '^'));
}
function omg_bnot(a) {
    if (typeof a === 'number' && a !== _OMG_SAFE) return -1 - a;
    return omg_int_of(~_omg_big_operand(a, '~'));
}

function _omg_shift_count(b, op) {
    if (b instanceof OmgFloat) omg_panic('TypeError', "operator '" + op + "' is not defined for floats");
    const n = omg_as_int(b);
    if (n < 0 || n >= 64) omg_panic('ValueError', 'shift count out of range: ' + n);
    return n;
}

// 2^n for the shifts that can stay Numbers.
const _omg_powers = [];
for (let i = 0; i < 53; i++) _omg_powers.push(2 ** i);

function omg_shl(a, b) {
    if (typeof a === 'number' && b >= 0 && b < 53 && typeof b === 'number') {
        const r = a * _omg_powers[b];
        if (r <= _OMG_SAFE && r >= -_OMG_SAFE) return r;
    }
    const big = _omg_big_operand(a, '<<'), n = _omg_shift_count(b, '<<');
    return omg_int_of(BigInt.asIntN(64, big << BigInt(n)));
}
function omg_shr(a, b) {
    if (typeof a === 'number' && b >= 0 && b < 64 && typeof b === 'number') {
        if (b < 32 && (a | 0) === a) return a >> b;
        return b < 53 ? Math.floor(a / _omg_powers[b]) : a < 0 ? -1 : 0;
    }
    const big = _omg_big_operand(a, '>>'), n = _omg_shift_count(b, '>>');
    return omg_int_of(big >> BigInt(n));
}

// The low 32 bits of an Int as JavaScript's own operators give them, and of
// what an operator gives for two. `(a * b + c) & 0xffffffff` and the like are
// written with these (see low_bits in native-js.omg), so that numbers that are
// too large for a Number on the way need no BigInt. Math.imul has the low 32
// bits of any product; the product itself, rounded, says whether 64 bits
// were enough for it.
const _OMG_SURE = 9.2e18;

function omg_low(a) {
    return typeof a === 'number' ? a | 0 : Number(BigInt.asIntN(32, _omg_big_operand(a, '&')));
}
// `taken` is the place of the operator that takes the bits: what is no Int is wrong there.
function _omg_low_of(r, taken) {
    if (typeof r === 'number') return r | 0;
    const before = omg_place;
    omg_place = taken;
    const low = omg_low(r);
    omg_place = before;
    return low;
}
function omg_low_add(a, b, taken) {
    if (typeof a === 'number' && typeof b === 'number') return (a | 0) + (b | 0) | 0;
    return _omg_low_of(omg_add(a, b), taken);
}
function omg_low_sub(a, b, taken) {
    if (typeof a === 'number' && typeof b === 'number') return (a | 0) - (b | 0) | 0;
    return _omg_low_of(omg_sub(a, b), taken);
}
function omg_low_mul(a, b, taken) {
    if (typeof a === 'number' && typeof b === 'number') {
        const r = a * b;
        if (r < _OMG_SURE && r > -_OMG_SURE) return Math.imul(a, b);
    }
    return _omg_low_of(omg_mul(a, b), taken);
}
// a * b + X: the place of the addition is `place`. The order is that of the arguments of
// omg_low_mul with one more behind it.
function omg_low_mul_add(a, b, place, c, taken) {
    if (typeof a === 'number' && typeof b === 'number' && typeof c === 'number') {
        const r = a * b;
        if (r < _OMG_SURE && r > -_OMG_SURE) return Math.imul(a, b) + (c | 0) | 0;
    }
    const before = omg_place, r = omg_mul(a, b);
    omg_place = place;
    const sum = omg_add(r, c);
    omg_place = before;
    return _omg_low_of(sum, taken);
}
function omg_low_shl(a, b, taken) {
    if (typeof a === 'number' && b >= 0 && b < 32 && typeof b === 'number') return a << b;
    return _omg_low_of(omg_shl(a, b), taken);
}
function omg_low_shr(a, b, taken) {
    if (typeof a === 'number' && b >= 0 && b < 32 && typeof b === 'number') {
        if ((a | 0) === a) return a >> b;
        if ((a >>> 0) === a) return a >>> b | 0;
    }
    return _omg_low_of(omg_shr(a, b), taken);
}

// === Indexing / slicing ====================================================

function _norm_idx(i, n, what) {
    let r = Number(i);
    if (r < 0) r += n;
    if (r < 0 || r >= n) {
        omg_panic('IndexError', 'index ' + i + ' out of range for length ' + n);
    }
    return r;
}

function omg_index(base, idx) {
    if (typeof idx === 'number') {
        if (Array.isArray(base)) {
            const i = idx < 0 ? idx + base.length : idx;
            if (i >= 0 && i < base.length) return base[i];
        } else if (base instanceof OmgBytes) {
            const i = idx < 0 ? idx + base.n : idx;
            if (i >= 0 && i < base.n) return base.a[i];
        }
    }
    return _omg_index_others(base, idx);
}

function _omg_index_others(base, idx) {
    if (typeof base === 'string') {
        if (!omg_is_int(idx)) _omg_bad_index(base, idx);
        const letters = _omg_letters(base) || base;
        return letters[_norm_idx(idx, letters.length, 'string')];
    }
    if (Array.isArray(base)) {
        if (!omg_is_int(idx)) _omg_bad_index(base, idx);
        const r = _norm_idx(idx, base.length, 'list');
        return base[r];
    }
    if (base instanceof OmgBytes) {
        if (!omg_is_int(idx)) _omg_bad_index(base, idx);
        return base.a[_norm_idx(idx, base.n, 'list')];
    }
    if (base instanceof Map) {
        if (idx === null) omg_panic('KeyError', 'none is no key');
        const key = (typeof idx === 'string') ? idx : omg_to_string(idx);
        return omg_dict_get(base, key);
    }
    omg_panic('TypeError', _omg_a_kind(base) + ' cannot be indexed');
}

function _omg_bad_index(base, idx) {
    omg_panic('TypeError', _omg_a_kind(base) + ' is indexed with an Int, not with ' + _omg_a_kind(idx));
}

function omg_index_set(base, idx, val) {
    if (typeof idx === 'number') {
        if (Array.isArray(base)) {
            const i = idx < 0 ? idx + base.length : idx;
            if (i >= 0 && i < base.length) {
                base[i] = val;
                return;
            }
        } else if (base instanceof OmgBytes) {
            const i = idx < 0 ? idx + base.n : idx;
            if (i >= 0 && i < base.n && typeof val === 'number' && val >= 0 && val <= 255) {
                base.a[i] = val;
                return;
            }
        }
    }
    _omg_index_set_others(base, idx, val);
}

// The key that a value is in a store. `none` is none.
function _omg_key(d, k) {
    if (k === null && d.__omg_frozen !== true) omg_panic('TypeError', 'none is no key');
    return omg_to_string(k);
}

function _omg_index_set_others(base, idx, val) {
    if (Array.isArray(base)) {
        if (!omg_is_int(idx)) _omg_bad_index(base, idx);
        const r = _norm_idx(idx, base.length, 'list');
        base[r] = val;
        return;
    }
    if (base instanceof OmgBytes) {
        if (!omg_is_int(idx)) _omg_bad_index(base, idx);
        const r = _norm_idx(idx, base.n, 'list');
        base.a[r] = omg_byte_check(val);
        return;
    }
    if (base instanceof Map) {
        const key = (typeof idx === 'string') ? idx : _omg_key(base, idx);
        if (base.__omg_frozen !== undefined || key.charCodeAt(0) === 95) _omg_guard(base, key, val);
        base.set(key, val);
        return;
    }
    omg_panic('TypeError', _omg_a_kind(base) + ' cannot be ' + (typeof base === 'string' ? 'changed' : 'indexed'));
}

// `many` bytes from b[at + first] on as one Int, and an Int into them; `high`:
// the highest byte comes first. That is what a row of reads or stores of single
// bytes becomes. b is a byte list and `at` an Int for certain.
// `places` has two numbers for each byte: where `at + n` is and where the byte is read.
function omg_join(b, at, first, many, high, places) {
    if (typeof at !== 'number' || at < 0 || at + first + many > b.n) {
        let r = 0;
        places = places.split(' ');
        for (let k = 0; k < many; k++) {
            omg_place = Number(places[2 * k]);
            const i = omg_add(at, first + k);
            omg_place = Number(places[2 * k + 1]);
            r = omg_bor(r, omg_shl(omg_index(b, i), 8 * (high ? many - 1 - k : k)));
        }
        return r;
    }
    const a = b.a, i = at + first;
    if (many === 2) return high ? a[i] << 8 | a[i + 1] : a[i] | a[i + 1] << 8;
    if (many === 4) return _omg_4_bytes(a, i, high) >>> 0;
    const upper = _omg_4_bytes(a, high ? i : i + 4, high), lower = _omg_4_bytes(a, high ? i + 4 : i, high) >>> 0;
    if (upper >= -2097152 && upper < 2097152) return _omg_joined(upper, lower);
    return BigInt(upper) << 32n | BigInt(lower);
}
function _omg_4_bytes(a, i, high) {
    return high ? a[i] << 24 | a[i + 1] << 16 | a[i + 2] << 8 | a[i + 3]
        : a[i] | a[i + 1] << 8 | a[i + 2] << 16 | a[i + 3] << 24;
}
function omg_split(b, at, v, first, many, high, places) {
    const inside = typeof at === 'number' && at >= 0 && at + first + many <= b.n;
    if (many === 8 || typeof v !== 'number' || !inside) {
        places = places.split(' ');
        for (let k = 0; k < many; k++) {
            omg_place = Number(places[2 * k]);
            const i = omg_add(at, first + k);
            omg_place = Number(places[2 * k + 1]);
            omg_index_set(b, i, omg_band(omg_shr(v, 8 * (high ? many - 1 - k : k)), 255));
        }
        return;
    }
    for (let k = 0, i = at + first; k < many; k++) b.a[i + k] = v >> 8 * (high ? many - 1 - k : k);
}

function omg_slice(base, start_v, end_v) {
    let chars = null;
    let n;
    if (typeof base === 'string') {
        chars = _omg_letters(base);
        n = chars === null ? base.length : chars.length;
    } else if (Array.isArray(base)) {
        n = base.length;
    } else if (base instanceof OmgBytes) {
        n = base.n;
    } else {
        omg_panic('TypeError', 'cannot slice value');
    }

    let start = (start_v === null) ? 0 : Number(omg_want_int(start_v, 'slice bounds must be integers'));
    let end   = (end_v   === null) ? n : Number(omg_want_int(end_v, 'slice bounds must be integers'));
    if (start < 0) start += n;
    if (end   < 0) end   += n;
    if (start < 0) start = 0;
    if (end   < 0) end   = 0;
    if (start > n) start = n;
    if (end   > n) end   = n;
    if (start > end) start = end;
    if (chars !== null) return chars.slice(start, end).join('');
    if (base instanceof OmgBytes) return new OmgBytes(base.a.slice(start, end), end - start);
    return base.slice(start, end);
}

// === Classes ===============================================================
//
// An instance is a Map with its fields and, under "__class__", its class: a
// Map whose "__methods__" has every method by name. A method takes the
// object as its first argument. A field comes before a method of the same
// name.

// The method `name` of an object, or null.
function omg_method_of(d, name) {
    const cls = d.get('__class__');
    if (!(cls instanceof Map)) return null;
    const methods = cls.get('__methods__');
    if (!(methods instanceof Map)) return null;
    const m = methods.get(name);
    return (m instanceof OmgProc) ? m : null;
}

// The method m of the object d as a value.
function omg_bind(d, m) {
    const bound = new OmgProc(m.fn, m.cells, m.name, m.count, m.hidden);
    bound.self = d;
    bound.method = m;
    return bound;
}

// at_no_memory(f): when there is no memory left, the program ends with the text that f()
// gives. Only for the interpreter: it knows where the program is that it runs.
let omg_ask_where = null;
function omg_at_no_memory(f) {
    omg_ask_where = f;
    return null;
}

// method_self(p): the object of a method that was taken from one, or
// none. Only for call_builtin: the VM asks.
function omg_method_self(p) {
    return p instanceof OmgProc ? p.self : null;
}

// d[key] for a string key.
function omg_dict_get(d, key) {
    const v = d.get(key);
    if (v !== undefined || d.has(key)) return v;
    const m = omg_method_of(d, key);
    if (m !== null) return omg_bind(d, m);
    const of = d.get('__class__');
    if (of instanceof Map && typeof of.get('__name__') === 'string') {
        omg_panic('KeyError', of.get('__name__') + " has no field or method '" + key + "'");
    }
    omg_panic('KeyError', "Key '" + key + "' not found");
}

// What `base.name(...)` calls with base as its first argument, or null
// when it is not a method (then the value of the field is called).
function omg_find_method(base, name) {
    return (base instanceof Map && !base.has(name)) ? omg_method_of(base, name) : null;
}

function omg_attr(base, name) {
    if (base instanceof Map) return omg_dict_get(base, name);
    omg_panic('TypeError', _omg_a_kind(base) + " has no field or method '" + name + "'");
}

// Fields with types. A class that has some has a frozen dict `__types__`: name -> a list of
// [kinds, classes, "Dog.legs must be Int"], which a value has to fit all of. For its own fields
// there is `__static_types__`. __omg_gives of a class is the first of them. __omg_frozen of a
// dict is `true`, or the one that whatever is stored into it has to fit.

// Is `up` the class c, or one below it? The class itself counts, not a copy of it.
function _omg_is_below(up, c) {
    for (let steps = 0; up instanceof Map && steps < 100000; up = up.get('__parent__'), steps++) {
        if (up === c) return true;
    }
    return false;
}

// Is the value of this type? The bits of `kinds` are the numbers of type_of(), 256 is a list of
// bytes, 512 what can be called and is no proc.
function _omg_fits(v, kinds, classes) {
    if ((kinds >> omg_type_of(v)) & 1) return true;
    if (v instanceof OmgBytes) return (kinds & 256) !== 0;
    if (!(v instanceof Map)) return false;
    if (kinds & 512 && (omg_has_key(v, '__call__') || v.has('__omg_class__'))) return true;
    // Classes, and for an interface a list with the names that it asks for.
    for (const c of classes) {
        if (c instanceof Map ? _omg_is_below(v.get('__class__'), c) : Array.isArray(c) && c.every(name => omg_has_key(v, name))) return true;
    }
    return false;
}

// What stands where a class has to: false, or an error if it is none.
function _omg_need_class(c) {
    if (!(c instanceof Map) || c.get('__omg_class__') !== true) omg_panic('TypeError', 'is operator right-hand side must be a class');
    return false;
}

// Is v of a type? `classes` is a class, a list, or none. With 1024 in `kinds` this is
// `v is classes`, which needs a class there whatever v is.
function omg__omg_fits(v, kinds, classes) {
    if (Array.isArray(classes)) {
        if (_omg_fits(v, kinds, classes)) return true;
        if (v instanceof Map) for (const c of classes) if (!Array.isArray(c)) _omg_need_class(c);
        return false;
    }
    if (!(kinds & 1024) && _omg_fits(v, kinds, [])) return true;
    if (classes instanceof Map && v instanceof Map && _omg_is_below(v.get('__class__'), classes)) return true;
    return kinds & 1024 || classes !== null ? _omg_need_class(classes) : false;
}

// The text of what this value does not fit, or null.
function _omg_misfit(types, name, v) {
    const tests = types.get(name);
    if (!Array.isArray(tests)) return null;
    for (let i = 0; i < tests.length; i++) {
        const one = tests[i];
        if (!Array.isArray(one) || one.length !== 3 || typeof one[0] !== 'number' || !Array.isArray(one[1]) || typeof one[2] !== 'string') return null;
        if (!_omg_fits(v, one[0], one[1])) return one[2];
    }
    return null;
}

function _omg_misfit_error(what, v) {
    const c = v instanceof Map ? v.get('__class__') : null;
    const name = c instanceof Map ? c.get('__name__') : null;
    omg_panic('TypeError', what + ', not ' + (typeof name === 'string' ? name : _omg_kinds[omg_type_of(v)]));
}

// Who has a Dog goes by the types of its fields. So it cannot become something else.
function _omg_stays_error(d) {
    const name = d.get('__class__').get('__name__');
    omg_panic('TypeError', 'a ' + name + ' stays a ' + name + ', because its fields have types');
}

// Does the class c ask all of its fields that `old` asks? One that extends it does. One that got its
// `__parent__` by hand has types of its own, or none.
function _omg_types_cover(c, old) {
    const types = old.__omg_gives, its = c.get('__types__');
    if (types === its) return true;
    for (const [name, tests] of types) {
        const more = its instanceof Map ? its.get(name) : undefined;
        if (!Array.isArray(tests)) continue;
        if (!Array.isArray(more) || !tests.every((one, k) => more[k] !== undefined && one[0] === more[k][0] && one[2] === more[k][2])) return false;
    }
    return true;
}

// What d has that does not fit the types of its class c: [the text of the type, the value], or null.
function _omg_types_bad(d, c) {
    const types = c.get('__types__');
    if (types instanceof Map) {
        for (const name of types.keys()) {
            const what = d.has(name) ? _omg_misfit(types, name, d.get(name)) : null;
            if (what !== null) return [what, d.get(name)];
        }
    }
    return null;
}

// d was filled without looking at types. Does it fit its class?
function _omg_types_made(d) {
    const c = d.get('__class__');
    if (!(c instanceof Map) || c.__omg_gives === undefined) return true;
    if (_omg_types_bad(d, c) !== null) return false;
    _omg_marks(d, '__class__', c);
    return true;
}

// v is stored in d under a name that means something: what has to fit from here on?
function _omg_marks(d, name, v) {
    if (!(v instanceof Map)) return;
    if (name === '__types__' && v.__omg_frozen === true) d.__omg_gives = v;
    const own = name === '__static_types__' ? v : d.get('__static_types__');
    const c = name === '__class__' ? v : d.get('__class__');
    let tests = c instanceof Map ? c.__omg_gives : undefined;
    if (own instanceof Map && own.__omg_frozen === true) {
        if (tests !== undefined) {
            // A class that is an object of such a class as well.
            const both = new Map(tests);
            for (const [k, more] of own) if (Array.isArray(more)) both.set(k, Array.isArray(both.get(k)) ? both.get(k).concat(more) : more);
            tests = both;
        } else tests = own;
    }
    if (tests !== undefined) d.__omg_frozen = tests;
}

// Who has a Dog goes by the types of its fields: what says so cannot go.
function _omg_may_go(d, name) {
    if (name === '__class__') {
        const c = d.get(name);
        if (c instanceof Map && c.__omg_gives !== undefined) _omg_stays_error(d);
    } else if (name === '__types__' && d.__omg_gives !== undefined || name === '__static_types__' && d.__omg_frozen !== undefined && d.has(name)) {
        omg_panic('TypeError', 'a class keeps the types of its fields');
    }
}

// v goes into d under this name. d is frozen or has types, or the name begins with "_".
function _omg_guard(d, name, v) {
    const tests = d.__omg_frozen;
    if (tests === true) omg_panic('FrozenWriteError', 'Imported modules are read-only');
    if (tests !== undefined) {
        const what = _omg_misfit(tests, name, v);
        if (what !== null) _omg_misfit_error(what, v);
    }
    if (name.charCodeAt(0) !== 95 || name !== '__class__' && name !== '__types__' && name !== '__static_types__') return;
    if (name !== '__class__') {
        _omg_may_go(d, name);
    } else if (tests !== undefined) {
        const c = d.get(name);
        if (c instanceof Map && c.__omg_gives !== undefined && !(_omg_is_below(v, c) && _omg_types_cover(v, c))) _omg_stays_error(d);
    }
    if (name === '__class__' && v instanceof Map && v.__omg_gives !== undefined) {
        // What d has must fit before it is an object of this class.
        const bad = _omg_types_bad(d, v);
        if (bad !== null) _omg_misfit_error(bad[0], bad[1]);
    }
    _omg_marks(d, name, v);
}

function omg_attr_set(base, name, val) {
    if (base instanceof Map) {
        if (base.__omg_frozen !== undefined || name.charCodeAt(0) === 95) _omg_guard(base, name, val);
        base.set(name, val);
        return;
    }
    omg_panic('TypeError', _omg_a_kind(base) + " has no fields: '" + name + "' cannot be set");
}

// === Builtins ==============================================================

function omg_length(v) {
    if (typeof v === 'string') {
        return (_omg_letters(v) || v).length;
    }
    if (Array.isArray(v)) return v.length;
    if (v instanceof Map)  return v.size;
    if (v instanceof OmgBytes) return v.n;
    omg_panic('TypeError', _omg_a_kind(v) + ' has no length and nothing to go through');
}

function omg_chr(n) {
    if (!omg_is_int(n)) {
        omg_panic('TypeError', 'chr() expects an integer');
    }
    if (n < 0 || n > 0x10FFFF || (n >= 0xD800 && n <= 0xDFFF)) {
        omg_panic('ValueError', 'chr() code point out of range: ' + n);
    }
    return String.fromCodePoint(n);
}
function omg_ascii(s) {
    if (typeof s !== 'string' || s.length === 0) {
        omg_panic('TypeError', 'ascii() expects a one-character string');
    }
    const cp = s.codePointAt(0);
    const cpLen = cp > 0xFFFF ? 2 : 1;
    if (s.length !== cpLen) {
        omg_panic('TypeError', 'ascii() expects a one-character string');
    }
    return cp;
}
// A text is the right kind for int() and float(), and not for an operator: what it says is wrong.
function omg_int(v) {
    if (typeof v !== 'string') return omg_as_int(v);
    const n = omg_parse_int(v);
    if (n === null) omg_panic('ValueError', "cannot make an Int of '" + v + "'");
    return n;
}
function omg_float(v) {
    if (v instanceof OmgFloat) return v;
    if (typeof v !== 'string') return new OmgFloat(omg_as_float(v));
    const f = omg_parse_float(v);
    if (f === null) omg_panic('ValueError', "cannot make a Float of '" + v + "'");
    return new OmgFloat(f);
}
function omg_floor(v) {
    if (omg_is_int(v)) return v;
    if (!(v instanceof OmgFloat)) omg_panic('TypeError', 'floor() expects one number');
    return omg_raw_floor(v.v);
}
function omg_ceil(v) {
    if (omg_is_int(v)) return v;
    if (!(v instanceof OmgFloat)) omg_panic('TypeError', 'ceil() expects one number');
    return omg_raw_ceil(v.v);
}
function omg_round(v) {
    if (omg_is_int(v)) return v;
    if (!(v instanceof OmgFloat)) omg_panic('TypeError', 'round() expects one number');
    return omg_raw_round(v.v);
}
function omg_abs(v) {
    if (typeof v === 'number') return Math.abs(v);
    if (typeof v === 'bigint') return omg_check_i64(v < 0 ? -v : v, 'abs');
    if (v instanceof OmgFloat) return new OmgFloat(Math.abs(v.v));
    omg_panic('TypeError', 'abs() expects a number');
}
function omg_sqrt(v) {
    return new OmgFloat(omg_raw_sqrt(omg_as_float(v)));
}
function _omg_pow_step(x, y) {
    const r = Number(x) * Number(y);
    return r <= _OMG_SAFE && r >= -_OMG_SAFE ? r : omg_check_i64(BigInt(x) * BigInt(y), 'pow');
}
function omg_pow(a, b) {
    if (omg_is_int(a) && omg_is_int(b) && b >= 0) {
        if (b === 0 || a === 1) return 1;
        if (a === 0) return 0;
        if (a === -1) return omg_band(b, 1) === 0 ? 1 : -1;
        if (b >= 64) omg_overflow('pow');
        let res = 1, base = a;
        for (let exp = b; ;) {
            if (exp & 1) res = _omg_pow_step(res, base);
            exp >>= 1;
            if (exp === 0) return res;
            base = _omg_pow_step(base, base);
        }
    }
    return new OmgFloat(omg_raw_pow(omg_as_float(a), omg_as_float(b)));
}
function omg_log(v) {
    return new OmgFloat(omg_raw_log(omg_as_float(v)));
}
function omg_sin(v) { return new OmgFloat(Math.sin(omg_as_float(v))); }
function omg_cos(v) { return new OmgFloat(Math.cos(omg_as_float(v))); }
function omg_tan(v) { return new OmgFloat(Math.tan(omg_as_float(v))); }

function omg_hex(n) {
    return omg_want_int(n, 'hex() expects one integer').toString(16);
}
function omg_binary(n, w) {
    const i = omg_want_int(n, 'binary() expects one or two integers');
    if (w === undefined) {
        return i.toString(2);
    }
    // With a width: the two's-complement bits of `n`, truncated to
    // `width` and zero-padded — binary(-1, 8) is "11111111" and
    // binary(300, 8) is "00101100". Values are 64-bit, so widths past
    // 64 only add leading zeros.
    const width = Number(omg_want_int(w, 'binary() expects one or two integers'));
    if (width <= 0) omg_panic('ValueError', 'binary() width must be positive');
    if (width > 4096) omg_panic('ValueError', 'binary() width ' + width + ' is too large (max 4096)');
    return BigInt.asUintN(Math.min(width, 64), BigInt(i)).toString(2).padStart(width, '0');
}

// freeze(d): a copy of the dict that cannot be changed.
function omg_freeze(d) {
    if (!(d instanceof Map)) omg_panic('TypeError', 'freeze() expects a dict');
    const out = new Map(d);
    out.__omg_gives = d.__omg_gives;
    out.__omg_frozen = true;
    return out;
}

function omg_dict_keys(d) {
    if (!(d instanceof Map)) omg_panic('TypeError', 'dict_keys() expects a dict');
    return Array.from(d.keys());
}

// has_key(d, k) -> bool. Non-throwing key probe; the OMG-on-OMG VM's
// lookup hot path used to call `try { d[k] }` per access. The key is
// stringified (matching OMG's d[i] dict-index behaviour for int keys),
// and non-dict containers cleanly return false, so that any value can
// be asked without a try/except around it.
function omg_has_key(d, k) {
    if (!(d instanceof Map) || k === null) return false;
    const key_str = (typeof k === 'string') ? k : omg_to_string(k);
    return d.has(key_str) || omg_method_of(d, key_str) !== null;
}

// What `??` asks before it looks: false when v[k] would be a KeyError of a dict or an
// IndexError. For what cannot be looked into it says true, and looking raises the error.
function omg__omg_has(v, k) {
    if (v instanceof Map) return omg_has_key(v, k);
    if (!omg_is_int(k)) return true;
    let n;
    if (Array.isArray(v)) n = v.length;
    else if (v instanceof OmgBytes) n = v.n;
    else if (typeof v === 'string') n = (_omg_letters(v) || v).length;
    else return true;
    return k < n && k >= -n;
}

function omg_dict_delete(d, k) {
    if (arguments.length !== 2) {
        omg_panic('TypeError', 'dict_delete() expects 2 arguments');
    }
    if (!(d instanceof Map)) {
        omg_panic('TypeError', 'dict_delete() expects a dict');
    }
    if (d.__omg_frozen === true) {
        omg_panic('FrozenWriteError', 'cannot delete from a frozen dict');
    }
    if (k === null) return false;
    const key = (typeof k === 'string') ? k : omg_to_string(k);
    if (d.__omg_frozen !== undefined || d.__omg_gives !== undefined) _omg_may_go(d, key);
    return d.delete(key);
}

// list_repeat(item, count) — pre-allocate a list of `count` copies
// of `item`. Mirrors the Rust runtime's builtin and the C runtime's
// `omg_list_repeat`. Bridges the gap to amortised-doubling buffer
// growth in pure OMG (`xs + [v]` is O(n), so building a 50KB byte
// vector one byte at a time is O(n²); pre-allocating with
// list_repeat + slot-write makes it O(n)).
function omg_list_repeat(item, count) {
    if (!omg_is_int(count)) omg_panic('TypeError', 'list_repeat() count must be an int');
    if (count < 0) omg_panic('ValueError', 'list_repeat() count must be non-negative, got ' + count);
    const out = _omg_ask_room('list_repeat', count, 1 << 27, (n) => new Array(n));
    for (let i = 0; i < out.length; i++) out[i] = item;
    return out;
}

// append(list, item): push onto the end of the list, in place.
function omg_append(list, item) {
    if (list instanceof OmgBytes) {
        omg_bytes_push(list, omg_byte_check(item));
        return null;
    }
    if (!Array.isArray(list)) omg_panic('TypeError', 'append() expects (list, any)');
    list.push(item);
    return null;
}

function omg_list_pop(xs, idx) {
    if (arguments.length !== 1 && arguments.length !== 2) {
        omg_panic('TypeError', 'list_pop() expects 1 or 2 arguments');
    }
    const isBytes = xs instanceof OmgBytes;
    if (!Array.isArray(xs) && !isBytes) {
        omg_panic('TypeError', 'list_pop() expects a list');
    }
    const len = isBytes ? xs.n : xs.length;
    if (arguments.length === 1) {
        if (len === 0) omg_panic('IndexError', 'pop from empty list');
        if (isBytes) {
            omg_bytes_fixed(xs);
            xs.n--;
            return xs.a[xs.n];
        }
        return xs.pop();
    }
    if (!omg_is_int(idx)) {
        omg_panic('TypeError', 'list_pop() index must be int');
    }
    const i = _norm_idx(idx, len, 'list');
    if (isBytes) {
        omg_bytes_fixed(xs);
        const val = xs.a[i];
        if (i < xs.n - 1) xs.a.copyWithin(i, i + 1, xs.n);
        xs.n--;
        return val;
    }
    if (i === len - 1) return xs.pop();
    return xs.splice(i, 1)[0];
}

function omg_list_truncate(xs, n) {
    if (arguments.length !== 2) {
        omg_panic('TypeError', 'list_truncate() expects 2 arguments');
    }
    const isBytes = xs instanceof OmgBytes;
    if (!Array.isArray(xs) && !isBytes) {
        omg_panic('TypeError', 'list_truncate() expects a list');
    }
    if (!omg_is_int(n)) {
        omg_panic('TypeError', 'list_truncate() length must be int');
    }
    if (n < 0) {
        omg_panic('ValueError', 'list_truncate() length must be non-negative, got ' + n);
    }
    const len = isBytes ? xs.n : xs.length;
    if (n < len) {
        if (isBytes) {
            omg_bytes_fixed(xs);
            xs.n = Number(n);
        } else {
            xs.length = Number(n);
        }
    }
    return null;
}

function omg_str_find(s, sub, start) {
    if (arguments.length !== 2 && arguments.length !== 3) {
        omg_panic('TypeError', 'str_find() expects 2 or 3 arguments');
    }
    if (typeof s !== 'string' || typeof sub !== 'string') {
        omg_panic('TypeError', 'str_find() expects strings');
    }
    let st = 0;
    if (arguments.length === 3) {
        if (!omg_is_int(start)) {
            omg_panic('TypeError', 'str_find() start index must be int');
        }
        st = Number(start);
    }
    if (_omg_letters(s) === null && _omg_letters(sub) === null) {
        const n = s.length;
        if (st < 0) st = Math.max(n + st, 0);
        if (st > n) return -1;
        return sub.length === 0 ? st : s.indexOf(sub, st);
    }
    let cpLen = 0;
    for (let i = 0; i < s.length; i++) {
        const cu = s.charCodeAt(i);
        if (cu >= 0xD800 && cu <= 0xDBFF && i + 1 < s.length) {
            const lo = s.charCodeAt(i + 1);
            if (lo >= 0xDC00 && lo <= 0xDFFF) i++;
        }
        cpLen++;
    }
    const n = cpLen;
    if (st < 0) st = Math.max(n + st, 0);
    if (st > n) return -1;
    if (sub.length === 0) return st;
    const target = st;
    let utf16Start = 0;
    let cp = 0;
    while (cp < target && utf16Start < s.length) {
        const cu = s.charCodeAt(utf16Start);
        if (cu >= 0xD800 && cu <= 0xDBFF && utf16Start + 1 < s.length) {
            const lo = s.charCodeAt(utf16Start + 1);
            if (lo >= 0xDC00 && lo <= 0xDFFF) utf16Start++;
        }
        utf16Start++;
        cp++;
    }
    const found = s.indexOf(sub, utf16Start);
    if (found === -1) return -1;
    let delta = 0;
    for (let i = utf16Start; i < found; i++) {
        const cu = s.charCodeAt(i);
        if (cu >= 0xD800 && cu <= 0xDBFF && i + 1 < found) {
            const lo = s.charCodeAt(i + 1);
            if (lo >= 0xDC00 && lo <= 0xDFFF) i++;
        }
        delta++;
    }
    return target + delta;
}

function omg_list_join(parts, sep) {
    if (arguments.length !== 2) {
        omg_panic('TypeError', 'list_join() expects 2 arguments');
    }
    if (!Array.isArray(parts) || typeof sep !== 'string') {
        omg_panic('TypeError', 'list_join() expects (list of strings, string)');
    }
    for (let i = 0; i < parts.length; i++) {
        if (typeof parts[i] !== 'string') {
            omg_panic('TypeError', 'list_join() expects a list of strings');
        }
    }
    return parts.join(sep);
}

function omg_string_bytes(s) {
    if (typeof s !== 'string') omg_panic('TypeError', 'string_bytes() expects a string');
    return omg_bytes_from(new TextEncoder().encode(s));
}
function omg_bytes_to_string(bs) {
    if (bs instanceof OmgBytes) return new TextDecoder('utf-8', { ignoreBOM: true }).decode(bs.a.subarray(0, bs.n));
    if (!Array.isArray(bs)) omg_panic('TypeError', 'bytes_to_string() expects a list of bytes');
    const buf = new Uint8Array(bs.length);
    for (let i = 0; i < bs.length; i++) {
        const b = bs[i];
        if (!omg_is_int(b) || b < 0 || b > 255) omg_panic('TypeError', 'bytes_to_string() expects a list of bytes (0-255)');
        buf[i] = Number(b);
    }
    return new TextDecoder('utf-8', { ignoreBOM: true }).decode(buf);
}

function omg_float_bits(s) {
    if (typeof s !== 'string') omg_panic('TypeError', 'float_bits() expects a string');
    const f = omg_parse_float(s.replace(/^[ \t\n\r]+|[ \t\n\r]+$/g, ''));
    if (f === null) omg_panic('ValueError', "float_bits(): invalid literal '" + s + "'");
    const buf = new ArrayBuffer(8);
    new DataView(buf).setFloat64(0, f, true);
    return omg_int_of(new DataView(buf).getBigInt64(0, true));
}
// Whole numbers that wrap round, as registers do. mul_high: the upper 64 bits of the
// product of both without a sign.
function _omg_wraps(name, a, b) {
    if (!omg_is_int(a) || !omg_is_int(b)) omg_panic('TypeError', name + '() expects two integers');
}
function omg_add_wrap(a, b) {
    if (typeof a === 'number' && typeof b === 'number') return omg_int_of(a + b);
    _omg_wraps('add_wrap', a, b);
    return omg_int_of(BigInt.asIntN(64, BigInt(a) + BigInt(b)));
}
function omg_sub_wrap(a, b) {
    if (typeof a === 'number' && typeof b === 'number') return omg_int_of(a - b);
    _omg_wraps('sub_wrap', a, b);
    return omg_int_of(BigInt.asIntN(64, BigInt(a) - BigInt(b)));
}
function omg_mul_wrap(a, b) {
    if (typeof a === 'number' && typeof b === 'number') {
        const r = a * b;
        if (r <= _OMG_SAFE && r >= -_OMG_SAFE) return r + 0;       // -0 is 0
    }
    _omg_wraps('mul_wrap', a, b);
    return omg_int_of(BigInt.asIntN(64, BigInt(a) * BigInt(b)));
}
function omg_mul_high(a, b) {
    _omg_wraps('mul_high', a, b);
    return omg_int_of(BigInt.asIntN(64, (BigInt.asUintN(64, BigInt(a)) * BigInt.asUintN(64, BigInt(b))) >> 64n));
}

function omg_bits_to_float(i) {
    const bi = omg_want_int(i, 'bits_to_float() expects one integer');
    const buf = new ArrayBuffer(8);
    new DataView(buf).setBigInt64(0, BigInt(bi), true);
    return new OmgFloat(new DataView(buf).getFloat64(0, true));
}

// === Exit / process control ================================================
// In node these have real implementations; in the browser the
// playground overrides them.

let _omg_exit = (code) => { if (typeof process !== 'undefined') process.exit(Number(code)); };
function omg_exit(code) { _omg_exit(omg_as_int(code)); }
function omg_exit_with_error(msg) {
    if (typeof msg !== 'string') msg = omg_to_string(msg);
    if (typeof process !== 'undefined') {
        process.stderr.write(msg + '\n');
        process.exit(1);
    } else {
        throw new OmgError('Exit', msg);
    }
}
function omg_panic_user(msg) { omg_panic('RuntimeError', omg_to_string(msg)); }

// === File I/O (node-only) =================================================
// In a browser context these all panic with a friendly message; the
// playground can override _omg_fs with a virtual FS if it wants
// programs that touch files to work.

let _omg_fs = null;
if (typeof require !== 'undefined') {
    try { _omg_fs = require('fs'); } catch (_e) { _omg_fs = null; }
}

function _need_fs(name) {
    if (!_omg_fs) {
        omg_panic('FileError.Unsupported', name + '() requires file I/O (node-only)');
    }
}

// What the system refuses is an error of a group (FileError, NetError,
// ProcessError or SystemError), and of the part of it that the system's code
// means: the same words as in the other runtimes (ADR 93).
const _omg_parts = {
    ENOENT: 'NotFound', ESRCH: 'NotFound', ENXIO: 'NotFound', ENODEV: 'NotFound', ENOTFOUND: 'NotFound',
    EEXIST: 'Exists',
    EACCES: 'Denied', EPERM: 'Denied', EROFS: 'Denied',
    EISDIR: 'WrongKind', ENOTDIR: 'WrongKind', ELOOP: 'WrongKind', ENOTTY: 'WrongKind', ENOEXEC: 'WrongKind',
    ENOTEMPTY: 'NotEmpty',
    ENOSPC: 'Full', EDQUOT: 'Full', EFBIG: 'Full',
    EBUSY: 'Busy', ETXTBSY: 'Busy', EADDRINUSE: 'Busy',
    EXDEV: 'OtherDisk',
    EMFILE: 'Limit', ENFILE: 'Limit', ENOMEM: 'Limit', EAGAIN: 'Limit', ENOBUFS: 'Limit',
    ECONNREFUSED: 'Refused',
    EPIPE: 'Closed', ECONNRESET: 'Closed', ECONNABORTED: 'Closed', ENOTCONN: 'Closed', ESHUTDOWN: 'Closed',
    ENETUNREACH: 'Unreachable', EHOSTUNREACH: 'Unreachable', ENETDOWN: 'Unreachable', EHOSTDOWN: 'Unreachable', EADDRNOTAVAIL: 'Unreachable',
    ETIMEDOUT: 'Timeout',
    EIO: 'Damaged',
    ENOSYS: 'Unsupported', ENOTSUP: 'Unsupported', EOPNOTSUPP: 'Unsupported', EAFNOSUPPORT: 'Unsupported',
};

function _omg_is_there(path) {
    try { _omg_fs.lstatSync(path); return true; } catch (_e) { return false; }
}

// `e` is what Node threw: "ENOENT: no such file or directory, open '/x'".
function _omg_refused(group, what, e) {
    if (e instanceof OmgError) throw e;
    // A path with a zero byte in it, which no file can have.
    if (group === 'FileError' && e && e.code === 'ERR_INVALID_ARG_VALUE') e = _omg_no('ENOENT', 'no such file or directory');
    // For a name below a file ("notes.txt/one") Linux and macOS say that the
    // file is no folder. Nothing has such a name.
    const below = e && e.code === 'ENOTDIR' && e.path !== undefined &&
        !(_omg_is_there(e.path) && (e.dest === undefined || _omg_is_there(e.dest)));
    const code = (e && e.code) || '', known = Object.prototype.hasOwnProperty.call(_omg_parts, code);
    let said = (e && e.message) || code || 'error';
    if (code && said.startsWith(code + ': ')) said = said.slice(code.length + 2).split(', ')[0];
    else if (code && said.endsWith(' ' + code)) said = code;        // "spawnSync /x ENOENT"
    // Node's numbers are the system's below 0, but its own on Windows.
    if (e && e.errno < 0 && e.errno > -4000) said += ' (os error ' + -e.errno + ')';
    omg_panic(known ? group + '.' + (below ? 'NotFound' : _omg_parts[code]) : group, what + ': ' + said);
}

// An error as Node would have it, for what is noticed here.
function _omg_no(code, text) {
    const e = new Error(text);
    e.code = code;
    return e;
}

// (A page has no `process`.)
const _omg_platform = typeof process !== 'undefined' ? process.platform : 'none';
const _omg_on_windows = _omg_platform === 'win32';
const _omg_separator = _omg_on_windows ? '\\' : '/';

// What a program gives for a path: a text, or [folder, name] for a name in a
// folder that is open. `at` is the path for the calls of the system, and
// `held` whether it is such a name, of which a link is not followed.
function _omg_path_arg(path, expects) {
    if (typeof path === 'string') return { at: path, held: false };
    if (!Array.isArray(path) || path.length !== 2 || !omg_is_int(path[0]) || typeof path[1] !== 'string') {
        omg_panic('TypeError', expects);
    }
    const h = _omg_handles.get(Number(path[0])), name = path[1];
    if (!h || h.folder === undefined) omg_panic('ValueError', '[folder, name]: the first is no open folder');
    if (_omg_names_nothing(name) || name === '..' || name.includes('/') || name.includes(_omg_separator)) {
        omg_panic('ValueError', '[folder, name]: the second is not the name of something in a folder');
    }
    return { at: h.folder + _omg_separator + name, held: true };
}

// What is at a path of that sort, by lstat or stat.
function _omg_look(p, options) {
    return p.held ? _omg_fs.lstatSync(p.at, options) : _omg_fs.statSync(p.at, options);
}

// For calls that would follow a link: an error if there is one.
function _omg_no_link(p, code = 'ELOOP') {
    if (p.held && _omg_fs.lstatSync(p.at).isSymbolicLink()) throw _omg_no(code, 'it is a link');
    return p.at;
}

// open_dir(path): a handle for [folder, name], closed with file_close. Node
// has no calls that start from an open folder. On Linux /proc has a name for
// every open one, which leads to it wherever it is moved. Elsewhere this
// keeps the path, and does not notice when the folder is moved.
function omg_open_dir(path) {
    _need_fs('open_dir');
    const p = _omg_path_arg(path, 'open_dir() expects a path');
    const h = { path: p.at, folder: '', made: undefined };
    try {
        if (!_omg_look(p).isDirectory()) throw _omg_no('ENOTDIR', 'it is not a directory');
        const c = _omg_fs.constants;
        if (_omg_platform === 'linux' && _omg_fs.existsSync('/proc/self/fd')) {
            const O_PATH = 0o10000000;
            h.made = _omg_fs.openSync(p.at, O_PATH | c.O_DIRECTORY | (p.held ? c.O_NOFOLLOW : 0));
            h.folder = '/proc/self/fd/' + h.made;
        } else {
            h.folder = _omg_fs.realpathSync(p.at);
        }
    } catch (e) { _omg_refused('FileError', "cannot open the folder '" + p.at + "'", e); }
    const fd = _omg_next_fd++;
    _omg_handles.set(fd, h);
    return fd;
}

// An empty path names nothing, and neither does one with a zero byte.
function _omg_names_nothing(path) {
    return path === '' || path.includes('\0');
}

function omg_read_file(path) {
    _need_fs('read_file');
    const p = _omg_path_arg(path, 'read_file() expects a file path');
    path = p.at;
    try {
        if (_omg_on_windows) _omg_no_link(p);       // it has no O_NOFOLLOW
        return _omg_fs.readFileSync(path, { encoding: 'utf8', flag: p.held ? _omg_fs.constants.O_NOFOLLOW | 0 : 'r' });
    } catch (e) {
        // A missing or unreadable file raises, as it does on the Rust VM
        // and in the C runtime; this used to return `false`.
        _omg_refused('FileError', "failed to read '" + path + "'", e);
    }
}

function omg_file_exists(path) {
    _need_fs('file_exists');
    const p = _omg_path_arg(path, 'file_exists() expects a path');
    try { _omg_look(p); return true; } catch (_e) { return false; }
}

function omg_is_dir(path) {
    _need_fs('is_dir');
    const p = _omg_path_arg(path, 'is_dir() expects a path');
    try { return _omg_look(p).isDirectory(); } catch (_e) { return false; }
}

function omg_read_dir(path) {
    _need_fs('read_dir');
    const p = _omg_path_arg(path, 'read_dir() expects a directory path');
    try {
        return _omg_fs.readdirSync(_omg_no_link(p)).sort(_omg_str_cmp).filter(n => n !== '.' && n !== '..');
    } catch (e) {
        _omg_refused('FileError', "cannot read directory '" + p.at + "'", e);
    }
}

function omg_make_dir(path) {
    _need_fs('make_dir');
    const p = _omg_path_arg(path, 'make_dir() expects a path');
    if (p.held) {
        let why;
        try { _omg_fs.mkdirSync(p.at); }
        catch (e) { why = e; }                      // it may be there already
        if (!omg_is_dir(path)) _omg_refused('FileError', "cannot create directory '" + path[1] + "'", why);
        return true;
    }
    if (_omg_names_nothing(path)) _omg_refused('FileError', 'cannot create directory', _omg_no('ENOENT', 'no such file or directory'));
    // Not with { recursive: true }: that never ends where nothing can be
    // made, such as in /proc.
    for (let at = 1; at <= path.length; at++) {
        if (at < path.length && path[at] !== '/' && path[at] !== _omg_separator) continue;
        const part = path.slice(0, at);
        try { _omg_fs.mkdirSync(part); }
        catch (e) {                                 // it may be there already
            if (!omg_is_dir(part)) _omg_refused('FileError', "cannot create directory '" + path + "'", e);
        }
    }
    return true;
}

// chmod(path, mode): set a file's permission bits.
function omg_chmod(path, mode) {
    _need_fs('chmod');
    if (!omg_is_int(mode)) omg_panic('TypeError', 'chmod() expects (path, int)');
    const p = _omg_path_arg(path, 'chmod() expects (path, int)');
    try { _omg_fs.chmodSync(_omg_no_link(p, 'ENOTSUP'), Number(mode)); }
    catch (e) { _omg_refused('FileError', "cannot chmod '" + p.at + "'", e); }
    return true;
}

// file_remove(path) takes away a file or a link, whatever that leads to,
// and remove_dir(path) a directory with nothing in it.
function omg_file_remove(path) {
    return _omg_remove(path, 'file_remove', arguments.length, (fs, p) => fs.unlinkSync(p.at));
}

function omg_remove_dir(path) {
    return _omg_remove(path, 'remove_dir', arguments.length, (fs, p) => {
        try { fs.rmdirSync(_omg_no_link(p)); }
        catch (e) {
            // Node says so on Windows of a file as well.
            if (e && e.code === 'ENOENT' && _omg_is_there(p.at)) throw _omg_no('ENOTDIR', 'not a directory');
            throw e;
        }
    });
}

function _omg_remove(path, what, argc, remove) {
    if (argc !== 1) {
        omg_panic('TypeError', what + '() expects 1 argument');
    }
    const p = _omg_path_arg(path, what + '() expects a path'), at = p.at;
    if (_omg_names_nothing(at)) _omg_refused('FileError', 'cannot remove', _omg_no('ENOENT', 'no such file or directory'));
    if (typeof _omg_fs === 'undefined' || !_omg_fs || typeof _omg_fs.unlinkSync !== 'function') {
        omg_panic('FileError.Unsupported', what + '() requires file I/O (node-only)');
    }
    try { remove(_omg_fs, p); }
    catch (e) {
        // Linux says that it is a folder, the others only that it may not be.
        if (e.code === 'EPERM' && what === 'file_remove' && omg_is_dir(path)) e = _omg_no('EISDIR', 'it is a directory');
        _omg_refused('FileError', "cannot remove '" + at + "'", e);
    }
    return null;
}

// What is at a path: "dir", "other" (a link too), or "" for nothing.
function _omg_there(path) {
    try { return _omg_fs.lstatSync(path).isDirectory() ? 'dir' : 'other'; }
    catch (e) { return ''; }
}

// Why nothing could be made at `path`. Windows says no more than that
// something is wrong when it is a place below a file: that is not there.
function _omg_place_why(path, e) {
    if (!_omg_on_windows || e.code !== 'EINVAL') return e;
    const folder = path.replace(/[^\/\\]*$/, '').slice(0, -1);
    return folder && _omg_there(folder) !== 'dir' ? _omg_no('ENOENT', 'no such file or directory') : e;
}

// What has the new name already is replaced, as on other systems: a file by
// a file and an empty folder by a folder. Windows would also put a folder
// where a file is, and no folder where another is.
function _omg_windows_rename(was, path) {
    const what = _omg_there(was);
    if (what === 'dir' && _omg_there(path) === 'other') throw _omg_no('ENOTDIR', 'not a directory');
    try { _omg_fs.renameSync(was, path); }
    catch (e) {
        const there = _omg_there(path);
        if (!what || !['EPERM', 'EACCES', 'EEXIST'].includes(e.code) || !there) throw e;
        if (there !== 'dir') return _omg_windows_replace(was, path, e);
        if (what !== 'dir') throw _omg_no('EISDIR', 'is a directory');
        _omg_fs.rmdirSync(path);
        _omg_fs.renameSync(was, path);
    }
}

// Put a file where there is one that somebody has open, or that may not be
// written. Windows can do that at once, but Node cannot ask for it: so the
// old file gets another name first, and has it back when that was in vain.
function _omg_windows_replace(was, path, why) {
    const aside = path + '.' + process.pid + '-' + Date.now() + '.old';
    try { _omg_fs.renameSync(path, aside); } catch (e) { throw why; }
    try { _omg_fs.renameSync(was, path); }
    catch (e) {
        _omg_fs.renameSync(aside, path);
        throw why;
    }
    _omg_fs.unlinkSync(aside);
}

function omg_file_rename(old_path, new_path) {
    if (arguments.length !== 2) {
        omg_panic('TypeError', 'file_rename() expects 2 arguments');
    }
    old_path = _omg_path_arg(old_path, 'file_rename() expects (old_path, new_path)').at;
    new_path = _omg_path_arg(new_path, 'file_rename() expects (old_path, new_path)').at;
    if (_omg_names_nothing(old_path) || _omg_names_nothing(new_path)) {
        _omg_refused('FileError', 'cannot rename', _omg_no('ENOENT', 'no such file or directory'));
    }
    if (typeof _omg_fs === 'undefined' || !_omg_fs || typeof _omg_fs.renameSync !== 'function') {
        omg_panic('FileError.Unsupported', 'file_rename() requires file I/O (node-only)');
    }
    try { (_omg_on_windows ? _omg_windows_rename : _omg_fs.renameSync)(old_path, new_path); }
    catch (e) { _omg_refused('FileError', "cannot rename '" + old_path + "' to '" + new_path + "'", _omg_place_why(new_path, e)); }
    return null;
}

// Open files and folders by their handles. What is read and written goes
// straight to the system, as it does in the other runtimes.
const _omg_handles = new Map();
let _omg_next_fd = 1;

// file_open(path, mode, permissions): the third says who may do what with
// the file if this makes one, less what umask holds back.
function omg_file_open(path, mode, allowed) {
    _need_fs('file_open');
    if (allowed === undefined) allowed = 0o666;
    if (typeof mode !== 'string' || !omg_is_int(allowed)) {
        omg_panic('TypeError', 'file_open() expects (path: str, mode: str, permissions: int)');
    }
    const p = _omg_path_arg(path, 'file_open() expects (path: str, mode: str, permissions: int)');
    path = p.at;
    if (allowed < 0 || allowed > 0o7777) omg_panic('ValueError', 'file_open: permissions are 0 to 0o7777');
    const perms = Number(allowed);
    const binary = mode.includes('b');
    const given = /^\/dev\/fd\/([0-9]{1,6})$/.exec(path);
    const own = given ? Number(given[1]) : ['/dev/stdin', '/dev/stdout', '/dev/stderr'].indexOf(path);
    if (own >= 0 && mode.startsWith('x')) _omg_refused('FileError', "cannot open '" + path + "'", _omg_no('EEXIST', 'it is there already'));
    if (own >= 0 && ['r', 'rb', 'w', 'wb', 'a', 'ab', 'rb+', 'wb+'].includes(mode)) {
        return _omg_own_stream(own, path, mode, binary);
    }
    const c = _omg_fs.constants;
    const how = {
        'r': c.O_RDONLY, 'rb': c.O_RDONLY, 'rb+': c.O_RDWR,
        'w': c.O_WRONLY | c.O_CREAT | c.O_TRUNC, 'a': c.O_WRONLY | c.O_CREAT | c.O_APPEND,
        'wb+': c.O_RDWR | c.O_CREAT | c.O_TRUNC,
        'x': c.O_WRONLY | c.O_CREAT | c.O_EXCL, 'xb+': c.O_RDWR | c.O_CREAT | c.O_EXCL,
    }[mode === 'wb' || mode === 'ab' || mode === 'xb' ? mode[0] : mode];
    if (typeof how !== 'number') omg_panic('ValueError', 'invalid file mode');
    let made, st;
    try {
        if (_omg_on_windows) {
            // It has no O_NOFOLLOW, and would make the file that a link
            // leads to.
            const there = _omg_fs.lstatSync(path, { throwIfNoEntry: false });
            if (there && mode.startsWith('x')) throw _omg_no('EEXIST', 'it is there already');
            if (there && p.held && there.isSymbolicLink()) throw _omg_no('ELOOP', 'it is a link');
        }
        try { made = _omg_fs.openSync(path, how | (p.held ? c.O_NOFOLLOW | 0 : 0), perms); }
        catch (e) {
            // A hidden file of Windows cannot be made again, only be emptied.
            if (!_omg_on_windows || e.code !== 'EPERM' || !(how & c.O_TRUNC) || _omg_there(path) !== 'other') throw e;
            made = _omg_fs.openSync(path, how & ~(c.O_CREAT | c.O_TRUNC));
            _omg_fs.ftruncateSync(made, 0);
        }
        st = _omg_fs.fstatSync(made);
        if (st.isDirectory()) {
            _omg_fs.closeSync(made);
            throw _omg_no('EISDIR', 'it is a directory');
        }
    } catch (e) {
        _omg_refused('FileError', "cannot open '" + path + "'", e);
    }
    // Node cannot say where a file stands, so the handle has its place in
    // `pos`. A pipe or a device has none that could be given to it.
    const placed = st.isFile() || st.isBlockDevice();
    const fd = _omg_next_fd++;
    _omg_handles.set(fd, { path, mode, binary, made, placed, moves: !st.isFIFO() && !st.isSocket(), pos: 0 });
    return fd;
}

function _omg_is_open(fd) {
    try { _omg_fs.fstatSync(fd); return true; } catch (_e) { return false; }
}

// A stream of the program itself, under the name it has on every
// system; from 3 on one that whoever started the program gave it. It is read from
// where it stands, which Node cannot tell: taken for the start, until somebody
// moves it. What is written goes out at once, after what `emit` wrote.
function _omg_own_stream(own, path, mode, binary) {
    if (!_omg_is_open(own)) {
        _omg_refused('FileError', "cannot open '" + path + "'", _omg_no('ENOENT', 'nobody gave a stream with that number'));
    }
    if (own < 3 && (own === 0) !== mode.startsWith('r')) {
        _omg_refused('FileError', "cannot open '" + path + "'", _omg_no('EBADF', 'it was not opened for that'));
    }
    const h = { path, mode, binary, pos: 0, own, placed: false };
    if (mode.startsWith('r')) {
        h.from = own;
        h.moves = _omg_fs.fstatSync(own).isFile();
    }
    const fd = _omg_next_fd++;
    _omg_handles.set(fd, h);
    return fd;
}

// The open file of a handle.
function _omg_file_of(handle, name) {
    if (!omg_is_int(handle)) omg_panic('TypeError', name + '() expects a file handle');
    const h = _omg_handles.get(Number(handle));
    if (!h || (h.folder !== undefined && name !== 'file_close')) omg_panic('ValueError', 'invalid file handle');
    return h;
}

// The same for what only a file does that was opened for it. The systems
// would refuse it too, each with an error of its own.
function _omg_opened_to(handle, name, write) {
    const h = _omg_file_of(handle, name);
    if (!h.mode.includes('+') && h.mode.startsWith('r') === write) {
        omg_panic('ValueError', name + '(): the file is open to ' + (write ? 'read' : 'write'));
    }
    return h;
}

// file_read(handle) reads everything that remains; file_read(handle,
// max) at most max bytes, fewer only when the file ends first.
function omg_file_read(handle, max) {
    if (!omg_is_int(handle)) omg_panic('TypeError', 'file_read() expects a file handle');
    if (max !== undefined) {
        if (!omg_is_int(max)) omg_panic('TypeError', 'file_read() expects (handle: int, max_bytes: int)');
        if (max < 0) omg_panic('ValueError', 'file_read: max_bytes must be non-negative');
    }
    const h = _omg_opened_to(handle, 'file_read', false);
    const most = max === undefined ? Infinity : Number(max);
    const got = _omg_file_bytes(h, most);
    if (h.binary) return omg_bytes_from(got);
    return got.toString('utf8');
}

// At most `most` bytes from where a file stands, fewer only when it ends.
function _omg_file_bytes(h, most) {
    const parts = [];
    let size = 65536, total = 0;
    while (total < most) {
        let part;
        try { part = _omg_read_piece(h, Math.min(size, most - total), 'file_read'); }
        catch (e) {
            if (total > 0) break;                       // the next call tells of it
            throw e;
        }
        if (part.length === 0) break;
        parts.push(part);
        total += part.length;
        if (part.length === size && size < 8388608) size *= 2;
    }
    return parts.length === 1 ? parts[0] : Buffer.concat(parts, total);
}

// What one read of the system gives, at most `most` bytes. Nothing is the end.
function _omg_read_piece(h, most, name) {
    const part = Buffer.allocUnsafe(most);
    for (;;) {
        let n = 0;
        try { n = _omg_fs.readSync(h.own === undefined ? h.made : h.from, part, 0, most, h.placed ? h.pos : null); }
        catch (e) {
            const code = (e && e.code) || 'error';
            if (code === 'EAGAIN' || code === 'EINTR') {    // somebody made it one that does not wait
                _omg_rest(5);
                continue;
            }
            // The end of a pipe is an error on Windows.
            if (code !== 'EOF') _omg_refused(name === 'tcp_read' ? 'NetError' : 'FileError', name, e);
        }
        h.pos += n;
        return n === most ? part : part.subarray(0, n);
    }
}

// file_size(path) in bytes; file_mtime(path), the time of the last
// write in milliseconds since 1970.
function _omg_stat(path, what) {
    _need_fs(what);
    const p = _omg_path_arg(path, what + '() expects a path');
    try { return _omg_look(p); }
    catch (e) { _omg_refused('FileError', "cannot stat '" + p.at + "'", e); }
}

function omg_file_size(path) {
    return _omg_stat(path, 'file_size').size;
}

function omg_file_mtime(path) {
    return Math.floor(_omg_stat(path, 'file_mtime').mtimeMs);
}

// file_info(path): what is at a path, or null when there is nothing. A
// link is a link; with a true `follow` it is what it leads to.
function omg_file_info(path, follow) {
    _need_fs('file_info');
    if (follow === undefined) follow = false;
    if (typeof follow !== 'boolean') omg_panic('TypeError', 'file_info() expects (path: str, follow: bool)');
    path = _omg_path_arg(path, 'file_info() expects (path: str, follow: bool)').at;
    if (_omg_names_nothing(path)) return null;
    let st;
    const exact = { bigint: true };
    try { st = follow ? _omg_fs.statSync(path, exact) : _omg_fs.lstatSync(path, exact); }
    catch (e) {
        if (e && (e.code === 'ENOENT' || e.code === 'ENOTDIR')) return null;
        _omg_refused('FileError', "cannot stat '" + path + "'", e);
    }
    const out = new Map();
    out.set('kind', st.isFile() ? 'file' : st.isDirectory() ? 'dir' : st.isSymbolicLink() ? 'link' : 'other');
    out.set('size', omg_int_of(st.size));
    out.set('mtime', omg_int_of(st.mtimeMs));
    out.set('mode', Number(st.mode) & 0o7777);
    out.set('uid', omg_int_of(st.uid));
    out.set('gid', omg_int_of(st.gid));
    out.set('links', omg_int_of(st.nlink));
    out.set('dev', omg_int_of(st.dev));
    out.set('inode', omg_int_of(BigInt.asIntN(64, st.ino)));
    out.set('blocks', omg_int_of(st.blocks));
    out.set('atime', omg_int_of(st.atimeMs));
    out.set('ctime', omg_int_of(st.ctimeMs));
    out.set('special', st.isCharacterDevice() ? 'char' : st.isBlockDevice() ? 'block'
        : st.isFIFO() ? 'pipe' : st.isSocket() ? 'socket' : '');
    out.set('rdev', omg_int_of(st.rdev));
    out.set('block_size', omg_int_of(st.blksize));
    return out;
}

// link_target(path): where a symbolic link leads, as it is written there.
function omg_link_target(path) {
    _need_fs('link_target');
    path = _omg_path_arg(path, 'link_target() expects a path string').at;
    try { return _omg_fs.readlinkSync(path); }
    catch (e) {
        if (e.code === 'EINVAL' || e.code === 'UNKNOWN') omg_panic('FileError.WrongKind', "cannot read the link '" + path + "': it is no link");
        _omg_refused('FileError', "cannot read the link '" + path + "'", e);
    }
}

// make_link(target, path): a symbolic link at `path` that leads to
// `target`, which need not exist and is taken from the link's place.
function omg_make_link(target, path) {
    _need_fs('make_link');
    if (typeof target !== 'string') omg_panic('TypeError', 'make_link() expects (target: str, path: str)');
    path = _omg_path_arg(path, 'make_link() expects (target: str, path: str)').at;
    if (_omg_names_nothing(target)) omg_panic('ValueError', 'make_link: a link has to lead somewhere');
    try { _omg_fs.symlinkSync(target, path); }
    catch (e) { _omg_refused('FileError', "cannot make the link '" + path + "'", e); }
    return null;
}

// file_set_mtime(path, ms): when a file was written last, in ms since
// 1970, as file_mtime gives it.
function omg_file_set_mtime(path, ms) {
    _need_fs('file_set_mtime');
    if (!omg_is_int(ms)) omg_panic('TypeError', 'file_set_mtime() expects (path: str, ms: int)');
    const p = _omg_path_arg(path, 'file_set_mtime() expects (path: str, ms: int)');
    // From 1601, where Windows begins to count, to the end of 9999.
    if (ms < -11644473600000 || ms > 253402300799999) {
        omg_panic('ValueError', 'file_set_mtime: that is no time for a file');
    }
    try { _omg_set_times(p.at, p.held, null, ms); }
    catch (e) { _omg_refused('FileError', "cannot set the time of '" + p.at + "'", e); }
    return null;
}

// Set the times of a file, or of the link there; null leaves one of them.
// Node wants seconds with a fraction, cuts it to microseconds, and knows no
// way to leave one alone. It takes a number below zero for the time of day,
// but not a Date.
function _omg_set_times(at, itself, read, written) {
    const st = (itself ? _omg_fs.lstatSync : _omg_fs.statSync)(at, { bigint: true });
    const seconds = (ms, ns) => (ms === null ? ns < 0 : ms < 0) ? new Date(Number(ms === null ? ns / 1000000n : ms))
        : ms === null ? Number(ns) / 1e9 : (Number(ms) + 0.0005) / 1000;
    (itself ? _omg_fs.lutimesSync : _omg_fs.utimesSync)(at, seconds(read, st.atimeNs), seconds(written, st.mtimeNs));
}

// file_set_times(path, read, written, follow): the same with the time of the
// last read; null leaves one as it is.
function omg_file_set_times(path, read, written, follow) {
    _need_fs('file_set_times');
    const expects = 'file_set_times() expects (path: str, read: int or none, written: int or none, follow: bool)';
    if (follow === undefined) follow = true;
    if (typeof follow !== 'boolean') omg_panic('TypeError', expects);
    for (const ms of [read, written]) {
        if (ms === null) continue;
        if (!omg_is_int(ms)) omg_panic('TypeError', expects);
        if (ms < -11644473600000 || ms > 253402300799999) {
            omg_panic('ValueError', 'file_set_times: that is no time for a file');
        }
    }
    const p = _omg_path_arg(path, expects);
    try { _omg_set_times(p.at, p.held || !follow, read, written); }
    catch (e) { _omg_refused('FileError', "cannot set the times of '" + p.at + "'", e); }
    return null;
}

// make_hard_link(old, new): one more name for a file.
function omg_make_hard_link(old, path) {
    _need_fs('make_hard_link');
    const expects = 'make_hard_link() expects (old: str, new: str)';
    const from = _omg_path_arg(old, expects).at;
    const to = _omg_path_arg(path, expects).at;
    try { _omg_fs.linkSync(from, to); }
    catch (e) { _omg_refused('FileError', "make_hard_link: cannot make '" + to + "'", _omg_place_why(to, e)); }
    return null;
}

// Node cannot make a pipe with a name.
function omg_make_fifo(path, allowed) {
    _need_fs('make_fifo');
    if (!omg_is_int(allowed)) omg_panic('TypeError', 'make_fifo() expects (path: str, permissions: int)');
    _omg_path_arg(path, 'make_fifo() expects (path: str, permissions: int)');
    omg_panic('FileError.Unsupported', 'make_fifo is not supported in the JS runtime');
}

// terminal_size(n): [rows, columns] of the terminal that stream n of the
// program is (0 its input, 1 its output, 2 its errors), or null when it
// is something else. Node has no other terminals.
function omg_terminal_size(n) {
    if (typeof n === 'string' || Array.isArray(n) || (omg_is_int(n) && n > 65536)) {
        omg_panic('SystemError.Unsupported', 'terminal_size of another terminal is not supported in the JS runtime');
    }
    if (!omg_is_int(n)) omg_panic('TypeError', 'terminal_size() expects 0, 1 or 2');
    if (n < 0 || n > 2) omg_panic('ValueError', 'terminal_size() expects 0, 1 or 2');
    if (typeof process === 'undefined' || !process.stdout) return null;
    try {
        const tty = require('tty');
        if (!tty.isatty(Number(n))) return null;
        const s = n === 1 ? process.stdout : n === 2 ? process.stderr : new tty.WriteStream(0);
        const [cols, rows] = s.getWindowSize();
        return [rows, cols];
    } catch (_e) { return null; }
}

// disk_space(path): how large the disk is that a path is on, how much of
// it is in use, and how much this user can still write, in bytes; then how
// many files it can hold and can still take, and the size of its blocks.
function omg_disk_space(path) {
    _need_fs('disk_space');
    const p = _omg_path_arg(path, 'disk_space() expects a path string');
    if (!_omg_fs.statfsSync) omg_panic('FileError.Unsupported', 'disk_space needs Node 18.15 or later');
    let at;
    try { at = _omg_fs.statfsSync(_omg_no_link(p), { bigint: true }); }
    catch (e) { _omg_refused('FileError', "cannot tell the space at '" + p.at + "'", e); }
    const unit = at.frsize || at.bsize;
    const out = new Map();
    out.set('total', omg_int_of(at.blocks * unit));
    out.set('used', omg_int_of((at.blocks - at.bfree) * unit));
    out.set('free', omg_int_of(at.bavail * unit));
    out.set('files', omg_int_of(at.files));
    out.set('files_free', omg_int_of(at.ffree));
    out.set('block_size', omg_int_of(unit));
    return out;
}

// system_authorities(): the certificates that the system trusts. JavaScript has no
// way to ask for them.
function omg_system_authorities() {
    omg_panic('SystemError.Unsupported', 'system_authorities: a program in JavaScript cannot ask the system');
}

// user_ids(): the numbers of the user this program runs as and of the
// groups it is in, as the system looks at them when it opens something.
function omg_user_ids() {
    if (typeof process === 'undefined' || !process.geteuid) {
        omg_panic('SystemError.Unsupported', 'user_ids: users have no numbers here');
    }
    const out = new Map();
    out.set('uid', process.geteuid());
    out.set('gid', process.getegid());
    out.set('groups', process.getgroups());
    return out;
}

// file_set_owner(path, uid, gid): whom a file belongs to. -1 leaves the
// user or the group as it is. A link is given away itself, not what it
// points to.
function omg_file_set_owner(path, uid, gid) {
    _need_fs('file_set_owner');
    if (!omg_is_int(uid) || !omg_is_int(gid)) {
        omg_panic('TypeError', 'file_set_owner() expects (path: str, uid: int, gid: int)');
    }
    path = _omg_path_arg(path, 'file_set_owner() expects (path: str, uid: int, gid: int)').at;
    if (uid < -1 || gid < -1 || uid >= 0xFFFFFFFF || gid >= 0xFFFFFFFF) {
        omg_panic('ValueError', 'file_set_owner: there is no such user or group');
    }
    if (_omg_on_windows) omg_panic('FileError.Unsupported', 'file_set_owner: not on Windows');
    try { _omg_fs.lchownSync(path, Number(uid), Number(gid)); }
    catch (e) { _omg_refused('FileError', "cannot set the owner of '" + path + "'", e); }
    return null;
}

// umask(): the permissions that a new file does not get, and
// umask(mask), which sets them and returns the ones before.
function omg_umask(mask) {
    if (mask !== undefined) {
        if (!omg_is_int(mask)) omg_panic('TypeError', 'umask() expects an integer');
        if (mask < 0 || mask > 0o777) omg_panic('ValueError', 'umask: the mask is a number from 0 to 0o777');
    }
    if (typeof process === 'undefined' || !process.umask) return 0;
    if (mask !== undefined) return process.umask(mask);
    const now = process.umask(0);
    process.umask(now);
    return now;
}

function omg_file_write(handle, data) {
    const h = _omg_opened_to(handle, 'file_write', true);
    let chunk;
    if (h.binary) {
        if (data instanceof OmgBytes) {
            chunk = Buffer.from(data.a.slice(0, data.n));
        } else {
            if (!Array.isArray(data)) omg_panic('TypeError', 'file_write() binary handle expects list');
            chunk = Buffer.from(data.map(v => {
                if (typeof v !== 'number' || v < 0 || v > 255) {
                    omg_panic('TypeError', 'file_write() expects bytes 0-255');
                }
                return v;
            }));
        }
    } else {
        if (typeof data !== 'string') omg_panic('TypeError', 'file_write() text handle expects string');
        chunk = Buffer.from(data, 'utf8');
    }
    return _omg_file_put(h, chunk);
}

function _omg_file_put(h, chunk) {
    if (h.own === undefined) {
        _omg_put_bytes(h, chunk);
        return chunk.length;
    }
    if (h.own > 2) _omg_fs.writeSync(h.own, chunk);
    else if (h.own === 1 && _omg_out) _omg_out(chunk);
    else (h.own === 1 ? process.stdout : process.stderr).write(chunk);
    h.pos += chunk.length;
    return chunk.length;
}

// All of `chunk` into a file, where it stands or, when it was opened to
// append, at its end.
function _omg_put_bytes(h, chunk) {
    const adds = h.mode.startsWith('a');
    let at = 0;
    try {
        while (at < chunk.length) {
            const n = _omg_fs.writeSync(h.made, chunk, at, chunk.length - at, h.placed && !adds ? h.pos : null);
            at += n;
            h.pos += n;
        }
        if (adds && h.placed && at > 0) h.pos = _omg_fs.fstatSync(h.made).size;
    } catch (e) { _omg_refused('FileError', 'file_write', e); }
}

// file_sync(handle): wait until the disk has what was written to a file, or
// the names in a folder.
function omg_file_sync(handle) {
    if (!omg_is_int(handle)) omg_panic('TypeError', 'file_sync() expects a handle');
    const h = _omg_handles.get(Number(handle));
    if (!h) omg_panic('ValueError', 'invalid file handle');
    if (h.folder !== undefined && _omg_on_windows) return null;
    try {
        if (h.folder === undefined) {
            _omg_fs.fsyncSync(h.own !== undefined ? h.own : h.made);
        } else {
            const c = _omg_fs.constants;
            const fd = _omg_fs.openSync(h.folder, c.O_RDONLY | c.O_DIRECTORY);
            try { _omg_fs.fsyncSync(fd); }
            finally { _omg_fs.closeSync(fd); }
        }
    } catch (e) { _omg_refused('FileError', 'file_sync', e); }
    return null;
}

function omg_disk_sync() {
    omg_panic('FileError.Unsupported', 'disk_sync is not supported in the JS runtime');
}

// Windows lets a handle that was opened to append do that and nothing else.
// The same file is opened once more there, to cut it.
function _omg_cut(fd, size, h) {
    if (!_omg_on_windows || h.own !== undefined || !h.mode.startsWith('a')) {
        _omg_fs.ftruncateSync(fd, size);
        return;
    }
    const again = _omg_fs.openSync(h.path, 'r+');
    try {
        const [a, b] = [fd, again].map((f) => _omg_fs.fstatSync(f, { bigint: true }));
        if (a.ino !== b.ino || a.dev !== b.dev) throw new Error('another file has its name now');
        _omg_fs.ftruncateSync(again, size);
    } finally { _omg_fs.closeSync(again); }
}

// file_truncate(handle, size): cut a file to that length, or make it that
// long with zeros. Where the handle stands stays the same.
function omg_file_truncate(handle, size) {
    if (!omg_is_int(handle) || !omg_is_int(size)) {
        omg_panic('TypeError', 'file_truncate() expects (handle: int, size: int)');
    }
    if (size < 0) omg_panic('ValueError', 'file_truncate: a file has no negative length');
    const h = _omg_opened_to(handle, 'file_truncate', true);
    try { _omg_cut(h.own !== undefined ? h.own : h.made, Number(size), h); }
    catch (e) { _omg_refused('FileError', 'file_truncate', e); }
    return null;
}

function omg_file_close(handle) {
    const h = _omg_file_of(handle, 'file_close');
    _omg_handles.delete(Number(handle));
    if (h.made !== undefined) {
        try { _omg_fs.closeSync(h.made); }
        catch (e) { if (e.code !== 'EBADF' && e.code !== 'EINTR') _omg_refused('FileError', 'file_close', e); }
    }
    return null;
}

function omg_file_seek(handle, offset) {
    const h = _omg_file_of(handle, 'file_seek');
    if (!omg_is_int(offset)) omg_panic('TypeError', 'file_seek() expects (handle: int, offset: int)');
    const off = Number(offset);
    if (off < 0) omg_panic('ValueError', 'file_seek() expects a non-negative offset');
    if (h.moves === false) _omg_refused('FileError', 'file_seek', _omg_no('ESPIPE', 'a pipe has no place to go to'));
    h.pos = off;
    if (h.from !== undefined) h.placed = true;
    return off;
}

function omg_file_tell(handle) {
    const h = _omg_file_of(handle, 'file_tell');
    if (h.moves === false) _omg_refused('FileError', 'file_tell', _omg_no('ESPIPE', 'a pipe has no place to go to'));
    return h.pos;
}

// === Stdin / process control (node-only) =================================

// What has come from standard input and nobody has asked for yet. It is read in
// pieces, as they come: somebody may be typing it, or another program waits
// for an answer before it sends more.
let _omg_in = null;
const _omg_console = { own: 0, from: 0, placed: false, pos: 0 };

// Is there something of standard input to give?
function _omg_in_fill() {
    if (_omg_in !== null && _omg_in.length > 0) return true;
    if (!_omg_fs) return false;
    try { _omg_in = _omg_read_piece(_omg_console, 65536, 'stdin'); }
    catch (_e) { _omg_in = null; }                              // closed
    return _omg_in !== null && _omg_in.length > 0;
}

function omg_stdin_readline() {
    if (!_omg_in_fill()) return false;
    const parts = [];
    do {
        const end = _omg_in.indexOf(10);
        parts.push(end < 0 ? _omg_in : _omg_in.subarray(0, end));
        _omg_in = end < 0 ? null : _omg_in.subarray(end + 1);
        if (end >= 0) break;
    } while (_omg_in_fill());
    let line = parts.length === 1 ? parts[0] : Buffer.concat(parts);
    if (line.length > 0 && line[line.length - 1] === 13) line = line.subarray(0, line.length - 1);
    return line.toString('utf8');
}

// All that is left of it.
function _omg_in_rest() {
    const parts = [];
    while (_omg_in_fill()) { parts.push(_omg_in); _omg_in = null; }
    return Buffer.concat(parts);
}

function omg_stdin_read() {
    if (!_omg_fs) return '';
    return _omg_in_rest().toString('utf8');
}

function omg_stdin_read_bytes() {
    if (!_omg_fs) return new OmgBytes(new Uint8Array(0), 0);
    return omg_bytes_from(_omg_in_rest());
}

function omg_subprocess(argv) {
    if (typeof require === 'undefined') {
        omg_panic('ProcessError.Unsupported', 'subprocess() requires node');
    }
    const { spawnSync } = require('child_process');
    if (!Array.isArray(argv) || argv.some(a => typeof a !== 'string')) {
        omg_panic('TypeError', 'subprocess() expects a list of strings');
    }
    if (argv.length === 0) omg_panic('ValueError', 'subprocess() needs at least the command');
    if (argv.some(a => a.includes('\0'))) {
        omg_panic('ValueError', 'subprocess(): a zero byte cannot be passed on');
    }
    const cmd = argv[0];
    const args = argv.slice(1);
    const r = spawnSync(cmd, args, { stdio: 'inherit' });
    if (r.error) _omg_refused('ProcessError', "subprocess: cannot exec '" + cmd + "'", r.error);
    return r.status === null ? 128 + (r.signal === 'SIGINT' ? 2 : 1) : r.status;
}

function omg_getpid() {
    return typeof process !== 'undefined' ? process.pid : 0;
}

function omg_executable_path() {
    return typeof process !== 'undefined' ? process.argv[0] : false;
}

function omg_env_get(name) {
    if (arguments.length !== 1) {
        omg_panic('TypeError', 'env_get() expects 1 argument');
    }
    if (typeof name !== 'string') {
        omg_panic('TypeError', 'env_get() expects a string');
    }
    if (name.length === 0 || name.includes('\0') || name.includes('=')) {
        return null;
    }
    if (typeof process !== 'undefined' && process && process.env &&
        Object.prototype.hasOwnProperty.call(process.env, name)) {
        const val = process.env[name];
        if (val !== undefined) return String(val);
    }
    return null;
}

// === call_builtin: dynamic dispatch =======================================
// Used by some advanced features (the OMG-in-OMG interpreter, error
// helpers). Maps name → handler.

const _omg_builtins = {
    chr: omg_chr,
    ascii: omg_ascii,
    int: omg_int,
    float: omg_float,
    floor: omg_floor,
    ceil: omg_ceil,
    round: omg_round,
    abs: omg_abs,
    sqrt: omg_sqrt,
    pow: omg_pow,
    log: omg_log,
    sin: omg_sin,
    cos: omg_cos,
    tan: omg_tan,
    hex: omg_hex,
    binary: omg_binary,
    length: omg_length,
    freeze: omg_freeze,
    dict_keys: omg_dict_keys,
    has_key: omg_has_key,
    _omg_has: omg__omg_has,
    _omg_fits: omg__omg_fits,
    dict_delete: omg_dict_delete,
    list_repeat: omg_list_repeat,
    bytes_repeat: omg_bytes_repeat,
    bytes_shared: omg_bytes_shared,
    shared_make: omg_shared_make,
    shared_open: omg_shared_open,
    shared_remove: omg_shared_remove,
    to_bytes: omg_to_bytes,
    bytes_copy: omg_bytes_copy,
    _omg_digest: omg__omg_digest,
    _omg_cipher: omg__omg_cipher,
    _omg_numbers: omg__omg_numbers,
    append: omg_append,
    list_pop: omg_list_pop,
    list_truncate: omg_list_truncate,
    str_find: omg_str_find,
    bytes_find: omg_bytes_find,
    list_join: omg_list_join,
    chmod: omg_chmod,
    string_bytes: omg_string_bytes,
    bytes_to_string: omg_bytes_to_string,
    float_bits: omg_float_bits,
    bits_to_float: omg_bits_to_float,
    add_wrap: omg_add_wrap,
    sub_wrap: omg_sub_wrap,
    mul_wrap: omg_mul_wrap,
    mul_high: omg_mul_high,
    panic: omg_panic_user,
    raise: omg_panic_user,
    exit: omg_exit,
    exit_with_error: omg_exit_with_error,
    print: omg_print,
    read_file: omg_read_file,
    file_open: omg_file_open,
    file_read: omg_file_read,
    file_size: omg_file_size,
    file_mtime: omg_file_mtime,
    file_info: omg_file_info,
    disk_space: omg_disk_space,
    link_target: omg_link_target,
    make_link: omg_make_link,
    file_set_mtime: omg_file_set_mtime,
    file_set_times: omg_file_set_times,
    file_sync: omg_file_sync,
    disk_sync: omg_disk_sync,
    file_truncate: omg_file_truncate,
    make_hard_link: omg_make_hard_link,
    make_fifo: omg_make_fifo,
    file_set_owner: omg_file_set_owner,
    user_ids: omg_user_ids,
    system_authorities: omg_system_authorities,
    terminal_size: omg_terminal_size,
    terminal_settings: omg_terminal_settings,
    umask: omg_umask,
    file_write: omg_file_write,
    file_close: omg_file_close,
    file_seek: omg_file_seek,
    file_tell: omg_file_tell,
    file_exists: omg_file_exists,
    is_dir: omg_is_dir,
    read_dir: omg_read_dir,
    make_dir: omg_make_dir,
    remove_dir: omg_remove_dir,
    open_dir: omg_open_dir,
    file_remove: omg_file_remove,
    file_rename: omg_file_rename,
    stdin_readline: omg_stdin_readline,
    stdin_read: omg_stdin_read,
    stdin_read_bytes: omg_stdin_read_bytes,
    stdin_read_key: omg_stdin_read_key,
    stdin_set_raw: omg_stdin_set_raw,
    time_ms: omg_time_ms,
    time_zone: omg_time_zone,
    clock_ms: omg_clock_ms,
    time_us: omg_time_us,
    clock_us: omg_clock_us,
    clock_adjust: omg_clock_adjust,
    time_set: omg_time_set,
    sleep_ms: omg_sleep_ms,
    pty_spawn: omg_pty_spawn,
    pty_read: omg_pty_read,
    pty_write: omg_pty_write,
    pty_close: omg_pty_close,
    pty_resize: omg_pty_resize,
    value_to_bytes: omg_value_to_bytes,
    bytes_to_value: omg_bytes_to_value,
    subprocess: omg_subprocess,
    process_start: omg_process_start,
    process_exec: omg_process_exec,
    process_confine: omg_process_confine,
    process_nice: omg_process_nice,
    process_limit: omg_process_limit,
    process_wait: omg_process_wait,
    process_stop: omg_process_stop,
    process_kill: omg_process_kill,
    process_event: omg_process_event,
    process_signal: omg_process_signal,
    signal_action: omg_signal_action,
    signals_seen: omg_signals_seen,
    terminal_group: omg_terminal_group,
    getpid: omg_getpid,
    executable_path: omg_executable_path,
    traceback: omg_traceback,
    env_get: omg_env_get,
    tcp_listen: omg_tcp_listen,
    tcp_accept: omg_tcp_accept,
    tcp_connect: omg_tcp_connect,
    tcp_pair: omg_tcp_pair,
    tcp_read: omg_tcp_read,
    tcp_write: omg_tcp_write,
    tcp_close: omg_tcp_close,
    tcp_nonblocking: omg_tcp_nonblocking,
    tcp_peer: omg_tcp_peer,
    tcp_local: omg_tcp_local,
    tcp_peer_user: omg_tcp_peer_user,
    tcp_poll: omg_tcp_poll,
    udp_open: omg_udp_open,
    udp_send: omg_udp_send,
    udp_recv: omg_udp_recv,
    udp_set: omg_udp_set,
    udp_error: omg_udp_error,
    tcp_finish: omg_tcp_finish,
    dns_lookup: omg_dns_lookup,
    interrupted: omg_interrupted,
    window_open: omg_window_open,
    window_draw: omg_window_draw,
    window_poll: omg_window_poll,
    window_close: omg_window_close,
    window_title: omg_window_title,
    window_cursor: omg_window_cursor,
    clipboard_get: omg_clipboard_get,
    clipboard_set: omg_clipboard_set,
    random_bytes: omg_random_bytes,
    type_of: omg_type_of,
    same: omg_same,
    audio_open: omg_audio_open,
    audio_write: omg_audio_write,
    audio_played: omg_audio_played,
    audio_pause: omg_audio_pause,
    audio_close: omg_audio_close,
    ffi_open: omg_ffi_open,
    ffi_sym: omg_ffi_sym,
    ffi_call: omg_ffi_call,
    ffi_close: omg_ffi_close,
    ffi_alloc: omg_ffi_alloc,
    ffi_free: omg_ffi_free,
    ffi_read: omg_ffi_read,
    ffi_write: omg_ffi_write,
    ffi_callback: omg_ffi_callback,
    ffi_callback_free: omg_ffi_callback_free,
    fork: omg_fork,
    method_self: omg_method_self,
    at_no_memory: omg_at_no_memory,
};

// === Real-time terminal I/O (Node) =======================================
// time_ms is portable. The stdin/raw and sleep_ms primitives only make
// sense in a terminal — browser usage panics instead of silently doing
// nothing. Synchronous sleep in Node is faked with a busy wait on
// Date.now(); fine for short pauses (50-100 ms frame ticks) and avoids
// needing Atomics + SharedArrayBuffer.

// time_zone(): where this machine is, as the variable TZ would say it.
function omg_time_zone() {
    try {
        return new Intl.DateTimeFormat().resolvedOptions().timeZone || 'UTC0';
    } catch (e) {
        return 'UTC0';
    }
}

function omg_time_ms() {
    return Date.now();
}

// time_set(ms): JavaScript has no way to set the clock.
function omg_time_set(ms) {
    if (!omg_is_int(ms)) omg_panic('TypeError', 'time_set() expects milliseconds since 1970');
    if (ms < 0 || ms > 253402300799999) omg_panic('ValueError', 'time_set: the time is from 1970 to the end of 9999');
    omg_panic('SystemError.Unsupported', 'time_set is not supported in the JS runtime');
}

// clock_ms(): milliseconds on a clock that nobody sets, from a moment that
// means nothing.
function omg_clock_ms() {
    return Math.floor(performance.now());
}

// time_us() and clock_us(): the same two in microseconds. The time of day
// moves in steps of a millisecond here.
function omg_time_us() {
    return Date.now() * 1000;
}
function omg_clock_us() {
    return Math.floor(performance.now() * 1000);
}

function omg_clock_adjust(_changes) {
    omg_panic('SystemError.Unsupported', 'clock_adjust is not supported in the JS runtime');
}

function omg_sleep_ms(n) {
    if (!omg_is_int(n)) omg_panic('TypeError', 'sleep_ms() expects an int');
    if (n > 0) _omg_rest(Number(n));
    return null;
}

// Wait so many milliseconds. A page may not stop its main thread; there it turns
// round until the time is over.
function _omg_rest(ms) {
    const end = performance.now() + ms;
    try { Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms); }
    catch (_e) { /* not here */ }
    while (performance.now() < end) { /* the rest of it */ }
}

function omg_stdin_set_raw(on) {
    if (typeof require === 'undefined') {
        omg_panic('SystemError.Unsupported', 'stdin_set_raw is only available under Node');
    }
    if (typeof on !== 'boolean') omg_panic('TypeError', 'stdin_set_raw() expects a bool');
    if (process.stdin.setRawMode) process.stdin.setRawMode(on);
    return null;
}

function omg_stdin_read_key() {
    if (typeof require === 'undefined') {
        omg_panic('SystemError.Unsupported', 'stdin_read_key is only available under Node');
    }
    // Synchronous one-byte read via fs.readSync — readSync returns 0
    // on EOF or no data (when fd is in non-blocking-ish mode after
    // setRawMode); we map that to false.
    const buf = Buffer.alloc(1);
    let n;
    try { n = _omg_fs.readSync(0, buf, 0, 1, null); }
    catch (_e) { return false; }
    if (n !== 1) return false;
    return String.fromCharCode(buf[0]);
}

// === Pty primitives ============================================
// JS / Node has no portable pty story without an external package,
// so we panic rather than fail silently. The browser playground
// never touches these — the editor that uses them is a native-only
// tool.

// Sockets: a JS program cannot wait for the network without giving up
// its turn, and an OMG program is one straight run. These exist so
// that a program which mentions them still translates; calling one is
// an error the program can catch.
function omg_process_start(_argv, _options) {
    omg_panic('ProcessError.Unsupported', 'process_start is not supported in the JS runtime');
}
function omg_shared_make(_count) {
    omg_panic('SystemError.Unsupported', 'shared_make is not supported in the JS runtime');
}

function omg_shared_open(_id) {
    omg_panic('SystemError.Unsupported', 'shared_open is not supported in the JS runtime');
}

function omg_shared_remove(_id) {
    omg_panic('SystemError.Unsupported', 'shared_remove is not supported in the JS runtime');
}

function omg_process_confine() {
    omg_panic('ProcessError.Unsupported', 'process_confine is not supported in the JS runtime');
}

function omg_process_exec(_argv, _options) {
    omg_panic('ProcessError.Unsupported', 'process_exec is not supported in the JS runtime');
}

// process_nice(pid): how much a process gives way to others. Node knows
// nothing of process groups.
function omg_process_nice(pid, nice) {
    if (!omg_is_int(pid) || (nice !== undefined && !omg_is_int(nice))) {
        omg_panic('TypeError', 'process_nice() expects (pid: int, nice: int)');
    }
    if (typeof require === 'undefined') omg_panic('ProcessError.Unsupported', 'process_nice is only available under Node');
    if (pid > 2147483647 || pid < -2147483647 || pid === -1) omg_panic('ProcessError.NotFound', 'process_nice: there is no such process');
    if (pid < 0) omg_panic('ProcessError.Unsupported', 'process_nice of a process group is not supported in the JS runtime');
    try {
        const os = require('os');
        const before = os.getPriority(Number(pid));
        if (nice !== undefined) os.setPriority(Number(pid), nice > 19 ? 19 : nice < -20 ? -20 : nice);
        return before;
    } catch (e) { _omg_refused('ProcessError', 'process_nice', (e && e.info) || e); }
}
function omg_process_limit(_name, _now, _most) {
    omg_panic('ProcessError.Unsupported', 'process_limit is not supported in the JS runtime');
}
function omg_process_wait(_p, _timeout) {
    omg_panic('ProcessError.Unsupported', 'process_wait is not supported in the JS runtime');
}
function omg_process_stop(_p, _force) {
    omg_panic('ProcessError.Unsupported', 'process_stop is not supported in the JS runtime');
}
function omg_process_event(p, timeout) {
    if (!omg_is_int(p) || !omg_is_int(timeout)) {
        omg_panic('TypeError', 'process_event() expects (process: int, timeout_ms: int)');
    }
    omg_panic('ProcessError.Unsupported', 'process_event is not supported in the JS runtime');
}

// The signal of that name, without SIG in front, or of that number as a
// text; the number 0 is none.
function _omg_signal_number(name, what) {
    const known = require('os').constants.signals;
    if (Object.prototype.hasOwnProperty.call(known, 'SIG' + name)) return known['SIG' + name];
    if (/^([0-9]|[1-5][0-9]|6[0-4])$/.test(name)) return Number(name);
    omg_panic('ValueError', what + ': there is no signal ' + name);
}

function _omg_send_signal(pid, sig, what) {
    if (pid === 0 || pid === -1) omg_panic('ValueError', what + ': 0 and -1 are no processes');
    if (pid > 0x7fffffff || pid < -0x7fffffff) return false;
    try { process.kill(Number(pid), sig); }
    catch (e) {
        if (e && e.code === 'ESRCH') return false;
        _omg_refused('ProcessError', what, e);
    }
    return true;
}

// process_kill(pid, force): ask any process to end, or with a true
// `force` end it. Returns whether there was one.
function omg_process_kill(pid, force) {
    if (!omg_is_int(pid)) omg_panic('TypeError', 'process_kill() expects (pid: int, force: bool)');
    if (typeof process === 'undefined' || !process.kill) omg_panic('ProcessError.Unsupported', 'process_kill is not supported here');
    return _omg_send_signal(pid, omg_truthy(force) ? 9 : 15, 'process_kill');
}

// process_signal(pid, name): send any signal to any process.
function omg_process_signal(pid, name) {
    if (!omg_is_int(pid) || typeof name !== 'string') {
        omg_panic('TypeError', 'process_signal() expects (pid: int, signal: str)');
    }
    if (typeof process === 'undefined' || !process.kill) omg_panic('ProcessError.Unsupported', 'process_signal is not supported here');
    return _omg_send_signal(pid, _omg_signal_number(name, 'process_signal'), 'process_signal');
}

// Node hands signals to a program between its turns, and an OMG program is
// one straight run: nothing here can have one ignored or counted.
function omg_signal_action(name, how) {
    if (typeof name !== 'string' || (how !== undefined && typeof how !== 'string')) {
        omg_panic('TypeError', 'signal_action() expects (signal: str, how: str)');
    }
    if (typeof process !== 'undefined' && process.kill) {
        const sig = _omg_signal_number(name, 'signal_action');
        if (sig === 0 || sig > 31) omg_panic('ValueError', 'signal_action: only signals with a name can be treated');
    }
    if (how !== undefined && !['default', 'ignore', 'count'].includes(how)) {
        omg_panic('ValueError', 'signal_action: how is "default", "ignore" or "count"');
    }
    if (how !== undefined && how !== 'default') {
        omg_panic('ProcessError.Unsupported', 'signal_action can change nothing in the JS runtime');
    }
    return 'default';
}

function omg_signals_seen() {
    return [];
}

// terminal_group(): none, as for a program without a terminal.
function omg_terminal_group(group) {
    if (group === undefined) return null;
    if (!omg_is_int(group)) omg_panic('TypeError', 'terminal_group() expects a process group');
    if (group < 0 || group > 0x7fffffff) omg_panic('ValueError', 'terminal_group: there is no such process group');
    return null;
}
function omg_tcp_listen(_host, _port) {
    omg_panic('NetError.Unsupported', 'tcp_listen is not supported in the JS runtime');
}
function omg_tcp_accept(_h) {
    omg_panic('NetError.Unsupported', 'tcp_accept is not supported in the JS runtime');
}
function omg_tcp_pair() {
    omg_panic('NetError.Unsupported', 'tcp_pair is not supported in the JS runtime');
}
function omg_tcp_connect(_host, _port, _ms) {
    omg_panic('NetError.Unsupported', 'tcp_connect is not supported in the JS runtime');
}
// Of an open file: what is there by now, at most `max` bytes. Waits when nothing is.
function omg_tcp_read(handle, max) {
    if (!omg_is_int(handle) || !omg_is_int(max)) omg_panic('TypeError', 'tcp_read() expects (handle: int, max: int)');
    if (max < 0) omg_panic('ValueError', 'tcp_read: max_bytes must be non-negative');
    const h = _omg_handles.get(Number(handle));
    if (h === undefined || h.folder !== undefined) {
        omg_panic('NetError.Unsupported', 'tcp_read is not supported in the JS runtime, except for files');
    }
    _omg_opened_to(handle, 'tcp_read', false);
    return omg_bytes_from(_omg_read_piece(h, Math.min(Number(max), 1048576), 'tcp_read'));
}
// To an open file: all from `offset` on.
function omg_tcp_write(handle, data, offset) {
    if (!omg_is_int(handle) || !(offset === undefined || omg_is_int(offset)) ||
        !(typeof data === 'string' || data instanceof OmgBytes || Array.isArray(data))) {
        omg_panic('TypeError', 'tcp_write() expects (handle: int, data: str | [int], offset: int)');
    }
    const h = _omg_handles.get(Number(handle));
    if (h === undefined || h.folder !== undefined) {
        omg_panic('NetError.Unsupported', 'tcp_write is not supported in the JS runtime, except for files');
    }
    _omg_opened_to(handle, 'tcp_write', true);
    if (Array.isArray(data) && data.some(v => typeof v !== 'number' || v < 0 || v > 255)) {
        omg_panic('TypeError', 'tcp_write() expects a list of bytes (0-255)');
    }
    const b = omg_to_bytes(data);
    const from = offset === undefined ? 0 : Number(offset);
    if (from < 0 || from > b.n) omg_panic('ValueError', 'tcp_write: offset is outside the data');
    return _omg_file_put(h, Buffer.from(b.a.subarray(from, b.n)));
}
function omg_tcp_close(_h) {
    omg_panic('NetError.Unsupported', 'tcp_close is not supported in the JS runtime');
}
function omg_tcp_nonblocking(_h, _on) {
    omg_panic('NetError.Unsupported', 'tcp_nonblocking is not supported in the JS runtime');
}
function omg_tcp_peer_user(_h) {
    omg_panic('NetError.Unsupported', 'tcp_peer_user is not supported in the JS runtime');
}
function omg_tcp_peer(_h) {
    omg_panic('NetError.Unsupported', 'tcp_peer is not supported in the JS runtime');
}
function omg_tcp_local(_h) {
    omg_panic('NetError.Unsupported', 'tcp_local is not supported in the JS runtime');
}
function omg_udp_open(_host, _port) {
    omg_panic('NetError.Unsupported', 'udp_open is not supported in the JS runtime');
}
function omg_udp_send(_h, _data, _host, _port) {
    omg_panic('NetError.Unsupported', 'udp_send is not supported in the JS runtime');
}
function omg_udp_recv(_h, _ms) {
    omg_panic('NetError.Unsupported', 'udp_recv is not supported in the JS runtime');
}
function omg_udp_set(_h, _changes) {
    omg_panic('NetError.Unsupported', 'udp_set is not supported in the JS runtime');
}
function omg_udp_error(_h) {
    omg_panic('NetError.Unsupported', 'udp_error is not supported in the JS runtime');
}
function omg_terminal_settings(which, changes) {
    if (!omg_is_int(which)) _omg_path_arg(which, 'terminal_settings() expects 0, 1, 2, a terminal or the path of one');
    if (changes !== undefined && !omg_is_dict(changes)) {
        omg_panic('TypeError', 'terminal_settings() expects (which, changes: dict)');
    }
    omg_panic('SystemError.Unsupported', 'terminal_settings is not supported in the JS runtime');
}
function omg_tcp_finish(_h) {
    omg_panic('NetError.Unsupported', 'tcp_finish is not supported in the JS runtime');
}
function omg_dns_lookup(_name) {
    omg_panic('NetError.Unsupported', 'dns_lookup is not supported in the JS runtime');
}
function omg_tcp_poll(_reads, _writes, _timeout) {
    omg_panic('NetError.Unsupported', 'tcp_poll is not supported in the JS runtime');
}

// interrupted(): a JS program is never told of Ctrl-C while it runs
// (the signal would be delivered between turns, and there are none),
// so the count stays 0 and Ctrl-C ends the program as it always did.
function omg_interrupted() {
    return 0;
}

// A window is opened by OMG's own native runtime; a program run as
// JavaScript has none, and the calls raise.
function omg_window_open(_title, _w, _h) {
    omg_panic('SystemError.Unsupported', 'window_open is not supported in the JS runtime');
}
function omg_window_draw(_win, _pixels, _w) {
    omg_panic('SystemError.Unsupported', 'window_draw is not supported in the JS runtime');
}
function omg_window_poll(_win) {
    omg_panic('SystemError.Unsupported', 'window_poll is not supported in the JS runtime');
}
function omg_window_close(_win) {
    omg_panic('SystemError.Unsupported', 'window_close is not supported in the JS runtime');
}
function omg_window_title(_win, _title) {
    omg_panic('SystemError.Unsupported', 'window_title is not supported in the JS runtime');
}
function omg_window_cursor(_win, _shape) {
    omg_panic('SystemError.Unsupported', 'window_cursor is not supported in the JS runtime');
}
function omg_clipboard_get(_win) {
    omg_panic('SystemError.Unsupported', 'clipboard_get is not supported in the JS runtime');
}
function omg_clipboard_set(_win, _text) {
    omg_panic('SystemError.Unsupported', 'clipboard_set is not supported in the JS runtime');
}

// type_of(v): what kind of value v is: 0 none, 1 bool, 2 int,
// 3 float, 4 string, 5 list (a byte list too), 6 dict, 7 proc.
function omg_type_of(v) {
    if (v === null || v === undefined) return 0;
    switch (typeof v) {
        case 'boolean': return 1;
        case 'number': case 'bigint': return 2;
        case 'string': return 4;
    }
    if (v instanceof OmgFloat) return 3;
    if (Array.isArray(v) || v instanceof OmgBytes) return 5;
    if (v instanceof Map) return 6;
    return 7;
}

// Are a and b one and the same list, dict or proc, and not only equal? What
// nobody can change is the same when it is of the same kind and equal.
function omg_same(a, b) {
    const kind = omg_type_of(a);
    if (kind !== omg_type_of(b)) return false;
    if (kind < 5) return omg_values_equal(a, b);
    // A method of an object is a new value each time that it is read.
    return a === b || (kind === 7 && a.method !== null && a.method === b.method && a.self === b.self);
}

// Is there an object among the operands? A program asks before an operator when it
// has a class with a method for that. For the bits see CC_OBJECT in compiler.omg.
function omg_has_object(how, top, second, third) {
    return ((how & 1) !== 0 && _omg_is_asked(how, top)) || ((how & 2) !== 0 && _omg_is_asked(how, second)) ||
        ((how & 4) !== 0 && _omg_is_asked(how, third)) ||
        ((how & 32) !== 0 && typeof second === 'string' && (Array.isArray(top) || top instanceof Map)) ||
        ((how & 64) !== 0 && typeof top === 'string' && (Array.isArray(second) || second instanceof Map));
}
function _omg_is_asked(how, v) {
    if ((how & 16) !== 0) return Array.isArray(v) || v instanceof Map;
    return v instanceof Map && v.has('__class__');
}

// A type that is written in the program: v has to be of one of the kinds,
// which are bits with the numbers of type_of. 256 is a byte list.
const _omg_kinds = ['None', 'Bool', 'Int', 'Float', 'String', 'List', 'Dict', 'Proc'];
function omg_expect(v, kinds, what) {
    const kind = omg_type_of(v);
    if (((kinds >> kind) & 1) === 0 && !((kinds & 256) !== 0 && v instanceof OmgBytes)) omg_panic('TypeError', what + ', not ' + _omg_kinds[kind]);
    return v;
}

// random_bytes(n): n bytes nobody can guess, from the engine's own
// source (crypto.getRandomValues, which browsers and node both have),
// as a byte list.
function omg_random_bytes(n) {
    if (!omg_is_int(n)) omg_panic('TypeError', 'random_bytes() expects (count: int)');
    if (n < 0 || n > 1048576) omg_panic('ValueError', 'random_bytes: the count must be between 0 and 1048576');
    const buf = new Uint8Array(Number(n));
    const c = globalThis.crypto;
    if (!c || typeof c.getRandomValues !== 'function') {
        omg_panic('SystemError', 'random_bytes: the system gave no random bytes');
    }
    // one call fills at most 65536 bytes
    for (let at = 0; at < buf.length; at += 65536) {
        c.getRandomValues(buf.subarray(at, Math.min(at + 65536, buf.length)));
    }
    return omg_bytes_from(buf);
}

// Sound, the same.
function omg_audio_open(_rate, _channels) {
    omg_panic('SystemError.Unsupported', 'audio_open is not supported in the JS runtime');
}
function omg_audio_write(_audio, _samples, _from) {
    omg_panic('SystemError.Unsupported', 'audio_write is not supported in the JS runtime');
}
function omg_audio_played(_audio) {
    omg_panic('SystemError.Unsupported', 'audio_played is not supported in the JS runtime');
}
function omg_audio_pause(_audio, _on) {
    omg_panic('SystemError.Unsupported', 'audio_pause is not supported in the JS runtime');
}
function omg_audio_close(_audio) {
    omg_panic('SystemError.Unsupported', 'audio_close is not supported in the JS runtime');
}

// Native C FFI: not supported in JavaScript.
function omg_ffi_open(_path) {
    omg_panic('SystemError.Unsupported', 'ffi_open is not supported in the JS runtime');
}
function omg_ffi_sym(_lib, _name) {
    omg_panic('SystemError.Unsupported', 'ffi_sym is not supported in the JS runtime');
}
function omg_ffi_call(_fn, _sig, _args) {
    omg_panic('SystemError.Unsupported', 'ffi_call is not supported in the JS runtime');
}
function omg_ffi_close(_lib) {
    omg_panic('SystemError.Unsupported', 'ffi_close is not supported in the JS runtime');
}
function omg_ffi_alloc(_size) {
    omg_panic('SystemError.Unsupported', 'ffi_alloc is not supported in the JS runtime');
}
function omg_ffi_free(_ptr) {
    omg_panic('SystemError.Unsupported', 'ffi_free is not supported in the JS runtime');
}
function omg_ffi_read(_ptr, _kind, _offset) {
    omg_panic('SystemError.Unsupported', 'ffi_read is not supported in the JS runtime');
}
function omg_ffi_write(_ptr, _kind, _offset, _val) {
    omg_panic('SystemError.Unsupported', 'ffi_write is not supported in the JS runtime');
}
function omg_ffi_callback(_sig, _fn) {
    omg_panic('SystemError.Unsupported', 'ffi_callback is not supported in the JS runtime');
}
function omg_fork(_keep) {
    omg_panic('ProcessError.Unsupported', 'fork is not supported in the JS runtime');
}
function omg_ffi_callback_free(_ptr) {
    omg_panic('SystemError.Unsupported', 'ffi_callback_free is not supported in the JS runtime');
}

function omg_pty_spawn(_argv) {
    omg_panic('ProcessError.Unsupported', 'pty_spawn is not supported in the JS runtime');
}
function omg_pty_read(_fd) {
    omg_panic('SystemError.Unsupported', 'pty_read is not supported in the JS runtime');
}
function omg_pty_write(_fd, _s) {
    omg_panic('SystemError.Unsupported', 'pty_write is not supported in the JS runtime');
}
function omg_pty_close(_fd) {
    omg_panic('SystemError.Unsupported', 'pty_close is not supported in the JS runtime');
}
function omg_pty_resize(_fd, _r, _c) {
    omg_panic('SystemError.Unsupported', 'pty_resize is not supported in the JS runtime');
}

function omg_call_builtin(name, args) {
    if (typeof name !== 'string' || !Array.isArray(args)) {
        omg_panic('TypeError', 'call_builtin() expects a name and argument list');
    }
    const fn = Object.prototype.hasOwnProperty.call(_omg_builtins, name) ? _omg_builtins[name] : null;
    if (!fn) omg_panic('TypeError', 'unknown builtin: ' + name);
    // The functions say how many arguments they take, when they get all.
    const spare = _omg_builtins_spare.get(name) || 0;
    const most = fn.length;
    if (args.length > most || args.length < most - spare) {
        omg_panic('TypeError', name + '() does not take ' + args.length + ' argument(s)');
    }
    return fn(...args);
}
_omg_builtins.call_builtin = omg_call_builtin;
// How many of them may be left out, where that is any.
const _omg_builtins_spare = new Map([
    ['binary', 1], ['bytes_to_value', 1], ['co_make', 1], ['co_run', 1], ['co_value', 1], ['file_info', 1], ['file_open', 1], ['file_read', 1],
    ['file_set_times', 1], ['fork', 1], ['list_pop', 1], ['process_limit', 2], ['process_nice', 1],
    ['signal_action', 1], ['str_find', 1], ['bytes_find', 1], ['tcp_connect', 1], ['tcp_write', 1],
    ['terminal_group', 1], ['terminal_settings', 1], ['umask', 1], ['value_to_bytes', 1]
]);

// === Procs and calls ======================================================

// A proc as a value: its function, and the cells of the variables that it
// uses of the procs around it, or null. A function that uses such cells, or
// itself, takes the OmgProc as its first argument. `count` is how many
// arguments it takes besides, `hidden` of them unknown to who calls it (the
// object of a method). A method that was taken from an object has the object
// in `self` and what it was before in `method`.
class OmgProc {
    constructor(fn, cells, name, count, hidden) {
        this.fn = fn;
        this.cells = cells;
        this.name = name;
        this.count = count;
        this.hidden = hidden;
        this.self = null;
        this.method = null;
    }
}

// The procs of the program's own file by name, but not those in another proc:
// this is how JavaScript around it can call them.
const omg_func_table = new Map();

function omg_arity_error(f, got) {
    const least = f.count - (f.fn.shorter ? f.fn.shorter.length : 0);
    const range = least < f.count ? (least - f.hidden) + ' to ' : '';
    omg_panic('TypeError', "function '" + f.name + "' expects " + range + (f.count - f.hidden) + (range === '' && f.count - f.hidden === 1 ? ' argument' : ' arguments') + ', got ' + (got - f.hidden));
}

// The value f is called with less than all arguments: by the version of its
// proc that takes those and works out the rest. `shorter` has the versions,
// the one that takes most arguments first, and `itself` says whether they
// get the value as their first argument.
function omg_call_shorter(f, args) {
    if (f.fn === null) omg_panic('TypeError', 'a coroutine is not called: co_run() goes on with it');
    const all = f.fn.shorter;
    const missing = f.count - args.length;
    if (missing < 1 || !all || missing > all.length) omg_arity_error(f, args.length);
    return all.itself ? all[missing - 1](f.method === null ? f : f.method, ...args) : all[missing - 1](...args);
}

// Calls with names (docs/adr/0086). `said` is the number of the arguments, and above its 16
// lowest bits the number of the names that the last ones have. A proc that can take them has a version
// for that number.
const omg_call_names = new Map();

function omg_named_version(f, said) {
    const all = f.fn.named;
    const fn = all ? all.get(said) : undefined;
    if (fn !== undefined) return fn;
    // The compiler says the same about a proc that it knows.
    const params = f.fn.params, names = omg_call_names.get(said >> 16), by_place = (said & 65535) - names.length;
    const least = f.count - (f.fn.shorter ? f.fn.shorter.length : 0);
    const panic = (text) => omg_panic('TypeError', "'" + f.name + "' " + text);
    for (const name of names) {
        const at = params.indexOf(name);
        if (at < f.hidden) panic("has no parameter '" + name + "'");
        if (at < by_place) panic("gets two values for '" + name + "', the first one by its place");
    }
    if (by_place > params.length) panic('gets more arguments than it has parameters');
    for (let i = by_place; i < least; i++) if (!names.includes(params[i])) panic("gets no value for '" + params[i] + "'");
    panic('takes its arguments by their place');
}

function omg_named(said, f, ...args) {
    f = omg_callable(f);
    if (f.method !== null) { args.unshift(f.self); said++; }
    const fn = omg_named_version(f, said);
    return f.fn.named.itself ? fn(f.method === null ? f : f.method, ...args) : fn(...args);
}
function omg_method_named(said, base, name, ...args) {
    const m = omg_find_method(base, name);
    return m !== null ? omg_named(said + 1, m, base, ...args) : omg_named(said, omg_attr(base, name), ...args);
}

// The OmgProc that a value stands for when it is called.
function omg_callable(v) {
    let hops = 0;
    while (v instanceof Map) {
        if (hops >= 16) omg_panic('TypeError', '__call__ chain too deep');
        hops++;
        if (v.has('__call__')) {
            v = v.get('__call__');
            continue;
        }
        // A method of the object, or what makes instances of the class.
        const m = omg_method_of(v, '__call__') || v.get('__new__');
        if (!(m instanceof OmgProc)) omg_panic('TypeError', 'a Dict is not a proc and cannot be called');
        return omg_bind(v, m);
    }
    if (!(v instanceof OmgProc)) omg_panic('TypeError', _omg_a_kind(v) + ' is not a proc and cannot be called');
    return v;
}

function omg_call(f, ...args) {
    f = omg_callable(f);
    if (f.method !== null) args.unshift(f.self);
    if (f.count !== args.length) return omg_call_shorter(f, args);
    return f.cells === null ? f.fn(...args) : f.fn(f.method === null ? f : f.method, ...args);
}

// The same for a given number of arguments, without a list of them.
function omg_call0(f) {
    if (!(f instanceof OmgProc) || f.method !== null || f.count !== 0) return omg_call(f);
    return f.cells === null ? f.fn() : f.fn(f);
}
function omg_call1(f, a) {
    if (!(f instanceof OmgProc) || f.method !== null || f.count !== 1) return omg_call(f, a);
    return f.cells === null ? f.fn(a) : f.fn(f, a);
}
function omg_call2(f, a, b) {
    if (!(f instanceof OmgProc) || f.method !== null || f.count !== 2) return omg_call(f, a, b);
    return f.cells === null ? f.fn(a, b) : f.fn(f, a, b);
}
function omg_call3(f, a, b, c) {
    if (!(f instanceof OmgProc) || f.method !== null || f.count !== 3) return omg_call(f, a, b, c);
    return f.cells === null ? f.fn(a, b, c) : f.fn(f, a, b, c);
}

// base.name(...): a method gets base as its first argument; a field's value
// is called like any other.
function omg_method(base, name, ...args) {
    const m = omg_find_method(base, name);
    return m !== null ? omg_call(m, base, ...args) : omg_call(omg_attr(base, name), ...args);
}
function omg_method0(base, name) {
    const m = omg_find_method(base, name);
    return m !== null ? omg_call1(m, base) : omg_call0(omg_attr(base, name));
}
function omg_method1(base, name, a) {
    const m = omg_find_method(base, name);
    return m !== null ? omg_call2(m, base, a) : omg_call1(omg_attr(base, name), a);
}
function omg_method2(base, name, a, b) {
    const m = omg_find_method(base, name);
    return m !== null ? omg_call3(m, base, a, b) : omg_call2(omg_attr(base, name), a, b);
}
function omg_method3(base, name, a, b, c) {
    const m = omg_find_method(base, name);
    return m !== null ? omg_call(m, base, a, b, c) : omg_call3(omg_attr(base, name), a, b, c);
}

// A dict of keys and values, one after the other.
function omg_dict(items) {
    const d = new Map();
    for (let i = 0; i < items.length; i += 2) {
        const name = items[i];
        if (d.__omg_frozen !== undefined || name.charCodeAt(0) === 95) _omg_guard(d, name, items[i + 1]);
        d.set(name, items[i + 1]);
    }
    return d;
}

// Default-injected globals. Programs may shadow these.
// `args` and friends are `let` so the page can override them before
// re-eval-ing the playground bundle on each Run click. The `v_*`
// aliases match what native-js.omg's `js_var()` emits for source-
// level references (LOAD "args" → `v_args`).
let args = (typeof process !== 'undefined') ? process.argv.slice(1) : [];
let module_file = '';
let current_dir = (typeof process !== 'undefined') ? process.cwd() : '/';
let v_args = args;
let v_module_file = module_file;
let v_current_dir = current_dir;

// === Coroutines ===========================================================
//
// native-js.omg leaves this out, to the end of the file, for a program without
// co_make(). In one with it omg_frame_stack is a variable (`let`).
//
// Procs that can stand still, as in runtime/x64/coroutines.omg, where the builtins are
// explained. In JavaScript only a generator can stand still, and only in its own body. So
// each proc in which that can happen is there twice: as ever, and as a generator, which the
// function of the first has in `waits`. Procs that run in a coroutine are generators, and
// go through the ones they call with `yield*`.
//
// Such a generator yields OMG_RESTS for co_rest() and OMG_WAITS for co_wait(); the
// value is in the OmgCo.

const OMG_RESTS = 0;
const OMG_WAITS = 1;

const OMG_CO_NEW = 0;
const OMG_CO_RESTS = 1;
const OMG_CO_RUNS = 2;
const OMG_CO_ENDED = 3;
const OMG_CO_FAILED = 4;

class OmgCo extends OmgProc {
    constructor(work, owner) {
        super(null, null, '', -2, 0);
        this.work = work;
        this.owner = owner;         // undefined: it is no task
        this.gen = null;
        this.state = OMG_CO_NEW;
        this.value = null;          // what it hands out; the text of the error that ended it
        this.trail = null;          // where that came from
        this.back = null;           // who ran it, null for the program itself
        this.held = false;          // was that a proc that cannot stand still?
        // Where it is, while others run.
        this.frames = [];
        this.depth = 0;
        this.place = 0;
    }
}

let omg_co_now = null;              // the one that runs, null for the program itself
let omg_co_task = null;             // the task that runs

// Calls of procs that are not known by name, in a generator. They go as far as the plain
// ones do, or give a generator to go through: `omg_goes(omg_go1(f, a)) ? yield* omg_gen : omg_gen`.
let omg_gen = null;
let omg_is_gen = false;
function omg_goes(x) {
    omg_gen = x;
    return omg_is_gen;
}
function omg_go(f, ...args) {
    f = omg_callable(f);
    let fn = f.fn;
    let itself = f.cells !== null;
    if (f.method !== null) args.unshift(f.self);
    if (f.count !== args.length) {
        const missing = f.count - args.length;
        if (missing < 1 || !fn.shorter || missing > fn.shorter.length) omg_arity_error(f, args.length);
        itself = fn.shorter.itself;
        fn = fn.shorter[missing - 1];
    }
    if (itself) args.unshift(f.method === null ? f : f.method);
    const out = fn.waits ? fn.waits(...args) : fn(...args);
    omg_is_gen = fn.waits !== undefined;
    return out;
}
function omg_go0(f) {
    if (!(f instanceof OmgProc) || f.method !== null || f.count !== 0) return omg_go(f);
    const fn = f.fn.waits || f.fn;
    const out = f.cells === null ? fn() : fn(f);
    omg_is_gen = fn !== f.fn;
    return out;
}
function omg_go1(f, a) {
    if (!(f instanceof OmgProc) || f.method !== null || f.count !== 1) return omg_go(f, a);
    const fn = f.fn.waits || f.fn;
    const out = f.cells === null ? fn(a) : fn(f, a);
    omg_is_gen = fn !== f.fn;
    return out;
}
function omg_go2(f, a, b) {
    if (!(f instanceof OmgProc) || f.method !== null || f.count !== 2) return omg_go(f, a, b);
    const fn = f.fn.waits || f.fn;
    const out = f.cells === null ? fn(a, b) : fn(f, a, b);
    omg_is_gen = fn !== f.fn;
    return out;
}
function omg_go_method(base, name, ...args) {
    const m = omg_find_method(base, name);
    return m !== null ? omg_go(m, base, ...args) : omg_go(omg_attr(base, name), ...args);
}
function omg_go_method0(base, name) {
    const m = omg_find_method(base, name);
    return m !== null ? omg_go1(m, base) : omg_go0(omg_attr(base, name));
}
function omg_go_method1(base, name, a) {
    const m = omg_find_method(base, name);
    return m !== null ? omg_go2(m, base, a) : omg_go1(omg_attr(base, name), a);
}

function omg_go_named(said, f, ...args) {
    f = omg_callable(f);
    if (f.method !== null) { args.unshift(f.self); said++; }
    const fn = omg_named_version(f, said);
    if (f.fn.named.itself) args.unshift(f.method === null ? f : f.method);
    const out = fn.waits ? fn.waits(...args) : fn(...args);
    omg_is_gen = fn.waits !== undefined;
    return out;
}
function omg_go_method_named(said, base, name, ...args) {
    const m = omg_find_method(base, name);
    return m !== null ? omg_go_named(said + 1, m, base, ...args) : omg_go_named(said, omg_attr(base, name), ...args);
}

// co_make(proc) and co_make(proc, owner)
function omg_co_make(work, owner) {
    const f = work instanceof Map || work instanceof OmgProc ? omg_callable(work) : null;
    const given = f !== null && f.method !== null ? 1 : 0;
    if (f === null || given > f.count || given < f.count - (f.fn.shorter ? f.fn.shorter.length : 0)) {
        omg_panic('TypeError', 'co_make() expects a proc that takes no arguments');
    }
    return new OmgCo(work, owner);
}

function* omg_co_begin(work) { return omg_goes(omg_go0(work)) ? yield* omg_gen : omg_gen; }

// Goes on with c, up to where something in it yields or it ends: OMG_RESTS, OMG_WAITS
// or -1 when it has ended.
function omg_co_step(c, value, error, held) {
    const place = omg_place, depth = omg_depth, frames = omg_frame_stack;
    const now = omg_co_now, task = omg_co_task;
    c.back = now;
    c.held = held;
    omg_frame_stack = c.frames;
    omg_depth = c.depth;
    if (c.depth > 0) omg_place = c.place;
    omg_co_now = c;
    if (c.owner !== undefined) omg_co_task = c;
    try {
        const r = error === null ? c.gen.next(value) : c.gen.throw(error);
        if (!r.done) return r.value;
        c.state = OMG_CO_ENDED;
        c.value = r.value;
    } catch (e) {
        const known = _omg_error_of(e);
        c.state = OMG_CO_FAILED;
        if (!(known instanceof OmgError)) {
            // It ends the program, and says where that was: here, and in c.
            known.trail = [[place, depth > 0 ? frames[depth - 1].name : '<top-level>']].concat(omg_trail_of(known, 1));
            throw known;
        }
        c.trail = omg_trail_of(known, 1);
        c.value = known.kind + ': ' + known.omgMessage;
    } finally {
        c.depth = omg_depth;
        c.place = omg_place;
        omg_frame_stack = frames;
        omg_depth = depth;
        omg_place = place;
        omg_co_now = now;
        omg_co_task = task;
    }
    c.gen = c.work = null;
    c.frames = [];
    return -1;
}

function omg_co_of(c, what) {
    if (!(c instanceof OmgCo)) omg_panic('TypeError', what + '() expects what co_make() gives');
    return c;
}

// The first step: what co_run() gives, or OMG_WAITS.
function omg_co_start(c, value, error, held) {
    if (c.state === OMG_CO_RUNS) omg_panic('RuntimeError', 'this coroutine runs already');
    if (c.state > OMG_CO_RUNS) omg_panic('ValueError', 'this coroutine has ended');
    if (c.state === OMG_CO_NEW) {
        if (error !== null) {
            // It is told to end before it has begun.
            c.state = OMG_CO_FAILED;
            c.value = error.kind + ': ' + error.omgMessage;
            c.work = null;
            return false;
        }
        c.gen = omg_co_begin(c.work);
        value = undefined;
    }
    c.state = OMG_CO_RUNS;
    c.value = null;
    return omg_co_stood(c, omg_co_step(c, value, error, held));
}

function omg_co_stood(c, how) {
    if (how < 0) return false;
    if (how === OMG_WAITS && c.owner === undefined) return OMG_WAITS;
    c.state = OMG_CO_RESTS;
    return true;
}

// Something in c waits for the task that runs it, so this task stands still as well.
function* omg_co_through(c) {
    let how = OMG_WAITS;
    while (how === OMG_WAITS) {
        let value = null, error = null;
        try { value = yield OMG_WAITS; } catch (e) { error = e; }
        how = omg_co_stood(c, omg_co_step(c, value, error, false));
    }
    return how;
}

function omg_co_failing(text) {
    if (typeof text !== 'string') omg_panic('TypeError', 'co_fail() expects the text of an error');
    return omg_whole_error(text);
}
function omg_co_run(c, value = null) { return omg_co_start(omg_co_of(c, 'co_run'), value, null, omg_co_now !== null); }
function omg_co_fail(c, text) { return omg_co_start(omg_co_of(c, 'co_fail'), null, omg_co_failing(text), omg_co_now !== null); }

// The same two in a generator, for omg_goes().
function omg_co_going(c, how) {
    omg_is_gen = how === OMG_WAITS;
    return omg_is_gen ? omg_co_through(c) : how;
}
function omg_go_run(c, value = null) { return omg_co_going(c, omg_co_start(omg_co_of(c, 'co_run'), value, null, false)); }
function omg_go_fail(c, text) { return omg_co_going(c, omg_co_start(omg_co_of(c, 'co_fail'), null, omg_co_failing(text), false)); }

function omg_co_value(c, more = '') {
    omg_co_of(c, 'co_value');
    if (c.state === OMG_CO_RUNS) omg_panic('RuntimeError', 'this coroutine runs, and has no value yet');
    if (c.state !== OMG_CO_FAILED) return c.value;
    const e = omg_whole_error(c.value + more);
    if (c.trail !== null) {
        e.trail = [[omg_place, omg_frame_name(omg_depth)], ...c.trail];
        omg_trail_text = c.value + more;
    }
    throw e;
}

const OMG_HELD_TEXT = 'nobody can wait in a proc that C or the runtime has called';

// In a proc that is no generator nobody can stand still.
function omg_co_rest(_value) {
    omg_panic('RuntimeError', omg_co_now === null || omg_co_now.owner !== undefined ? 'co_rest() outside of a coroutine' : OMG_HELD_TEXT);
}
function omg_co_wait(_what) {
    omg_panic('RuntimeError', omg_co_task === null ? 'co_wait() outside of a task' : OMG_HELD_TEXT);
}

// In one that is: `yield omg_go_rest(value)`.
function omg_go_rest(value) {
    if (omg_co_now.owner !== undefined) omg_panic('RuntimeError', 'co_rest() outside of a coroutine');
    omg_co_now.value = value;
    return OMG_RESTS;
}
function omg_go_wait(what) {
    if (omg_co_task === null) omg_panic('RuntimeError', 'co_wait() outside of a task');
    for (let c = omg_co_now; c !== omg_co_task; c = c.back) {
        if (c.held) omg_panic('RuntimeError', OMG_HELD_TEXT);
    }
    omg_co_task.value = what;
    return OMG_WAITS;
}

// A task that sleeps stands still, for whoever runs it.
function omg_go_sleep(n) {
    if (omg_co_task === null || !omg_is_int(n)) {
        omg_is_gen = false;
        return omg_sleep_ms(n);
    }
    const out = omg_co_slept(omg_go_wait(n > 0 ? omg_clock_ms() + Math.min(Number(n), 2 ** 52) : 0));
    omg_is_gen = true;
    return out;
}
function* omg_co_slept(what) {
    yield what;
    return null;
}

// co_ready(ms): nothing here can wait for files.
function omg_co_ready(ms) {
    if (!omg_is_int(ms)) omg_panic('TypeError', 'co_ready() expects milliseconds');
    if (omg_co_task !== null) omg_panic('RuntimeError', 'co_ready() in a task');
    if (ms < 0) return null;
    omg_sleep_ms(ms);
    return [];
}

function* omg_co_yield(what) { return yield what; }
function omg_go_builtin(name, args) {
    let out;
    if (name === 'co_run' || name === 'co_fail') {
        const go = name === 'co_run' ? omg_go_run : omg_go_fail;
        if (!Array.isArray(args) || args.length > 2 || args.length < (name === 'co_run' ? 1 : 2)) return omg_call_builtin(name, args);
        return go(...args);
    }
    if ((name === 'co_rest' || name === 'co_wait') && Array.isArray(args) && args.length === 1) {
        out = omg_co_yield(name === 'co_rest' ? omg_go_rest(args[0]) : omg_go_wait(args[0]));
        omg_is_gen = true;
        return out;
    }
    if (name === 'sleep_ms' && Array.isArray(args) && args.length === 1) return omg_go_sleep(args[0]);
    out = omg_call_builtin(name, args);
    omg_is_gen = false;
    return out;
}

Object.assign(_omg_builtins, {
    co_make: omg_co_make,
    co_run: omg_co_run,
    co_fail: omg_co_fail,
    co_value: omg_co_value,
    co_rest: omg_co_rest,
    co_wait: omg_co_wait,
    co_ready: omg_co_ready,
});
