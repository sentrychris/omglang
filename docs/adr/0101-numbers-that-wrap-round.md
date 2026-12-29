# 101. Numbers that wrap round are asked for by name

2026-12-29. Accepted; built.

## Context

A whole number has 64 bits, and `+`, `-` and `*` raise a ValueError when the answer does not fit. That is right for
nearly every program: a sum that is silently wrong is worse than one that stops. But hashes (SHA-512, FNV, SipHash),
random numbers (PCG, SplitMix, xoshiro) and numbers of many digits are defined with sums and products that lose what
goes over. A program could only take the numbers apart into halves of 32 bits: `std/crypto` needed five steps for one
addition, and a product took four multiplications. The runtime had the instructions for its own use (`__mulhi` in raw
mode) and ordinary programs did not.

## Decision

Four builtins, for two whole numbers:

    add_wrap(a, b)      # the low 64 bits of a + b
    sub_wrap(a, b)      # of a - b
    mul_wrap(a, b)      # of a * b
    mul_high(a, b)      # the upper 64 bits of a * b, both read as 0 to 2^64 - 1

- The operators stay as they are. Who wants wrapping says so at the place where it happens.
- `add_wrap`, `sub_wrap` and `mul_wrap` give the same bits whether the numbers are thought of with a sign or without.
  `mul_high` does not, and reads them **without** one, because that is what hashes, random numbers and long numbers
  need. With a sign it is `sub_wrap(sub_wrap(mul_high(a, b), a < 0 ? b : 0), b < 0 ? a : 0)`.
- Anything but an Int is a TypeError, `true` too: nobody hashes a Bool on purpose.
- In machine code each is one instruction where both are known to be whole. In JavaScript they go through BigInt.

## Why not something else

- *Operators like `+%`* (Zig) or `&+` (Swift). Four more signs that every reader has to learn, for something that stands
  in one program of a hundred.
- *A type for numbers without a sign.* Every place that takes a number would have to know it.
- *Making `+` wrap*, as Go, Java and C do. The mistakes that this hides are the ones that are hardest to find.
- *Rotating as a fifth.* `(x << n) | ((x >> (64 - n)) & mask)` works already and does not fail.

## Consequences

- Four more names that a program may hide by its own, like all builtins.
- `std/crypto` and `std/random` can use them once `bin/omg` knows them.
- When whole numbers of any size come (decision 89), these keep their meaning: 64 bits.
